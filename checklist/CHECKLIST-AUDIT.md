# ✅ CHECKLIST RÀ LỖI — ReviewRadar

> Danh sách kiểm tra lỗi & rủi ro cho toàn dự án, chia theo nhóm.
> Dùng khi **code review PR**, **trước khi merge**, và **trước khi deploy production**.
>
> **Stack thật:** Frontend Next.js (App Router) · Backend NestJS + Prisma · JWT + Google OAuth · 2 repo riêng, giao tiếp REST.

## Cách dùng
- Mỗi mục đánh dấu: `[ ]` chưa kiểm / `[x]` đạt / `[!]` có lỗi cần sửa.
- Mức độ: 🔴 **Chặn merge** (blocker) · 🟠 **Nên sửa** · 🟡 **Tốt nếu có**.
- Cột "Xem ở đâu" chỉ ra file/thư mục cần soi trong repo.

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

## 2. 🎨 FRONTEND — Next.js (App Router)

### 2.1 Kiến trúc App Router
- [ ] 🟠 Phân biệt rõ **Server Component** vs **Client Component**; chỉ thêm `"use client"` khi thật cần (dùng hook/state/event) — *xem `src/app/`*
- [ ] 🔴 **Không** để `"use client"` ở `layout.tsx` gốc nếu không cần — kéo cả cây thành client, mất lợi ích SSR
- [ ] 🟠 Route group `(auth)` / `(dashboard)` có `layout.tsx` riêng đúng mục đích — *xem `src/app/(auth)`, `src/app/(dashboard)`*
- [ ] 🟠 Trang cần bảo vệ có kiểm tra đăng nhập (redirect nếu chưa auth), không render lộ dữ liệu rồi mới đá ra
- [ ] 🟡 Có `loading.tsx` / `error.tsx` cho các route chính để UX mượt khi tải/lỗi

### 2.2 Gọi API & State
- [ ] 🔴 **Base URL API đọc từ env** (`NEXT_PUBLIC_API_URL`), không hardcode `localhost` — *xem `src/lib/api/`, `.env.local.example`*
- [ ] 🟠 API client tập trung một chỗ (interceptor gắn token, xử lý 401 → logout/refresh) thay vì `fetch` rải rác — *xem `src/lib/api/`*
- [ ] 🟠 React Query (`query-provider.tsx`) cấu hình `staleTime`, `retry` hợp lý; không refetch vô tội vạ
- [ ] 🟠 Query key đặt nhất quán và **invalidate đúng** sau mutation (duyệt/đăng reply → refresh danh sách review)
- [ ] 🟡 Có xử lý optimistic update hoặc loading state cho hành động đăng reply

### 2.3 Auth phía client
- [ ] 🔴 Token lưu **an toàn**: ưu tiên **httpOnly cookie**. Nếu buộc dùng `localStorage`, phải ý thức rủi ro XSS — *xem `src/lib/auth.ts`, `src/hooks/use-auth.ts`*
- [ ] 🟠 Không log token ra console; không nhét token vào URL
- [ ] 🟠 Xử lý hết hạn token: bắt 401 toàn cục → điều hướng về đăng nhập, xoá state cũ
- [ ] 🟡 Callback OAuth (`src/app/auth/`) xử lý cả nhánh lỗi (user từ chối cấp quyền), không chỉ nhánh thành công

### 2.4 UI / UX / Accessibility
- [ ] 🟠 Có xử lý 3 trạng thái: **loading / empty / error** cho danh sách review, kênh, dashboard
- [ ] 🟠 Nút thao tác nguy hiểm (ngắt kết nối kênh, huỷ gói) có xác nhận trước
- [ ] 🟡 Ảnh dùng `next/image`; icon/nút có `aria-label`; form input có `<label>` liên kết
- [ ] 🟡 Responsive tốt trên mobile (sidebar: Tổng quan / Đánh giá / Kết nối / Gói & hạn mức / Cài đặt)
- [ ] 🟡 Không có warning `key` khi render list; không mutate state trực tiếp

### 2.5 Type & Contract khớp Backend
- [ ] 🔴 Kiểu dữ liệu ở `src/types/index.ts` **khớp** response backend (theo `CONTRACT-API.md`) — lệch type là nguồn bug số 1
- [ ] 🟠 Không dùng `any` cho response API; enum/union khớp backend
- [ ] 🟠 CI `type-drift-check.yml` chạy được và không bị bỏ qua — *xem `.github/workflows/`*

---

## 3. 🔒 SECURITY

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

## 4. ⚡ PERFORMANCE

### 4.1 Backend & Query
- [ ] 🔴 **Chống N+1 query**: dùng `include`/`select` của Prisma thay vì query trong vòng lặp (ví dụ list review kèm reply) — *xem `reviews/`, `dashboard/`*
- [ ] 🔴 Danh sách luôn **phân trang** (cursor/offset), không `findMany()` trả toàn bộ bảng review
- [ ] 🟠 Chỉ `select` field cần dùng, không lấy dư cột nặng
- [ ] 🟠 Endpoint dashboard (thống kê) có cache ngắn hoặc query tối ưu, không tính lại nặng mỗi request — *xem `dashboard/`*
- [ ] 🟡 Sync worker chạy nền (không chặn request); có giới hạn batch size khi gọi provider

### 4.2 Frontend
- [ ] 🟠 React Query `staleTime` hợp lý để tránh refetch thừa; dùng `keepPreviousData` khi phân trang
- [ ] 🟠 Import nặng (chart, editor) dùng `dynamic()` / lazy load
- [ ] 🟡 `next/image` cho ảnh; tránh re-render lớn do context đặt sai chỗ
- [ ] 🟡 Bundle không kéo lib server-only vào client; kiểm tra kích thước bundle route dashboard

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

## 6. 📐 CONVENTION (Quy ước code)

- [ ] 🟠 ESLint + Prettier bật ở **cả 2 repo**, CI fail nếu vi phạm; không commit code chưa format
- [ ] 🟠 `tsconfig` bật `strict: true`; không tắt rule để "cho qua" — tránh `any` ngầm
- [ ] 🟠 Đặt tên nhất quán: file `kebab-case`, class `PascalCase`, biến/hàm `camelCase`, hằng `UPPER_SNAKE`
- [ ] 🟡 Cấu trúc module NestJS theo domain (auth, reviews, connections…) — đã đúng, giữ nguyên quy ước này khi thêm mới
- [ ] 🟡 Không còn `console.log` debug, code chết, import thừa, comment `// TODO` bỏ ngỏ không ticket
- [ ] 🟡 Commit theo Conventional Commits (`feat:`, `fix:`, `chore:`) để đồng bộ với `MERGE-GUIDE.md`

---

## 7. 🔗 API CONTRACT & TYPE-DRIFT

- [ ] 🔴 Response backend **khớp 100%** với `CONTRACT-API.md` (tên field, kiểu, nullable, format lỗi)
- [ ] 🔴 `openapi.ts` sinh spec đầy đủ; type frontend đối chiếu được với spec (theo `SHARED-TYPES-STRATEGY.md`)
- [ ] 🟠 Đổi contract phải cập nhật **đồng thời** cả 2 repo + tài liệu; PR có nhắc mục này (dùng PR template)
- [ ] 🟠 CI `type-drift-check` là **bắt buộc pass** trước merge, không set `continue-on-error`
- [ ] 🟡 Version hoá API khi có breaking change; ghi rõ trong changelog

---

## 8. 🧪 TESTING

- [ ] 🔴 **Độ phủ test đang yếu — chỉ có 1 file spec (`facebook.provider.spec.ts`).** Bổ sung test cho phần rủi ro cao trước:
  - [ ] `OwnerGuard` (đúng/sai chủ sở hữu → 403)
  - [ ] `jwt.strategy` (token hợp lệ / hết hạn / sai chữ ký)
  - [ ] `crypto.util` (mã hoá → giải mã ra đúng giá trị gốc)
  - [ ] `sync.worker` (idempotent: chạy 2 lần không tạo trùng)
  - [ ] `ai.service` (nội dung ra ở trạng thái nháp, không tự đăng)
- [ ] 🟠 Có test cho luồng auth (login/refresh) và ít nhất 1 e2e cho endpoint review
- [ ] 🟠 Frontend: test component/hook trọng yếu (`use-auth`, api client xử lý 401)
- [ ] 🟡 Test chạy trong CI, có ngưỡng coverage tối thiểu (dù thấp) để không tụt tiếp

---

## 9. 🔄 CI/CD & DEVOPS

- [ ] 🟠 CI mỗi repo chạy: install → lint → typecheck → test → build; PR đỏ thì **chặn merge**
- [ ] 🟠 `type-drift-check.yml` hoạt động đúng và không bị skip
- [ ] 🟠 Bí mật deploy nằm trong secret store (GitHub Secrets/hosting), không trong repo
- [ ] 🟠 Prisma: chạy `migrate deploy` tự động lúc deploy backend; không auto `db push` production
- [ ] 🟡 Build FE/BE thành công với biến env production mẫu trước khi release

---

## 10. 📊 LOGGING & MONITORING

- [ ] 🟠 Log có cấu trúc (JSON), có `requestId`/`userId`, **không log token/mật khẩu/PII**
- [ ] 🟠 Lỗi provider/sync ghi log đủ để debug (kênh nào, review id nào), có mức độ (warn/error)
- [ ] 🟡 Có health check + cảnh báo khi sync worker fail liên tục hoặc token kênh hết hạn hàng loạt — *xem `alerts/`*
- [ ] 🟡 Theo dõi số lần gọi AI & chi phí (billing) để tránh vượt hạn mức gói

---

## 11. 🌍 DEPLOY & ENV / I18N & A11Y

### Deploy & Env
- [ ] 🔴 Có `.env.example` (BE) và `.env.local.example` (FE) liệt kê **đủ** biến bắt buộc
- [ ] 🟠 CORS/redirect_uri/OAuth callback cấu hình đúng domain production (khác dev)
- [ ] 🟠 Backend chạy sau reverse proxy có `trust proxy` đúng để lấy IP thật (dùng cho rate limit/log)

### i18n & a11y (nếu áp dụng)
- [ ] 🟡 Chuỗi UI tập trung, dễ dịch; hiện dùng tiếng Việt (sidebar: Tổng quan/Đánh giá/Kết nối/Gói & hạn mức/Cài đặt)
- [ ] 🟡 Định dạng ngày/giờ, số nhất quán theo locale
- [ ] 🟡 Tương phản màu đạt WCAG AA; thao tác được bằng bàn phím; focus state rõ ràng

---

## 12. 🖼️ UI / GUI — Giao diện người dùng (Frontend)

> Rà soát **chất lượng giao diện** ReviewRadar dựa trên layout thật: sidebar trái (logo teal + 5 mục **Tổng quan / Đánh giá / Kết nối / Gói & hạn mức / Cài đặt**) và vùng nội dung bên phải.
> *Xem ở đâu:* `frontend/src/app/(dashboard)/**`, `frontend/src/components/**`, `frontend/src/app/globals.css` (hoặc `tailwind.config.ts`).

### 12.1 Layout & Cấu trúc trang
- [ ] 🟠 Layout dashboard tách bằng route group (`(dashboard)/layout.tsx`) — sidebar + header render 1 lần, không lặp ở mỗi page — *xem `app/(dashboard)/layout.tsx`*
- [ ] 🟠 Vùng nội dung có `max-width` + padding nhất quán giữa các trang (không trang rộng trang hẹp)
- [ ] 🟡 Header/topbar cố định (sticky) khi cuộn dài; sidebar cuộn độc lập với nội dung
- [ ] 🟡 Khoảng cách (spacing scale) dùng token thống nhất (4/8/12/16px…), không hardcode lẻ tẻ

### 12.2 Sidebar & Điều hướng
- [ ] 🔴 Mục đang active tô đúng trạng thái (nền teal nhạt + chữ đậm, có dot bên phải như thiết kế) dựa trên `usePathname()`, không hardcode — *xem `components/Sidebar.tsx`*
- [ ] 🟠 Mỗi item sidebar là `<a>`/`<Link>` thật (điều hướng được, mở tab mới được), không phải `<div onClick>`
- [ ] 🟠 Icon có `aria-hidden`; item có nhãn text rõ ràng cho screen reader
- [ ] 🟠 Dot "có thông báo" ở mục **Kết nối** phản ánh state thật (kênh lỗi/hết hạn token), không phải chấm tĩnh trang trí
- [ ] 🟡 Sidebar collapse được trên màn nhỏ (hamburger) hoặc ẩn hợp lý ở mobile
- [ ] 🟡 Trạng thái active giữ đúng khi refresh trang (không nhảy về Tổng quan)

### 12.3 Responsive
- [ ] 🟠 Kiểm tra 3 breakpoint: mobile (~375px), tablet (~768px), desktop (~1280px) — không vỡ layout, không tràn ngang
- [ ] 🟠 Bảng danh sách review có xử lý mobile (scroll ngang hoặc chuyển card), không cắt mất cột
- [ ] 🟡 Font-size & touch target ≥ 44px trên mobile; nút không sát mép
- [ ] 🟡 Ảnh/avatar dùng `next/image` với `sizes` phù hợp, không tải ảnh to trên mobile

### 12.4 Trạng thái dữ liệu (Loading / Empty / Error)
- [ ] 🔴 Mọi màn gọi API đều có **3 trạng thái**: loading (skeleton/spinner), empty (chưa có dữ liệu), error (thông báo + nút thử lại) — *xem các page dùng React Query*
- [ ] 🟠 Empty state có hướng dẫn hành động (vd: "Chưa kết nối kênh nào → Kết nối ngay") thay vì màn trắng
- [ ] 🟠 Error state hiển thị message thân thiện, **không** lộ stack trace/response thô
- [ ] 🟠 Skeleton khớp bố cục thật (đúng số dòng/cột) để tránh layout shift khi data về
- [ ] 🟡 Nút đang submit có trạng thái `disabled` + loading, chặn double-click

### 12.5 Form & Nhập liệu
- [ ] 🔴 Lỗi validate hiển thị **cạnh field** (không chỉ toast), gắn `aria-describedby` với message lỗi
- [ ] 🟠 Field bắt buộc có dấu hiệu rõ; nhãn `<label htmlFor>` gắn đúng input
- [ ] 🟠 Thông báo lỗi từ backend (4xx/422) map về đúng field, không nuốt lỗi
- [ ] 🟡 Input có `autoComplete`, `inputMode`, `type` đúng (email/password/number)
- [ ] 🟡 Ngăn mất dữ liệu khi lỡ rời trang form đang nhập dở (confirm/beforeunload nếu cần)

### 12.6 Feedback & Toast
- [ ] 🟠 Thao tác thành công/thất bại (kết nối kênh, tạo reply, đổi gói) đều có toast/thông báo rõ ràng
- [ ] 🟠 Toast tự đóng, không chồng vô hạn; lỗi nghiêm trọng thì giữ lại cho người dùng đọc
- [ ] 🟡 Hành động phá huỷ (xoá kênh, huỷ gói) có dialog xác nhận, không xoá ngay lập tức

### 12.7 Nhất quán thị giác (Design System)
- [ ] 🟠 Màu chủ đạo teal/xanh ngọc định nghĩa 1 chỗ (CSS var/Tailwind theme), không rải hex khắp nơi — *xem `tailwind.config.ts` / `globals.css`*
- [ ] 🟠 Button/Input/Card/Badge dùng component tái sử dụng chung, không copy style mỗi trang
- [ ] 🟡 Bo góc, đổ bóng, weight chữ nhất quán toàn app (giống phong cách sidebar mềm mại trong thiết kế)
- [ ] 🟡 Trạng thái review (mới/đã trả lời/nháp AI) dùng badge màu quy ước thống nhất

### 12.8 Accessibility (a11y)
- [ ] 🔴 Điều hướng bằng bàn phím được toàn bộ (Tab/Enter/Esc), **focus ring rõ ràng**, không `outline:none` mà không thay thế
- [ ] 🟠 Tương phản màu đạt WCAG AA (chữ teal trên nền trắng, chữ xám nhạt phải đủ đậm)
- [ ] 🟠 Ảnh/icon chức năng có `alt`/`aria-label`; icon trang trí `aria-hidden`
- [ ] 🟠 Dialog/menu bẫy focus (focus trap) và trả focus về nút mở khi đóng
- [ ] 🟡 Có landmark (`<nav>`, `<main>`, `<header>`) để screen reader nhảy vùng nhanh

---

## 🎯 TOP RỦI RO CAO NHẤT (làm trước tiên)

| # | Rủi ro | Nhóm | Vì sao |
|---|--------|------|--------|
| 1 | Token OAuth kênh có mã hoá khi lưu DB không? | 🔒 Security 3.2 | Có sẵn `crypto.util.ts` — phải xác nhận `connections.service` thực sự dùng |
| 2 | `OwnerGuard` chống IDOR (lọc theo `userId`) | 🔒 Security 3.3 | Truy cập chéo dữ liệu người khác = lỗ hổng nghiêm trọng |
| 3 | `ValidationPipe` global `whitelist:true` | 🖥️ Backend 1.2 | Thiếu → mass-assignment, field lạ lọt vào |
| 4 | N+1 query + phân trang list review | ⚡ Perf 4.1 | Bảng review lớn dần, dễ sập/chậm |
| 5 | Type-drift FE/BE khớp `CONTRACT-API.md` | 🔗 Contract 7 | Nguồn bug runtime phổ biến nhất của kiến trúc 2 repo |
| 6 | Độ phủ test quá mỏng (1 spec) | 🧪 Testing 8 | Không có lưới an toàn khi refactor/merge |
| 7 | Sync worker idempotent + refresh token | 🖥️ Backend 1.7 | Sai → review trùng hoặc worker chết ngầm |

---

> **Quy trình đề xuất:** chạy checklist này theo thứ tự **Security → Backend → Contract → Frontend → Performance → còn lại**.
> Ưu tiên xử lý hết mục 🔴 trước khi merge; mục 🟠 lên ticket; mục 🟡 đưa vào backlog cải thiện.
