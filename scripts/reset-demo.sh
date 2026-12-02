#!/usr/bin/env bash
set -euo pipefail

fail() { printf '%s\n' "$*" >&2; exit 1; }

[[ $# == 1 && $1 == --confirm-reset-demo ]] ||
  fail "Usage: scripts/reset-demo.sh --confirm-reset-demo (deletes only the dedicated demo data)"

root=$(cd "$(dirname "$0")/.." && pwd -P)
project=binhtinhstore-demo
port=18083
env_file="$root/.env.demo"
[[ -f $env_file && ! -L $env_file ]] || fail "Create a local .env.demo from .env.docker.example first."

unset DOCKER_HOST
context=$(docker context show)
endpoint=$(docker context inspect "$context" --format '{{.Endpoints.docker.Host}}')
[[ $endpoint == unix:///* ]] || fail "Use a local Docker context with a Unix socket."
engine=(docker --context "$context")

lock="/tmp/binhtinhstore-demo-reset-$UID"
mkdir "$lock" || fail "Demo reset lock already exists at $lock."
trap 'rm -f "$lock/compose.yml"; rmdir "$lock"' EXIT

# Bind the storefront to loopback and keep SQL Server on x86-64 on Apple Silicon.
cat > "$lock/compose.yml" <<YAML
services:
  frontend:
    ports: !override
      - "127.0.0.1:$port:80"
YAML
if [[ $(uname -m) == arm64 || $(uname -m) == aarch64 ]]; then
  cat >> "$lock/compose.yml" <<'YAML'
  sqlserver:
    platform: linux/amd64
YAML
fi

export PUBLIC_URL="http://localhost:$port" SEO_ALLOW_INDEXING=false RETURN_DAYS=7
compose=("${engine[@]}" compose --project-directory "$root" --env-file "$env_file"
  -p "$project" -f "$root/docker-compose.yml" -f "$lock/compose.yml")

# Inspect resolved configuration before touching Docker resources. Keep secrets in the pipe.
"${compose[@]}" config --format json | python3 -c '
import json
import sys
from urllib.parse import urlsplit

config = json.load(sys.stdin)
project, port = sys.argv[1:]
mounts = {
    "sqlserver": [("sqlserver_data", "/var/opt/mssql")],
    "mongodb": [("mongodb_data", "/data/db")],
    "backend": [("uploads", "/srv/backend-app/uploads")],
    "frontend": [],
}

def require(condition):
    if not condition:
        sys.exit("Refusing reset: resolved Compose configuration is outside the demo scope.")

require(config["name"] == project and set(config["services"]) == set(mounts))
require(set(config.get("networks", {})) == {"default"})
network = config["networks"]["default"]
require(network.get("name") == f"{project}_default"
        and not network.get("ipam") and set(network) <= {"name", "ipam"})
expected_volumes = {name for entries in mounts.values() for name, _ in entries}
require(set(config.get("volumes", {})) == expected_volumes)
for name, volume in config["volumes"].items():
    require(volume == {"name": f"{project}_{name}"})
require(not config.get("configs") and not config.get("secrets"))
backend_env = config["services"]["backend"].get("environment", {})
require(backend_env.get("SQL_SERVER") == "sqlserver,1433"
        and backend_env.get("SQL_DATABASE") == "ecommerce_dbms"
        and not backend_env.get("SQL_PORT"))
mongo = urlsplit(backend_env.get("MONGO_URI", ""))
require(mongo.scheme == "mongodb" and mongo.hostname == "mongodb" and mongo.port == 27017
        and mongo.path == "/ecommerce_mongo")
for name, service in config["services"].items():
    require(not any(service.get(key) for key in (
        "volumes_from", "network_mode", "container_name", "configs", "secrets",
    )))
    require(set(service.get("networks", {})) == {"default"})
    volumes = service.get("volumes", [])
    require(all(volume["type"] == "volume" for volume in volumes))
    require(sorted((v["source"], v["target"]) for v in volumes) == mounts[name])
    ports = service.get("ports", [])
    if name == "frontend":
        require(len(ports) == 1 and ports[0].get("host_ip") == "127.0.0.1"
                and ports[0].get("published") == port and ports[0].get("target") == 80)
    else:
        require(not ports)
' "$project" "$port"

# Verify existing resources, including stopped containers, before stopping the project.
existing_volumes=$("${engine[@]}" volume ls --format '{{.Name}}')
existing_containers=$("${engine[@]}" ps -aq --filter "label=com.docker.compose.project=$project")
check_container() {
  local owner
  owner=$("${engine[@]}" inspect --format '{{index .Config.Labels "com.docker.compose.project"}}|{{index .Config.Labels "com.docker.compose.project.working_dir"}}' "$1")
  [[ $owner == "$project|$root" ]] || fail "Refusing reset: container $1 belongs to a different project or checkout."
}
for id in $existing_containers; do check_container "$id"; done

network="${project}_default"
existing_networks=$("${engine[@]}" network ls --format '{{.Name}}')
if grep -Fxq "$network" <<< "$existing_networks"; then
  owner=$("${engine[@]}" network inspect --format '{{index .Labels "com.docker.compose.project"}}|{{index .Labels "com.docker.compose.network"}}|{{.Driver}}' "$network")
  [[ $owner == "$project|default|bridge" ]] || fail "Refusing reset: unexpected owner or driver for $network."
fi

volumes_to_remove=''
for key in sqlserver_data mongodb_data uploads; do
  volume="${project}_${key}"
  if grep -Fxq "$volume" <<< "$existing_volumes"; then
    owner=$("${engine[@]}" volume inspect --format '{{index .Labels "com.docker.compose.project"}}|{{index .Labels "com.docker.compose.volume"}}|{{.Driver}}|{{len .Options}}' "$volume")
    [[ $owner == "$project|$key|local|0" ]] || fail "Refusing reset: unexpected owner or driver for $volume."
    consumers=$("${engine[@]}" ps -aq --filter "volume=$volume")
    for id in $consumers; do check_container "$id"; done
    volumes_to_remove="$volumes_to_remove $volume"
  fi
done

"${compose[@]}" down
for volume in $volumes_to_remove; do "${engine[@]}" volume rm "$volume"; done
"${compose[@]}" up -d --wait --wait-timeout 180 sqlserver mongodb
"${compose[@]}" build
"${compose[@]}" run --rm backend node run-migration.js
"${compose[@]}" run --rm backend node run-seed.js
"${compose[@]}" exec -T sqlserver sh -c '
  export SQLCMDPASSWORD="$MSSQL_SA_PASSWORD"
  exec /opt/mssql-tools18/bin/sqlcmd -C -I -S localhost -U sa -d ecommerce_dbms -b
' < "$root/database/demo/reset-fixtures.sql"
"${compose[@]}" up -d --wait --wait-timeout 180
printf 'Demo ready at %s\n' "$PUBLIC_URL"
