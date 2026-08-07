# 05 — Vận hành và bảo mật

> ⚠️ **Không commit vào repo:** domain production thật, chuỗi kết nối DB, mật khẩu, token,
> khoá API. Tài liệu và `DEPLOY.md` dùng placeholder (`<domain-api>.up.railway.app`) là có
> chủ đích. Giá trị thật nằm ở dashboard Railway/Vercel/Neon.

## 0. Runbook — checklist & footgun trước khi deploy

Một trang để không phải nhớ. Gom mọi bẫy vận hành đang rải khắp 05/06 vào đây.

**🔴 Ràng buộc cứng — API chỉ được chạy 1 instance.** Cron producer + `SyncWorker` +
`AlertsWorker` chạy **chung process** với API (`node dist/main`). Nếu scale API lên >1 instance
(kể cả chỉ để HA), cron `@nestjs/schedule` **bắn trên mọi instance** ⇒ mỗi vòng `sync-all`
enqueue trùng, và cảnh báo có thể nhân đôi (`jobId` theo connection của BullMQ chặn job trùng ở
tầng queue, nhưng producer vẫn chạy N lần). **KHÔNG bật autoscale trên Railway** khi worker còn
chung process. Muốn HA/scale thật thì **tách worker ra một service riêng trước** (xem hướng ở
[06 §nợ kỹ thuật](06-todo-and-backlog.md) / mục "tách worker"), hoặc đổi cron in-process sang
BullMQ **repeatable job** (dedupe theo `repeat.key`, an toàn với nhiều instance).

**Checklist trước mỗi lần deploy:**

- [ ] **Migration trước, code sau.** `npm run prisma:deploy` chạy từ máy dev/CI với `DIRECT_URL`
  production **truyền inline** — KHÔNG nhét vào Railway start command (sẽ **treo**). Xác nhận host
  đang nhắm bằng cách so với Railway dashboard, đừng suy từ hình dạng chuỗi (A9: `.env` staging
  *giống công thức production* nên rất dễ kết luận sai).
- [ ] **Mọi migration backward-compatible (expand/contract).** Luôn có khoảng schema-mới + code-cũ.
  Đổi tên cột / thêm `NOT NULL` / thêm unique lên bảng có dữ liệu ⇒ **tách hai lần deploy**.
- [ ] **Thứ tự push:** 2 subrepo trước → repo workspace sau (con trỏ submodule không trỏ commit chưa push).
- [ ] **Hai biến FE dễ nhầm:** `NEXT_PUBLIC_API_URL` **phải kèm `/api`**; `NEXT_PUBLIC_API_BASE`
  là host trần (chỉ dựng link Google SSO). Nhầm là hỏng im lặng.
- [ ] **`ENCRYPTION_KEY` không hoàn tác** — đổi nó làm chết mọi token đã mã hoá. Không rotate mù.
- [ ] **Start command Railway = `node dist/main` trần.**
- [ ] **CI xanh mới merge** (CI là tín hiệu, không chặn cứng — xem §5).

## 1. Hạ tầng

| Thành phần | Nơi chạy |
|---|---|
| Backend API (+ cron + 2 worker trong cùng process — ⚠️ **khoá 1 instance**, xem §0) | Railway |
| Frontend | Vercel |
| PostgreSQL | Neon (có nhánh staging riêng) |
| Redis | Upstash |
| Email | Resend |
| Telegram | Bot dùng chung toàn hệ thống |

### 1.1. Xin quyền API nền tảng (gộp từ `03-API-VERIFICATION` đã xoá)

- **Google Business Profile API** KHÔNG bật là dùng ngay — phải **submit request và chờ
  Google duyệt** (vài ngày → vài tuần, không cam kết timeline). Điều kiện: có **GBP đã xác
  minh** (lý tưởng active 60+ ngày), **website doanh nghiệp hợp lệ**, và **use case rõ ràng**
  ("công cụ giúp F&B quản lý & trả lời review Google Maps"). ⇒ Nộp đơn **sớm**, đừng để chặn.
- **Facebook**: reviews/ratings API đã **chết** (deprecate Graph v22.0, gọi trả error code 12)
  ⇒ dùng chiến lược **comment-as-review** (kết nối bằng **URL bài viết**, đọc `/{post-id}/comments`).
  Cần quyền `pages_read_engagement` (đọc) + `pages_manage_engagement` (đăng reply).
- Dịch vụ phụ (đăng ký nhanh, không gating): Anthropic (AI), Resend (email — domain `reviewradar.vn`
  **chưa verify** nên gửi từ `onboarding@resend.dev`), Telegram bot, Upstash Redis, Neon, Railway, Vercel.

## 2. Biến môi trường backend

Danh sách đầy đủ trong `review-radar-backend/.env.example`.

**App từ chối khởi động nếu thiếu** (fail-fast, cố ý bỏ mọi fallback hard-code):
`JWT_SECRET`, `ENCRYPTION_KEY`, `APP_URL`.

| Nhóm | Biến |
|---|---|
| CSDL | `DATABASE_URL` (runtime, role `app_user`), `DIRECT_URL` (migration, role owner). **Luật 2026-07-26: `.env` trên máy dev chỉ trỏ local/staging** — chuỗi production chỉ nằm ở env Railway và **truyền inline** cho `npm run prisma:deploy`; xem `review-radar-backend/DEPLOY.md` mục "Chuỗi kết nối" |
| Queue | `REDIS_URL` (`rediss://` tự bật TLS), `SYNC_CRON` (mặc định `*/15 * * * *`) |
| Auth | `JWT_SECRET`, `JWT_EXPIRES_IN`, `REFRESH_TOKEN_TTL_DAYS`, `APP_URL` |
| Mã hoá | `ENCRYPTION_KEY` — **đúng 32 byte** |
| Google | `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`, `GOOGLE_REDIRECT_URI` (đăng nhập, **phải kèm prefix `/api`**), `GOOGLE_BUSINESS_REDIRECT_URI` (kết nối kênh — **phải khác** cái trên) |
| Facebook | `FB_APP_ID`, `FB_APP_SECRET`, `FB_REDIRECT_URI`, `FB_GRAPH_VERSION` (mặc định `v22.0`) |
| AI | `ANTHROPIC_API_KEY`, `AI_MODEL` |
| Cảnh báo | `RESEND_API_KEY`, `ALERT_FROM_EMAIL`, `TELEGRAM_BOT_TOKEN` |
| Khác | `ALLOW_SELF_UPGRADE` (mặc định chặn tự nâng gói) |

`TELEGRAM_CHAT_ID` **đã bỏ** — chat id nay nằm ở `Org.telegramChatId` theo từng org.

`ALERT_FROM_EMAIL` mặc định `onboarding@resend.dev` vì domain `reviewradar.vn` **chưa
verify ở Resend** (tính tới 2026-07-13 domain còn chưa mua) — gửi từ địa chỉ thuộc domain
đó sẽ bị Resend từ chối.

## 3. Biến môi trường frontend

| Biến | Ý nghĩa |
|---|---|
| `NEXT_PUBLIC_API_URL` | **Phải kèm `/api`.** Thiếu ở production ⇒ frontend im lặng gọi về localhost |
| `NEXT_PUBLIC_API_BASE` | Host trần, **không** `/api`. Chỉ dùng dựng link Google SSO |

Rất dễ nhầm hai biến này — nhầm là hỏng im lặng.

## 4. Quy trình deploy

```
1. Migration DB (nếu có)   npx prisma migrate deploy   ← chạy TỪ MÁY DEV/CI, dùng DIRECT_URL
2. Push backend            → Railway tự deploy (start command: node dist/main)
3. Push frontend           → Vercel tự deploy
```

**⚠️ Start command của Railway phải là `node dist/main` trần.** Nhét `prisma migrate deploy`
vào start command sẽ **treo** — đã kiểm chứng.

Hệ quả bắt buộc nhớ: vì migration chạy trước, **luôn có khoảng schema-mới + code-cũ đang
chạy** ⇒ mọi migration phải backward-compatible (expand/contract). Chi tiết ở
[02-database-spec.md §4](02-database-spec.md).

**Code rollback được một click. Migration DB thì không.**

## 5. Quy trình git (giai đoạn hiện tại)

Xác nhận **2026-07-23**: đang giai đoạn testing, chưa có khách thật ⇒ **commit và push
thẳng `main`** ở cả 3 repo, không tạo branch, không mở PR.

Thứ tự push **bắt buộc giữ**: 2 subrepo trước, repo workspace sau — con trỏ submodule không
được trỏ vào commit chưa push.

Khi có khách thật thì mới quay lại quy trình an toàn (staging, PITR, expand-contract kỷ luật hơn).

### CI là tín hiệu, không phải cổng chặn

Hai repo con là **private trên GitHub Free** ⇒ **không bật được** required-status-check:
cả branch protection cổ điển lẫn rulesets đều trả **403 "Upgrade to GitHub Pro or make this
repository public"**. Đây là giới hạn nền tảng, không phải lỗi lệnh.

Quyết định (2026-07-18, xác nhận không nâng Pro): chấp nhận **CI-as-signal** — CI vẫn chạy
và hiện đỏ/xanh trên mọi PR/push, chỉ không chặn cứng merge. Kỷ luật: **CI đỏ thì không merge.**

> Đừng thử lại `gh api` branch-protection/rulesets — sẽ 403. Đừng đề xuất nâng GitHub Pro.

## 6. Bảo mật — những gì đã làm

**Backend:** fail-fast khi thiếu secret; `@nestjs/throttler` (global 100/phút, auth 5/phút);
`helmet`; Google SSO kiểm `email_verified`; token SSO trả về qua **URL fragment** thay vì
query string; cảnh báo khi thiếu `FB_APP_SECRET` ở production; chống prompt-injection trong
prompt trả lời; chặn tự nâng gói trả phí theo mặc định.

**Frontend:** callback đọc token từ `window.location.hash` rồi `history.replaceState` dọn
sạch; security headers + CSP mạnh trong `next.config.mjs` với `connect-src` **khoá vào đúng
origin API**.

> ℹ️ **Fragment `#token=` không mâu thuẫn với CSP `connect-src`** (N6): token đi qua URL
> fragment (không phải query string) nên **không lên server log**, và `history.replaceState`
> xoá nó khỏi thanh địa chỉ/lịch sử ngay sau khi đọc ⇒ không vào history/định tuyến. Ràng buộc
> phải giữ: **không** log `window.location.hash`/href đầy đủ ở bất kỳ analytics/log FE nào.

**Tầng DB:** Row Level Security + FORCE trên 6 bảng nhạy cảm, fail-closed. Chi tiết và cái
bẫy BYPASSRLS: [02-database-spec.md §5](02-database-spec.md).

**Đã vá:** Next.js nâng `14.2.5 → 14.2.35` (CVE-2025-29927, auth-bypass middleware); vá
SSRF của webpack qua `overrides`.

## 7. Những thao tác KHÔNG hoàn tác được

| Thao tác | Hậu quả |
|---|---|
| Đổi `ENCRYPTION_KEY` | **Toàn bộ token trong `Connection` và `*AuthSession` thành rác** ⇒ mọi kết nối của mọi khách chết, phải kết nối lại từ đầu |
| `prisma migrate deploy` | Không rollback được. Phải expand/contract |
| Xoá `Org` | Cascade xuống connection, review, reply, phiên OAuth, vote kênh |
| Rotate mật khẩu DB | Phải cập nhật đồng thời `DATABASE_URL` (Railway) và các nơi dùng `DIRECT_URL` |

> Mật khẩu DB **đã từng lộ trong lịch sử chat phiên 2026-07-09**. Nếu chưa rotate thì nên
> rotate. Cũng vì git history còn dấu vết mật khẩu cũ mà **không được để repo thành public**.

## 8. Việc bảo mật còn hoãn (có chủ đích)

| Việc | Vì sao hoãn |
|---|---|
| Cookie httpOnly thay Bearer/localStorage | FE/BE khác domain ⇒ cookie cross-site, mở lại CSRF. Chỉ xét lại khi về cùng domain cha |
| ~~OAuth `state` / chống CSRF cho luồng OAuth~~ **XONG 2026-08-03 (P0-3)** | Cả 3 luồng (FB connect, Google connect, Google login) đã ký JWT `state` (typ + nonce + hạn 5'); nay thêm lớp **dùng-một-lần**: callback INSERT nonceHash vào bảng `OAuthUsedNonce`, lần hai đụng khoá chính (P2002) ⇒ TỪ CHỐI ⇒ state hợp lệ bị rò không replay lại được. Không cần session store: replay-detection lúc tiêu thụ. Còn hạn chế cố hữu: luồng login cookieless nên `state` không ràng buộc trình duyệt nạn nhân — dùng-một-lần là mức bảo vệ tốt nhất khi chưa có cookie |
| Refresh + thu hồi JWT access token | Access token 15 phút hiện không revoke được giữa chừng |
| CSP nonce (bỏ `'unsafe-inline'`) | Cần đổi cách render |
| Nâng major để vá `npm audit` còn lại (uuid/googleapis, `@nestjs/schedule`, `@nestjs/core`, Next 15/16) | Rủi ro vỡ, làm riêng có kiểm thử |

## 9. Mẹo debug đã dùng được

- `GET /api/auth/google` trả **302** sang Google; header `Location` lộ `client_id` và
  `redirect_uri` mà server đang thực sự dùng ⇒ kiểm biến môi trường **không cần vào dashboard Railway**.
- `GET /api/health/ready` để phân biệt "app sống" với "app sống nhưng DB/Redis chết".
- Sau khi FORCE RLS, Prisma Studio bằng role app **không thấy row nào** là đúng — cần
  `app.bypass_rls='on'`, không phải mất dữ liệu.

## 10. Sai lệch review được chấp nhận — KHÔNG sửa (đã chốt)

Các mục dưới đây bị checklist review gắn cờ 🟠/🔴 nhưng là **quyết định có chủ đích**, không phải
nợ cần vá. Ghi lại ở đây để **lần review sau không cân nhắc lại**. Trong file review
(`review_output/REVIEW-full-*.html`) chúng **không tick** mà đánh dấu **`✋ CHỐT: KHÔNG SỬA`**
trỏ về mục §10 này (`REVIEW_WAIVED`).

| Mục | Quyết định | Vì sao / tham chiếu |
|---|---|---|
| **19-0** ESLint + Prettier gate ở CI | Không thêm cho backend | BE **cố ý** không có config lint/format — "match by hand" (CLAUDE.md cả 2 repo). FE đã có `prettier` + `next lint` (CI chạy lint). Không dựng gate format cứng ở BE để tránh định dạng lại hàng loạt/ồn. Xét lại khi có nhiều người cùng commit. |
| **20-0** Response khớp 100% `CONTRACT-API.md` | Bất biến phải giữ, **không** phải task đóng một lần | CI drift-check (`types:gen` diff `api.gen.ts`) + e2e endpoint phủ phần cơ học; "khớp 100%" là ràng buộc mỗi lần đổi API (dùng PR template mới), không tick "xong" được. |
| **20-4** Version hoá API + changelog | Hoãn | MVP hiện một khách kỹ thuật, chưa có breaking change công khai. Dựng versioning khi có client ngoài tiêu thụ API. |
| **22-0** CI đỏ **chặn** merge | Không ép cứng được | GitHub Free private không bật required-status-check (xem §5.1). Giữ **CI-as-signal**: CI đỏ thì không merge (kỷ luật, không phải cổng). |
| **22-3** Tự chạy `migrate deploy` lúc deploy | **Cố ý thủ công** | `prisma migrate deploy` **treo** trong start command Railway (CLAUDE.md). Migration áp từ dev/CI bằng `npm run prisma:deploy` (qua `DIRECT_URL`) **trước** khi deploy — xem §0, §4. |
| **24-1** CORS/redirect_uri/OAuth domain production | Việc **OPS**, không phải code | Cấu hình trên Railway env + Google/Meta console (§2, §4, §1.1). Không kiểm chứng được từ code trong repo. |
