# ✅ CHECKLIST RÀ LỖI — BACKEND (ReviewRadar)

> Tách từ `CHECKLIST-AUDIT.md` gốc — giữ nguyên số mục để tham chiếu chéo không đổi.
> Phạm vi: repo `review-radar-backend/` (NestJS + Prisma + PostgreSQL + Redis/BullMQ).
> Quy ước đánh dấu & mức độ: xem `../CHECKLIST-AUDIT.md`.

---

## 1. 🖥️ BACKEND — NestJS

### 1.1 Kiến trúc & Module
- [ ] 🟠 Mỗi module có đủ 3 phần (`*.module.ts`, `*.service.ts`, `*.controller.ts`), không lẫn logic giữa các layer — *xem `backend/src/*/`*
- [ ] 🟠 Business logic nằm ở **service**, controller chỉ nhận request → gọi service → trả về (controller "mỏng")
- [ ] 🟠 Không import vòng (circular dependency) giữa các module — Nest sẽ báo warning khi bootstrap
- [ ] 🟡 `PrismaModule` được `@Global()` hoặc export đúng cách, không khởi tạo `PrismaClient` nhiều lần — *xem `prisma/prisma.module.ts`*
- [ ] 🟠 `PrismaService` có `onModuleInit()` gọi `$connect()` và `enableShutdownHooks()` để đóng kết nối gọn khi tắt app

### 1.2 Validation & DTO
- [ ] 🔴 **Bật `ValidationPipe` global** với `whitelist: true`, `forbidNonWhitelisted: true`, `transform: true` — *xem `main.ts`*. Thiếu cái này = client gửi field lạ vẫn lọt.
- [ ] 🔴 Mọi DTO nhận input (`body`, `query`, `param`) đều có decorator `class-validator` (`@IsString`, `@IsEmail`, `@IsEnum`, `@Min`…) — *xem `*/dto/`*
- [ ] 🟠 Enum (ví dụ trạng thái reply, loại kênh Google/Facebook) validate bằng `@IsEnum`, không để string tự do
- [ ] 🟠 Field phân trang (`page`, `limit`) có `@Min/@Max` để chặn `limit=1000000`
- [ ] 🟡 Dùng `@Transform`/`ParseIntPipe` cho query param số (query luôn về dạng string)

### 1.3 Xử lý lỗi (Error handling)
- [ ] 🔴 Có **Exception Filter global** trả lỗi theo format thống nhất `{ statusCode, message, error, timestamp, path }` — khớp với `CONTRACT-API.md`
- [ ] 🟠 Không "nuốt" lỗi (`catch {}` rỗng); lỗi provider (Google/Facebook API) được bắt và map sang mã lỗi rõ ràng — *xem `providers/`, `sync/`*
- [ ] 🔴 **Không rò rỉ chi tiết nội bộ** ra response (stack trace, câu lệnh SQL, token) khi ở production
- [ ] 🟠 Ném `HttpException` đúng mã: 400 (validate), 401 (chưa đăng nhập), 403 (không phải owner), 404 (không thấy), 409 (trùng), 429 (quá hạn mức)
- [ ] 🟡 Có wrapper retry cho gọi API bên ngoài (Google/Facebook) khi lỗi mạng tạm thời — *xem `sync/`*

### 1.4 Auth & Guard
- [ ] 🔴 Route riêng tư đều có `@UseGuards(JwtAuthGuard)` — *xem `auth/jwt-auth.guard.ts`*
- [ ] 🔴 Route thao tác chủ tài khoản (đăng reply, quản lý kênh, billing) có `OwnerGuard` — *xem `auth/owner.guard.ts`*
- [ ] 🔴 `OwnerGuard` kiểm tra **resource có thuộc về user đang đăng nhập không** (so `resource.userId === req.user.id`), không chỉ check role — chống truy cập chéo dữ liệu (IDOR)
- [ ] 🟠 `jwt.strategy.ts` verify đúng `secret`, `issuer/audience` (nếu có), và có xử lý token hết hạn
- [ ] 🟠 `@CurrentUser()` decorator lấy user từ request đã qua guard, không tin `userId` gửi từ client — *xem `common/current-user.decorator.ts`*

### 1.5 CORS, Header, Cấu hình
- [ ] 🔴 CORS **whitelist đúng domain frontend** (không để `origin: '*'` khi dùng cookie/credentials) — *xem `main.ts`*
- [ ] 🟠 Bật `helmet` cho security headers
- [ ] 🟠 Có `global prefix` (`/api`) hoặc versioning (`/v1`) khớp với client — *xem `main.ts` + `frontend/src/lib/api/`*
- [ ] 🔴 Đọc config qua `ConfigModule`/env, **không hardcode** secret/URL trong code — *xem `.env.example`*
- [ ] 🟠 Validate biến môi trường lúc khởi động (thiếu `JWT_SECRET`, `DATABASE_URL`… thì fail sớm, không chạy nửa vời)

### 1.6 AI Reply & Providers
- [ ] 🟠 Prompt gửi AI **không nhét dữ liệu nhạy cảm** không cần thiết (email khách, token) — *xem `ai/prompts/`, `ai/ai.service.ts`*
- [ ] 🔴 Nội dung AI sinh ra ở trạng thái **nháp/chờ duyệt**, KHÔNG tự đăng — khớp cam kết trong FAQ.md (owner duyệt trước)
- [ ] 🟠 `review-provider.interface.ts` là abstraction chung; Google/Facebook provider implement đầy đủ, không rẽ nhánh `if (google)` rải rác
- [ ] 🟠 Có xử lý timeout + giới hạn số lần gọi khi provider trả lỗi rate-limit (Google/Facebook đều có quota)
- [ ] 🟡 `facebook.provider.spec.ts` có; kiểm tra `google.provider` cũng có test tương ứng

### 1.7 Sync Worker
- [ ] 🟠 Worker đồng bộ review **idempotent** — chạy lại không tạo bản ghi trùng (dùng `upsert` theo external review id) — *xem `sync/sync.worker.ts`*
- [ ] 🟠 Có cơ chế phân trang/incremental (chỉ lấy review mới từ lần sync cuối), không quét lại toàn bộ mỗi lần
- [ ] 🟠 Token OAuth hết hạn được **tự refresh**; nếu refresh fail thì đánh dấu kênh "cần kết nối lại", không crash worker
- [ ] 🟡 Có log/metric số review đã sync mỗi lần chạy để dễ giám sát

---

## 3. 🔒 SECURITY

> Các mục auth **phía client** (lưu token, xử lý 401, OAuth callback UI) nằm ở mục 2.3 trong `../frontend/CHECKLIST-FRONTEND.md`.

### 3.1 JWT
- [ ] 🔴 `JWT_SECRET` đủ mạnh (≥ 32 ký tự ngẫu nhiên), lấy từ env, **khác nhau giữa dev/prod** — *xem `.env.example`*
- [ ] 🔴 Access token có `expiresIn` ngắn (vd 15m–1h); có refresh token nếu cần phiên dài
- [ ] 🟠 Không nhét dữ liệu nhạy cảm (mật khẩu hash, token OAuth) vào payload JWT
- [ ] 🟠 Verify chữ ký + hạn dùng ở mỗi request qua `jwt.strategy.ts`, không tự parse thủ công

### 3.2 OAuth & Token của kênh (Google/Facebook)
- [ ] 🔴 **Access/refresh token của kênh phải được mã hoá khi lưu DB** — *có sẵn `common/crypto.util.ts`, kiểm tra `connections.service.ts` thực sự dùng nó khi lưu*
- [ ] 🔴 Khoá mã hoá (`ENCRYPTION_KEY`) lấy từ env, không commit vào repo, không log
- [ ] 🟠 `state` trong luồng OAuth được kiểm tra chống CSRF; `redirect_uri` nằm trong whitelist — *xem `auth/google.strategy.ts`, `connections/`*
- [ ] 🟠 Scope OAuth xin **tối thiểu** đủ dùng (đọc/trả lời review), không xin dư quyền
- [ ] 🟠 Khi user ngắt kết nối kênh → **revoke token** phía provider và xoá token khỏi DB

### 3.3 Kiểm soát truy cập & Input
- [ ] 🔴 Chống **IDOR**: mọi truy vấn dữ liệu (review, reply, connection, billing) đều lọc theo `userId` của người đăng nhập, không tin id trong URL
- [ ] 🔴 Chống **SQL/NoSQL injection**: dùng Prisma query builder / tham số hoá, KHÔNG nối chuỗi vào `$queryRawUnsafe`
- [ ] 🟠 Rate limit endpoint nhạy cảm (login, gọi AI, đăng reply) — chống brute-force & lạm dụng — vd `@nestjs/throttler`
- [ ] 🟠 Chống mass-assignment: chỉ nhận field trong DTO (đã có `whitelist: true`), không `create({ data: req.body })` thẳng

### 3.4 Dữ liệu & Bí mật
- [ ] 🔴 Không có secret/token/API key nào bị **commit** vào git — quét `.env`, `*.env`, key trong code
- [ ] 🟠 `.env.example` / `.env.local.example` chỉ chứa **placeholder**, không phải giá trị thật
- [ ] 🟠 Mật khẩu (nếu có đăng nhập bằng email) hash bằng `bcrypt/argon2`, không lưu plaintext
- [ ] 🟡 Response không trả field nhạy cảm (passwordHash, token mã hoá) — chọn field rõ ràng, không `select *`
- [ ] 🟠 Endpoint `/health` không lộ thông tin nhạy cảm (version chi tiết, biến env) — *xem `health/health.controller.ts`*

---

## 4.1 ⚡ PERFORMANCE — Backend & Query

- [ ] 🔴 **Chống N+1 query**: dùng `include`/`select` của Prisma thay vì query trong vòng lặp (ví dụ list review kèm reply) — *xem `reviews/`, `dashboard/`*
- [ ] 🔴 Danh sách luôn **phân trang** (cursor/offset), không `findMany()` trả toàn bộ bảng review
- [ ] 🟠 Chỉ `select` field cần dùng, không lấy dư cột nặng
- [ ] 🟠 Endpoint dashboard (thống kê) có cache ngắn hoặc query tối ưu, không tính lại nặng mỗi request — *xem `dashboard/`*
- [ ] 🟡 Sync worker chạy nền (không chặn request); có giới hạn batch size khi gọi provider

---

## 5. 🗄️ DATABASE & PRISMA

- [ ] 🔴 **Migration được commit** và đồng bộ với `schema.prisma`; không sửa DB tay ngoài migration — *xem `prisma/migrations/`*
- [ ] 🔴 Có **index** cho cột hay lọc/sort: `userId`, `connectionId`, `externalReviewId`, `createdAt`, trạng thái review
- [ ] 🔴 Ràng buộc **unique** cho `externalReviewId + connectionId` để `upsert` idempotent (chống review trùng khi sync)
- [ ] 🟠 Quan hệ khai báo `onDelete` rõ ràng (xoá connection → xử lý review/reply liên quan hợp lý)
- [ ] 🟠 Cột lưu token dùng kiểu phù hợp và **đã mã hoá** (liên kết mục 3.2)
- [ ] 🟠 Dùng `$transaction` khi nhiều thao tác phải nguyên tử (vd tạo reply + cập nhật trạng thái review)
- [ ] 🟡 Enum trong DB khớp enum trong DTO backend và type frontend (tránh drift)
- [ ] 🟡 Chiến lược migration khi deploy: `prisma migrate deploy` ở CI/CD, không `db push` trên production

---

## 10. 📊 LOGGING & MONITORING

- [ ] 🟠 Log có cấu trúc (JSON), có `requestId`/`userId`, **không log token/mật khẩu/PII**
- [ ] 🟠 Lỗi provider/sync ghi log đủ để debug (kênh nào, review id nào), có mức độ (warn/error)
- [ ] 🟡 Có health check + cảnh báo khi sync worker fail liên tục hoặc token kênh hết hạn hàng loạt — *xem `alerts/`*
- [ ] 🟡 Theo dõi số lần gọi AI & chi phí (billing) để tránh vượt hạn mức gói
