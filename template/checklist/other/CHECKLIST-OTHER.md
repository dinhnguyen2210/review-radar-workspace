# ✅ CHECKLIST RÀ LỖI — CROSS-CUTTING / OTHER (ReviewRadar)

> Tách từ `CHECKLIST-AUDIT.md` gốc — giữ nguyên số mục để tham chiếu chéo không đổi.
> Phạm vi: các mục xuyên suốt cả 2 repo (secrets, convention, contract, testing, CI/CD, deploy).
> Quy ước đánh dấu & mức độ: xem `../CHECKLIST-AUDIT.md`.

---

## 3.4 🔒 SECURITY — Dữ liệu & Bí mật

> Áp cho cả 2 repo (role `both` trong bản HTML). Các mục 3.1–3.3 (JWT, OAuth token, IDOR/input) nằm ở `../backend/CHECKLIST-BACKEND.md`.

- [ ] 🔴 Không có secret/token/API key nào bị **commit** vào git — quét `.env`, `*.env`, key trong code
- [ ] 🟠 `.env.example` / `.env.local.example` chỉ chứa **placeholder**, không phải giá trị thật
- [ ] 🟠 Mật khẩu (nếu có đăng nhập bằng email) hash bằng `bcrypt/argon2`, không lưu plaintext
- [ ] 🟡 Response không trả field nhạy cảm (passwordHash, token mã hoá) — chọn field rõ ràng, không `select *`
- [ ] 🟠 Endpoint `/health` không lộ thông tin nhạy cảm (version chi tiết, biến env) — *xem `health/health.controller.ts`*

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

## 11 (phần Deploy & Env)

- [ ] 🔴 Có `.env.example` (BE) và `.env.local.example` (FE) liệt kê **đủ** biến bắt buộc
- [ ] 🟠 CORS/redirect_uri/OAuth callback cấu hình đúng domain production (khác dev)
- [ ] 🟠 Backend chạy sau reverse proxy có `trust proxy` đúng để lấy IP thật (dùng cho rate limit/log)
