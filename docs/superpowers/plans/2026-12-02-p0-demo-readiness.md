# P0 Demo Readiness Implementation Plan

> **For agentic workers:** Use superpowers:executing-plans for implementation. Steps use checkboxes for tracking.

**Goal:** Bring upstream PR #22 into the branch and make the full demo repeatable.

**Architecture:** Integrate the upstream change first so the demo uses the new storefront URLs. Reuse Compose, migrations, seed runners, and the existing checkout, admin, auction, and AI flows.

**Tech stack:** React, Vite, Express, SQL Server, MongoDB, Docker Compose, VNPay sandbox, OpenAI, GA4.

**Source requirements:** The agreed P0 scope in the conversation and [upstream PR #22](https://github.com/truongbinh1302/dbms-ecommerce/pull/22).

**Estimate:** 12–20 hours with a short review, assuming Docker access and sandbox credentials.

## Global constraints

- Keep the local Azure deployment workflow and backend lint configuration.
- Use a disposable demo environment for resets, a sandbox for VNPay, and test data throughout.
- Keep the VNPay, auction, and AI checks in scope. Use COD and the built-in Build PC advisor for the main walkthrough.

## 1. Integrate upstream PR #22

**Areas:** Frontend routing and analytics, backend SEO and payment routes, Compose and nginx, upstream unit tests.

- [ ] Fetch the current PR head explicitly from `https://github.com/truongbinh1302/dbms-ecommerce.git` using `refs/pull/22/head`. Inspect its commit range against the upstream base and check whether any changes already exist locally. Integrate only the PR changes.
- [ ] Resolve overlaps with branch changes. Pay particular attention to Compose environment wiring, nginx routes, frontend paths, and backend payment returns.
- [ ] Run `npm --prefix backend-app test`, `npm --prefix backend-app run lint`, `npm --prefix frontend-app run lint`, and `npm --prefix frontend-app run build`.
- [ ] On the demo stack, open a canonical product URL directly, follow an old hash URL, verify a 301 for the ID-only URL and a 404 plus noindex for a missing product. Check the initial HTML metadata, sitemap, and indexing defaults. With GA4 configured, verify one purchase event after a completed order and no duplicate after reloading it.

## 2. Add a repeatable demo reset and runbook

**Files:** `scripts/reset-demo.sh`, `DEMO_CHECKLIST.md`, existing `docker-compose.yml`, `backend-app/run-migration.js`, `backend-app/run-seed.js`, and `database/seeds/`.

- [ ] Implement a reset command that targets only its dedicated Compose project and demo storage. Verify the resolved Compose configuration before any deletion, including explicit volume names or external mounts. Require explicit reset confirmation and refuse production or shared targets.
- [ ] Reuse the seed data for the admin and customer accounts, and identify or seed a second bidder, a compatible stocked build, a working voucher, and a delivered order eligible for review and return. Set time-sensitive fixtures relative to reset time. Include a live auction and a short fixture for winner checkout if existing seeds cannot reliably cover both.
- [ ] Run the reset twice. Check readiness, sign-in for each role, and starting stock, prices, order status, voucher validity, and auction state after each reset.
- [ ] Update the checklist with the reset command, browser roles, fixture names, walkthrough, and how to tell whether GA4, VNPay, and OpenAI are configured. Keep credentials in environment configuration.

## 3. Verify the customer-to-admin flow

**Areas:** Build PC advisor, cart and checkout, admin order drawer, customer order timeline, inventory ledger.

- [ ] From a clean seed, choose a workload and budget, apply a compatible build, view its price history, add the build to cart, apply the voucher, and place a COD order. Record the order code and verify the checkout total.
- [ ] As admin, find the same order, preview its delivery slip, and advance its status. As the customer, verify the status on the order timeline.
- [ ] Confirm the inventory ledger shows the quantities sold and the expected stock balances. Record the outcome and fix any issues that prevent the walkthrough.

## 4. Verify VNPay, live bidding, and AI

- [ ] **VNPay sandbox:** Place an order, complete payment, confirm the callback updates the order and the customer returns to the correct page. Record a missing credential or unreachable callback as blocked.
- [ ] **Auction:** Use two signed-in browser sessions to submit competing bids. Verify both sessions update without a reload, then use the short fixture to verify winner checkout and the winning price.
- [ ] **AI:** Test one shopping question that returns a catalog product and one workload-and-budget build request. Confirm displayed prices and stock match the catalog. Open the build in Build PC and verify compatibility and budget.

## Short review

- [ ] Review changed files for preserved deployment behavior, correct URL and payment handling, and reset isolation. Record the lint, build, unit-test, and manual check outcomes, including any blocked checks.
