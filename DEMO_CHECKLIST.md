# ✅ Checklist Demo — Đồ án DBMS BinhTinhStore

Thực hiện đúng thứ tự các bước dưới đây để demo đầy đủ trước giảng viên.

---

## Reset môi trường demo trước buổi trình bày

Cần Docker Compose 2.24.4 trở lên, Python 3 và Bash. Chạy tại thư mục gốc repo.

```bash
(umask 077; cp -n .env.docker.example .env.demo)
# Mở .env.demo và đặt SQL_PASSWORD, MONGO_PASSWORD và hai khoá JWT riêng.
# Tạo mỗi khoá JWT bằng openssl rand -hex 32.
scripts/reset-demo.sh --confirm-reset-demo
```

Chờ dòng `Demo ready`, rồi mở `http://localhost:18083`. Lệnh xoá dữ liệu SQL Server, MongoDB và ảnh tải lên của project `binhtinhstore-demo`, chạy migration, nạp seed và đợi các dịch vụ sẵn sàng. Lệnh yêu cầu xác nhận chính xác, kiểm tra cấu hình Compose đã nội suy và từ chối volume có tên, nhãn hoặc nơi sử dụng ngoài phạm vi demo. Nếu bị ngắt đột ngột và còn thư mục khoá, chỉ gỡ khoá sau khi xác nhận reset đã dừng.

Dùng ba hồ sơ trình duyệt riêng cho admin, khách chính và khách đấu giá thứ hai. Seed in thông tin đăng nhập mặc định của admin và khách chính trong log cục bộ. Khách thứ hai dùng cùng mật khẩu seed với khách chính.

| Vai trò hoặc dữ liệu | Dùng trong demo |
|---|---|
| Quản trị | `admin@btstore.local` |
| Khách chính | `customer@btstore.local` |
| Khách thứ hai và người thắng phiên G.Skill | `customer3@btstore.local` |
| Build PC | Trợ lý tích hợp, nhập “Máy văn phòng, ngân sách 25 triệu”, áp dụng cấu hình Intel Core i5-12400 và MSI PRO B760M-E DDR4 (6 món, 17.640.000 đồng từ seed) rồi xem lịch sử giá cả bộ |
| Voucher | `DBMS10` giảm 10% cho đơn từ 1 triệu, tối đa 500.000 đồng |
| Đơn đã giao | `DEMO-REVIEW` của khách chính, đủ điều kiện review và trong cửa sổ đổi trả 7 ngày kể từ reset |
| Đấu giá trực tiếp | Kingston FURY Beast 32GB DDR5 5600 - lô cuối tháng, giá đầu buổi 6.400.000 đồng, 2 lượt trả giá mẫu |
| Thanh toán sau khi thắng | G.Skill Flare X5 32GB DDR5 6000 cho Ryzen, đã đến hạn kết thúc lúc reset, giá thắng 6.800.000 đồng |

1. Khách chính áp dụng cấu hình, xem lịch sử giá, thêm vào giỏ, dùng `DBMS10` và đặt COD. Ghi mã đơn và tổng tiền.
2. Quản trị tìm mã đơn, xem phiếu giao hàng và cập nhật trạng thái. Khách kiểm tra dòng thời gian của đơn. Quản trị đối chiếu sổ kho với số lượng đã bán.
3. Dùng hai hồ sơ khách trả giá trên phiên Kingston và theo dõi cập nhật trực tiếp. Với phiên G.Skill, mở bằng tài khoản khách thứ hai để kiểm tra quyền đặt đơn và giá thắng.
4. Mở đơn `DEMO-REVIEW` bằng tài khoản khách chính để demo đánh giá hoặc đổi trả.

Các tích hợp tuỳ chọn được nạp từ `.env.demo`. Kiểm tra cấu hình mà không hiển thị giá trị bí mật.

- **GA4** bật khi `GA4_MEASUREMENT_ID` có mã `G-…` và frontend đã được build với mã đó. Kiểm tra một sự kiện `purchase` cho đơn mới trong DebugView, sau đó tải lại trang đơn và kiểm tra số sự kiện.
- **SePay Sandbox** cần mã merchant, khoá ký và khoá IPN. Xem phần cấu hình SePay Sandbox bên dưới.
- **OpenAI** cần `OPENAI_API_KEY` hợp lệ để thử trợ lý mua hàng và trợ lý AI ráp máy. Có thể xác nhận trạng thái trong Cài đặt trợ lý của quản trị. Build PC tích hợp chạy được khi để trống khoá.

Các mục dưới đây dùng cho demo cơ sở dữ liệu hoặc khi chạy thủ công.

---

## 1. Chuẩn bị Database

### SQL Server

1. Mở **SSMS** hoặc **Azure Data Studio**, kết nối vào SQL Server.
2. Chạy script tạo schema:
   ```
   database/migrations/001_create_schema.sql
   ```
3. Chạy script nạp dữ liệu mẫu:
   ```
   database/seeds/002_seed_demo_data.sql
   ```
4. Xác nhận số lượng bản ghi (chạy query kiểm tra):
   ```sql
   SELECT 'Users'      AS [Table], COUNT(*) AS [Count] FROM Users
   UNION ALL
   SELECT 'Categories',              COUNT(*) FROM Categories
   UNION ALL
   SELECT 'Products',                COUNT(*) FROM Products
   UNION ALL
   SELECT 'Orders',                  COUNT(*) FROM Orders
   UNION ALL
   SELECT 'OrderItems',              COUNT(*) FROM OrderItems
   UNION ALL
   SELECT 'Vouchers',                COUNT(*) FROM Vouchers;
   ```

### MongoDB

1. Mở **MongoDB Compass** hoặc `mongosh`.
2. Kết nối: `mongodb://admin:adminpassword@localhost:27017/?authSource=admin`
3. Vào database `ecommerce_mongo`, xác nhận có collection: `reviews`, `productlogs`.
4. (Tùy chọn) Chạy setup script:
   ```bash
   node database-demo/mongo_db_demo/00_setup_mongo.js
   ```

---

## 2. Chạy ứng dụng

### Backend

```bash
cd backend-app
cp .env.example .env        # Lần đầu setup
# Chỉnh sửa .env cho đúng thông tin DB
npm install                 # Lần đầu setup
npm run dev
```

Kiểm tra: `GET http://localhost:3000/health` → `{ "status": "ok" }`

### Frontend

```bash
cd frontend-app
npm install                 # Lần đầu setup
npm run dev
```

Mở trình duyệt: `http://localhost:5173`

---

## 3. Demo các chức năng ứng dụng

### Đăng nhập (qua Postman hoặc giao diện web)

```
POST http://localhost:3000/api/v1/auth/login
Body: { "email": "customer@btstore.local", "password": "password" }
```

Lưu `accessToken` vào browser:
```js
localStorage.setItem('bt_access_token', '<ACCESS_TOKEN>')
```

### Luồng khách hàng (demo theo thứ tự)

| # | Bước | Điểm demo |
|---|------|-----------|
| 1 | Mở trang chủ | Danh sách sản phẩm load từ SQL Server API |
| 2 | Lọc sản phẩm theo danh mục / giá | Query với composite condition |
| 3 | Xem chi tiết sản phẩm | Query với JOIN (Products + Categories) |
| 4 | Thêm vào giỏ hàng | Validate tồn kho qua API |
| 5 | Áp dụng mã voucher | Query voucher với multi-condition |
| 6 | Đặt hàng | INSERT transaction + UPDATE stock |
| 7 | Xem lịch sử đơn hàng | Query với subquery (item count) |
| 8 | Đánh giá sản phẩm | INSERT vào MongoDB |

### Luồng Admin (demo theo thứ tự)

| # | Bước | Điểm demo |
|---|------|-----------|
| 1 | Mở Admin Dashboard | Aggregate query: SUM doanh thu, COUNT đơn hàng |
| 2 | Xem top sản phẩm | Query JOIN + GROUP BY + aggregate |
| 3 | Thêm sản phẩm mới | INSERT vào SQL Server |
| 4 | Cập nhật tồn kho | UPDATE + ghi audit log MongoDB |
| 5 | Xoá sản phẩm | Soft DELETE (IsDeleted = 1) |
| 6 | Cập nhật trạng thái đơn hàng | UPDATE Orders |
| 7 | Tạo voucher mới | INSERT vào Vouchers |

---

## 4. Demo các chủ đề DBMS

### 4.1 Indexing

```bash
# SQL Server
database-demo/sql_sv_demo/indexing_demo.sql

# MongoDB
node database-demo/mongo_db_demo/indexing_demo.js
```

**Cần chụp màn hình:** Kết quả trước và sau khi tạo index (logical reads, elapsed time, docsExamined).

### 4.2 Query Processing

```bash
# SQL Server — Xem Execution Plan
database-demo/sql_sv_demo/query_processing_demo.sql

# MongoDB — Explain output
node database-demo/mongo_db_demo/query_processing_demo.js
```

**Cần chụp màn hình:** Execution plan (SQL Server), aggregate pipeline explain (MongoDB).

### 4.3 Transaction

```bash
# SQL Server
database-demo/sql_sv_demo/03_transaction_demo.sql

# MongoDB (cần replica set)
node database-demo/mongo_db_demo/03_transaction_demo.js
```

**Cần chụp màn hình:** Kết quả COMMIT thành công và ROLLBACK khi có lỗi.

### 4.4 Concurrency Control

```bash
# SQL Server — Dùng 2 cửa sổ SSMS
database-demo/sql_sv_demo/04_concurrency_control_demo.sql

# MongoDB
node database-demo/mongo_db_demo/04_concurrency_control_demo.js
```

**Cần chụp màn hình:** Kết quả ngăn chặn oversell (đặt quá tồn kho).

### 4.5 Backup & Recovery

```bash
# SQL Server
database-demo/sql_sv_demo/05_backup_recovery_demo.sql
# (Chỉnh sửa đường dẫn backup trong script trước khi chạy)

# MongoDB — Xem hướng dẫn
database-demo/mongo_db_demo/05_backup_recovery_demo.md
```

**Cần chụp màn hình:** Trạng thái trước xoá dữ liệu → sau xoá → sau khi restore.

---

## 5. Kiểm tra 8 loại Query/Update (theo yêu cầu đề bài)

Có thể verify trực tiếp qua ứng dụng hoặc chạy query thủ công trong SSMS:

| Yêu cầu | Demo qua | Query ví dụ |
|---------|----------|-------------|
| **a. INSERT** | Đặt hàng, thêm sản phẩm, tạo voucher | `INSERT INTO Orders ...` |
| **b. DELETE** | Xoá sản phẩm (Admin) | `UPDATE Products SET IsDeleted = 1` |
| **c. UPDATE** | Cập nhật trạng thái đơn, tồn kho | `UPDATE Orders SET Status = ...` |
| **d. Single condition** | Xem chi tiết sản phẩm | `WHERE ProductID = @id AND IsDeleted = 0` |
| **e. Composite condition** | Validate voucher | `WHERE IsActive = 1 AND StartDate <= GETDATE() AND EndDate >= GETDATE()` |
| **f. JOIN** | Chi tiết đơn hàng | `FROM Orders o JOIN Users u ON o.UserID = u.UserID` |
| **g. Subquery** | Danh sách đơn hàng | `(SELECT COUNT(*) FROM OrderItems WHERE OrderID = o.OrderID) AS itemCount` |
| **h. Aggregate** | Admin Dashboard | `SUM(oi.Quantity * oi.UnitPrice)`, `COUNT(*)`, `AVG()` |

---

## 6. Trước khi nộp bài

- [ ] Thay thế screenshot placeholder trong báo cáo/PPT bằng ảnh chụp thực trên máy
- [ ] Kiểm tra thông tin đóng góp của từng thành viên
- [ ] Xác nhận `SQL_PASSWORD` và `MONGO_URI` đúng trong `.env`
- [ ] Nén file nộp: chỉ gồm source code, database scripts, báo cáo PDF, file PPTX
- [ ] **Loại bỏ `node_modules/`** trước khi nén (dùng `npm install` để tái tạo)

```bash
# Lệnh nén (macOS/Linux)
zip -r BinhTinhStore_Submit.zip . \
  --exclude "*/node_modules/*" \
  --exclude "*/.env" \
  --exclude "*/.git/*"
```

---

*Cập nhật lần cuối: Tháng 5/2026 — BinhTinhStore DBMS Assignment*

### SePay Sandbox

1. Kích hoạt SePay Payment Gateway Sandbox tại my.sepay.vn. Điền `SEPAY_MERCHANT_ID`, `SEPAY_SECRET_KEY` và `SEPAY_IPN_SECRET` vào file môi trường demo. Sử dụng URL công khai của website cho `PUBLIC_URL`.
2. Trong cấu hình IPN Sandbox, chọn `SECRET_KEY`, nhập cùng giá trị `SEPAY_IPN_SECRET` và đặt URL thành `https://<demo-host>/api/v1/payments/sepay/ipn`. Khi phát triển cục bộ, có thể dùng [SePay CLI để chuyển tiếp IPN](https://developer.sepay.vn/en/agents/cli/cong-thanh-toan) đến API.
3. Áp dụng migration `024_sepay_invoice.sql` qua lệnh migration của dự án, rồi khởi động lại backend với cấu hình mới. Thử một đơn giỏ hàng và một đơn đấu giá. Sau khi thanh toán giả lập, trang đơn hàng phải tự chuyển từ đang chờ sang đã thanh toán.
