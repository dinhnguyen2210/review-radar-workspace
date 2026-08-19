# 06 — Việc cần làm và hướng phát triển

Cập nhật **2026-08-05**. Chia làm năm phần: việc đang dở ngay bây giờ, nợ kỹ thuật,
nghiên cứu tính năng mới **dựa trên code hiện có**, đợt thiết kế lại giao diện app
([mục E](#e-thiết-kế-lại-giao-diện-app--xong-cả-5-đợt-e0e4-2026-07-26) — đã xong cả 5 đợt),
và **đợt UX vòng 2 theo review 9 màn hình** ([mục F](#f-đợt-ux-vòng-2--review-uiux-9-màn-hình)).

---

## A. Việc đang dở ngay bây giờ

| # | Việc | Ghi chú |
|---|---|---|
| A1 | ~~**Áp migration lên production**~~ **XONG 2026-08-01** | `add_facebook_post_meta` + `add_review_connection_index` đã áp từ trước; đợt 2026-08-01 áp nốt `enable_rls_channel_interest` + `add_user_token_version` (chạy `prisma:deploy` với `DIRECT_URL` prod truyền inline). ⚠️ **Cả staging lẫn production đều dính P3018** trên `enable_rls_channel_interest` (policy `channelinterest_org_isolation` đã tồn tại nhưng bản ghi `_prisma_migrations` dở dang) — sửa bằng `prisma migrate resolve --applied <migration>` rồi `deploy` (state DB đã đúng sẵn). Host: staging = `ep-autumn-violet-aolfkb3j`, **production = `ep-restless-thunder-ao2p83n1`**. `migrate status` production nay: "up to date" (18/18). Còn lại: dọn row `finished_at=null` rác trong `_prisma_migrations` (cosmetic) |
| A2 | **Commit + push** | Backend → frontend → repo workspace (con trỏ submodule). Subrepo push trước, root sau |
| A3 | ~~Cài Playwright ở máy dev~~ **XONG 2026-07-26** | `npx playwright install chromium` đã chạy; cả 6 spec E2E hiện có đều pass |
| A4 | ~~Thêm E2E cho luồng "Đồng bộ lại"~~ **XONG 2026-08-01** | `e2e/connections-sync.spec.ts` (FE `794807d`): 202 → toast "Đang đồng bộ" + hàng chuyển "Đang đồng bộ…" + gọi đúng id; 429 → toast lỗi (role=alert) hiện thẳng message BE + không rơi vào trạng thái đang đồng bộ. Chạy offline bằng `installApiMock`. Cả 8 spec E2E pass, typecheck + lint sạch |
| A5 | **Kiểm thật trên môi trường chạy** (chủ dự án tự chạy — cần OAuth + tài khoản thật) | Checklist sau deploy: **(1)** kết nối bài Facebook mới → review có về ngay sau vòng sync đầu không; **(2)** bấm "Đồng bộ lại" trên 1 kết nối active → toast "Đang đồng bộ", sau 3–15s dữ liệu mới xuất hiện (FE refetch mốc 3/8/15s); **(3)** 2 kết nối cũ (tạo trước cột `post*`) có tự hiện nội dung bài / ngày đăng / link sau vòng sync kế tiếp không. **Item (3) đã de-risk bằng code 2026-08-01**: `sync.service.ts#backfillFacebookPostMeta` chạy sau MỌI vòng sync thành công (best-effort, nuốt lỗi, chỉ ghi khi lấy được meta) ⇒ kết nối cũ sẽ tự backfill, không cần kết nối lại. Còn lại chỉ cần chủ dự án xác nhận bằng mắt trên live |
| A6 | ~~Commit + push phần giao diện E0–E4~~ **XONG 2026-07-26** | **Cả loạt E đã xong**: FE tới `63bed19`, BE `a11f44e`, root theo sau từng bước. Còn lại: A7 (reviewer soát cả loạt) |
| A7 | ~~**Chạy `frontend-reviewer` soát cả loạt E**~~ **XONG 2026-08-01** | Review một lượt cả loạt E0–E4 + UX A–D + spec e2e mới → **Approve, 0 finding 🔴/🟠**, chỉ 2 mục 🟡 đã sửa ngay (FE `f6e05eb`): #1 xoá tàn dư promo "✦ ReviewRadar" ở đáy sidebar (lặp thương hiệu); #2 topbar account menu + mobile drawer thêm Esc/focus-trap/trả-focus. Kiểm chứng: typecheck+lint sạch, E2E 8/8, i18n parity 1003/1003, contract E4 khớp. Kết quả: `review_output/REVIEW-frontend-2026-08-01.html` (tick 70 mục) |
| A8 | ~~**Chốt quy trình agent cho các đợt sau**~~ **CHỐT 2026-08-01** | **Quyết định: làm thẳng từ phiên root, KHÔNG spawn agent** (builder hay reviewer) trừ khi chủ dự án yêu cầu rõ. Đã sửa `CLAUDE.md` (mục "Per-repo agents") cho khớp — hết mâu thuẫn với cấu hình phiên. Các agent trong `.claude/agents/` vẫn giữ để dùng khi được yêu cầu (vd A7 chạy `frontend-reviewer`) |
| A9 | ~~Đổi `.env` backend sang staging~~ **KHÔNG CẦN — đã đúng từ đầu** | Chủ dự án xác nhận 2026-07-26: `DATABASE_URL` + `DIRECT_URL` trong `review-radar-backend/.env` **đang trỏ nhánh staging**, không phải production. ⚠️ Đừng suy ra môi trường từ hình dạng chuỗi: `.env` dùng `app_user` qua pooler + `neondb_owner` direct — *giống công thức production* nên rất dễ kết luận sai (đã kết luận sai một lần trong phiên 2026-07-26). Cách duy nhất chắc chắn: so host với `DATABASE_URL` trên Railway dashboard. Chuỗi production **không** nằm trong repo lẫn `.env` |
| A11 | ~~**Đối soát + áp migration còn pending trên DB**~~ **XONG 2026-08-06 (theo báo cáo chủ dự án)** | Chủ dự án đã chạy `prisma migrate deploy` trên **cả staging (`ep-autumn-violet-aolfkb3j`) và production (`ep-restless-thunder-ao2p83n1`)** → loạt expand-only còn treo (`add_review_pinned_at`, `add_sla_and_alert_mode`, `add_reply_template`, `add_review_topics`, `add_connection_comment_count`) coi như đã áp. Toàn bộ 28 migration trong repo giờ nằm trên cả 2 DB. **Bằng chứng đóng cửa còn lại (xác nhận bằng mắt như A5):** `prisma migrate status` = "up to date" cả 2 môi trường + 4 sanity check live (ghim review, tạo mẫu trả lời nhanh, mở khối chủ đề Dashboard, không lỗi 500). Repo có sẵn `npm run prisma:status` (read-only, in host) để tái kiểm. Nếu gặp P3018 như A1 → `prisma migrate resolve --applied <migration>` |
| A10 | **Phát hiện từ test live A5 (2026-08-01)** — 4 vấn đề chủ dự án báo, đã chốt hướng | **#1 nút "làm mới" (Đánh giá) không kéo comment mới** → ✅ FE `c27e652`: nay kích sync mọi kết nối active rồi refetch 3/8/15s (`useSyncAllConnections`). **#2 nút xóa kết nối khó thấy (trong menu ⋮)** → ✅ FE `033366e`: đưa ra nút thùng rác hiện rõ. **#3 chưa có "xóa cả Page"** → ✅ FE `033366e`: thêm nút + dialog (xóa song song từng bài, chỉ hiện khi Page >1 bài). **#4 comment bị xóa trên FB** → ✅ **XONG 2026-08-01 theo hướng REPLY-TIME** (chủ dự án đổi ý, KHÔNG dùng đối soát định kỳ): thay vì quét đánh dấu "đã xóa", bắt lỗi lúc TRẢ LỜI — trả lời một comment đã bị xóa nay cho reply **`status='failed'`** với lý do rõ, thay vì `copied` + đánh dấu "answered" như cũ. BE `aa0d860`: `facebook.provider.postReply` nhận diện Graph `error_subcode 33` → `errorCode REPLY_TARGET_DELETED`; `replies.service` ném đúng code → reply `failed`. FE `2af35b0`: bản dịch `errors.REPLY_TARGET_DELETED` (vi+en). Lý do bỏ đối soát: sync incremental (`fetchRecentReviews` truyền `since`) không biết comment nào biến mất; đối soát đầy đủ tốn FB API — reply-time rẻ hơn và đúng vào lúc người dùng thực sự cần biết. 4 unit test mới, build+330 test pass. **Đã deploy (Vercel + Railway auto-deploy) + #4 NGHIỆM THU chức năng trên live 2026-08-01** (chủ dự án xóa comment thật rồi trả lời → hiện đúng "Bình luận này đã bị xóa…"). Verify deploy về sau: `curl <backend>/api/health` trả `commit` SHA; smoke live `npm run test:live` (env `LIVE_*`) |

---

## B. Nợ kỹ thuật đã biết

| # | Việc | Vì sao chưa làm |
|---|---|---|
| B1 | ~~`ChannelInterest` chưa bật RLS~~ **XONG 2026-07-31** | Đã bật RLS+FORCE (migration `enable_rls_channel_interest`, finding P1-2). Đưa về đúng chuẩn "có `orgId` ⇒ có RLS"; `verify:rls` nay có bất biến canh việc này (P1-5) |
| B2 | ~~Jest chưa phủ RLS (đưa `verify:rls` vào CI)~~ **XONG 2026-08-03** | Thêm job `rls` vào `.github/workflows/ci.yml`: dựng Postgres 16 throwaway (service container), `prisma migrate deploy` bằng owner (DIRECT_URL), tạo role `app_user` hạn chế bằng CHÍNH `scripts/create-app-role.sql` của prod, rồi chạy `npm run verify:rls` **kết nối qua app_user** (NOBYPASSRLS) — mấu chốt: superuser bỏ qua RLS nên phải chạy bằng role hạn chế thì phép kiểm cô lập mới thật. Bắt được cả bảng `orgId` mới quên bật RLS. Kiểm thật đầu tiên là chính lần CI chạy (Docker local tắt nên chưa chạy được ở máy dev) |
| B3 | ~~Frontend không có unit test~~ **XONG một phần 2026-08-03 (P1-4)** | Đã thêm **Vitest** + 20 unit test cho các hàm thuần (weekly-trend, dịch lỗi i18n, tiện ích chuỗi); scripts `test:unit`/`test:unit:watch`. Còn lại: test component/hook (visual-regression Playwright vẫn là kênh chính cho phần nặng UI). |
| B4 | ~~`npm audit` lỗ hổng~~ **PHẦN LỚN XONG 2026-08-04** | **BE**: dùng `overrides` ép cùng-major (KHÔNG nâng major framework) — `uuid ^11.1.1` (vá googleapis/gaxios/@nestjs/schedule), `tmp`, `lodash ^4.18.1`, `multer ^2.2.0`, `qs ^6.15.3`, `js-yaml ^4.3.0`, `body-parser ^1.20.6`. Prod audit **13→6 moderate, sạch mọi HIGH**; build+435 test pass. **FE**: nâng **Next 14.2.35→15.5.22 + React 18→19** (+ `@types/react` 19, `eslint-config-next` 15, `postcss ^8.5.22`, `recharts ^2.15.4`) — vá HẾT CVE runtime của Next (SSRF/XSS/cache-poisoning). Chỉ 1 breaking cần sửa: `await cookies()` ở `(dashboard)/layout.tsx`. typecheck+lint+build+20 unit pass. **CÒN (rủi ro cao/không ship, để đợt riêng)**: BE `@nestjs/core`+`file-type` cần **NestJS 11 + Express 5**; FE postcss/sharp Next tự bundle cần **Next 16** (đổi `next lint`→ESLint CLI + Turbopack; `sharp` không khai thác được vì app không dùng `next/image`); dev-tooling (vitest esbuild, openapi-typescript brace-expansion/js-yaml) không ship |
| B5 | ~~Không có audit log~~ **XONG 2026-08-03 (P0-4)** | Bảng `AuditLog` (orgId + userId + action + target + metadata JSON, RLS+FORCE như bảng org khác) + `AuditService.record()` **best-effort** (ghi log lỗi KHÔNG chặn hành động chính). Ghi ở tầng controller (nơi có `AuthUser`) cho 4 nhóm: `connection.connect` (dán tay + OAuth FB + OAuth Google), `connection.disconnect`, `reply.post` (metadata `mode`, KHÔNG ghi nội dung), `org.settings.update` (chỉ ghi TÊN field, không ghi giá trị). Migration `add_audit_log` expand-only, **chưa áp DB** (owner áp như A1). Chưa có endpoint đọc log — để làm khi cần màn "Nhật ký hoạt động". 3 unit test, 398/398 pass |
| B6 | Không có bảng subscription/payment | Cố ý hoãn tới khi chốt mô hình giá |
| B7 | OAuth `state`/CSRF, refresh+revoke JWT, CSP nonce | Cố ý hoãn — xem [05 §8](05-operations-and-security.md) |
| B9 | ~~i18n lỗi backend (Phase 1–3)~~ **XONG 2026-07-25** | Lỗi nghiệp vụ (`code`+`params`), lỗi validate (`fields[]`), và lỗi sync đã lưu (`lastErrorCode`, kèm hiện lý do ra UI — feature C3) đều đã i18n. Xem [03 §3.4](03-business-flows.md). Migration `add_connection_last_error_code` đã apply DB. |
| B10 | ~~**Chưa có luồng quên/đặt lại mật khẩu**~~ **XONG 2026-08-19 (cả 2 repo)** | Đã làm trọn 3 endpoint theo đề xuất: **BE** — bảng mới `PasswordResetToken` (userId + tokenHash SHA-256 + expiresAt + usedAt, **KHÔNG orgId ⇒ KHÔNG RLS** như RefreshToken; migration `add_password_reset_token` expand-only). `POST /auth/forgot-password` (email) → **LUÔN trả `{success:true}`** chống dò email; nếu email tồn tại thì vô hiệu token cũ chưa dùng + tạo token mới (hạn `PASSWORD_RESET_TTL_MINUTES`, mặc định 60') + gửi link qua **Resend** (`AlertsService.sendPasswordResetEmail`). `POST /auth/reset-password` (token+mật khẩu) → chiếm token NGUYÊN TỬ (`updateMany` dùng-một-lần) → set hash mới + `revokeAllForUser` (thu hồi mọi phiên), KHÔNG auto-login. `PATCH /auth/password` (oldPassword+newPassword, JWT) → verify cũ + reissue CẶP token mới cho thiết bị hiện tại + đăng xuất thiết bị khác. Mã lỗi mới: `AUTH_RESET_TOKEN_INVALID/EXPIRED/USED`, `AUTH_PASSWORD_MISMATCH`, `AUTH_NO_PASSWORD_SET`. Rate limit 5/phút. 14 unit test mới (445 pass). Contract §1.7–1.9 + openapi/types sync đủ. **FE** — trang công khai `/forgot-password` + `/reset-password` (Suspense đọc `?token=`), link "Quên mật khẩu?" ở login, card "Đổi mật khẩu" ở Cài đặt (`saveSession` cặp token mới), i18n song ngữ (parity 1189/1189), typecheck+lint+build+unit sạch. **CÒN (ops):** owner áp migration `add_password_reset_token` lên DB (như A1/A11) + đảm bảo `RESEND_API_KEY` set trên Railway (email reset cần nó; chưa có key thì forgot vẫn 200 nhưng không gửi được mail). |

---

## C. Nghiên cứu tính năng mới

Đánh giá dựa trên code thật. **Công**: S = vài giờ, M = 1–2 ngày, L = nhiều ngày.
**Giá trị**: đứng từ góc nhìn chủ quán.

### C1. ~~Ghim bình luận quan trọng~~ **XONG 2026-08-02** — công S

Chủ quán muốn đánh dấu vài bình luận cần theo dõi (khách khiếu nại, khách VIP, phản hồi
lặp lại nhiều lần). Đã làm trọn cả 2 repo (contract sync đầy đủ, `pinnedAt` vào `openapi.json`
+ `api.gen.ts`):

- **BE**: `Review.pinnedAt DateTime?` (nullable ⇒ **expand-only**; migration
  `add_review_pinned_at` — ADD COLUMN + `@@index([orgId, pinnedAt Desc)]`). `DateTime` thay
  `Boolean` để biết *ghim lúc nào* + sắp ghim mới nhất trước (cùng triết lý `toneConfiguredAt`).
  `PATCH /reviews/:id/pin` `{ pinned: boolean }` (đối xứng `/ignore`) — đặt/xoá `pinnedAt`,
  **KHÔNG đụng status**. `ListReviewsDto.pinned="true"` (where `pinnedAt not null`). Thứ tự
  **mặc định** thêm một bậc: `pinnedAt desc NULLS LAST` → `status → rating → reviewedAt`
  (ghim chỉ nổi ở mặc định; có `sortBy` tường minh thì cột đó thắng). `ReviewResponse.pinnedAt`.
  6 unit test mới, `npm test` 336/336 pass.
- **FE**: `pinReview()` + hook `usePinReview` (invalidate `["reviews"]`+`["review",id]`, có
  toast); nút **sao** trên từng dòng Hộp thư (`review-list-item` — sibling của nút chọn dòng,
  không lồng button) + nút sao ở header pane chi tiết (dùng được trên mobile); filter **"Đã ghim"**
  cạnh "Chỉ đánh giá xấu". i18n vi+en (`pin/unpin/pinnedOnly/pinnedToast/...`), parity 1016/1016.
  typecheck + lint + build sạch.

**Bẫy đã giữ đúng:** không gộp "ghim" vào `Review.status` (`unanswered/answered/ignored`) —
ghim là **trạng thái vuông góc** với đã-trả-lời-hay-chưa.

> **Test E2E FE — XONG 2026-08-02**: `e2e/reviews-features.spec.ts` (C1 ghim, C4 tìm kiếm, C12
> xuất CSV, C10 chip chủ đề), `reviews-bulk-reply.spec.ts` (C7), `settings-features.spec.ts` (C6
> mẫu, C9 chế độ cảnh báo, C13 số liệu kênh), `dashboard-topics.spec.ts` (C10 card),
> `connections-comment-count.spec.ts` (C2a). Playwright mock offline; **19/19 spec pass**. Còn
> lại: **smoke live** (cần môi trường thật) vẫn hoãn.

### C2. Số bình luận thật của bài viết — công M · **(a) XONG 2026-08-02, (b) hoãn**

**(a) Hiển thị tổng số — XONG:** `Connection.postCommentCount Int?` (migration
`add_connection_comment_count`, expand-only). `FacebookProvider.fetchPostMeta` thêm field
`comments.summary(true).limit(0)` → `commentCount` (top-level, khớp cái ta đồng bộ); ghi ở
backfill + lúc connect (chỉ ghi khi lấy được, null giữ số cũ). `ConnectionResponse.postCommentCount`.
FE: connection row hiện **"X/Y bình luận đã đồng bộ"** (`syncedOfTotal`) khi có tổng, lùi về câu cũ
khi null. 3 unit test.

**(b) Đồng bộ luôn cả reply** (`filter=stream`) — 🚫 **CHỐT KHÔNG LÀM (chủ dự án 2026-08-03)**:

Chủ dự án quyết định **không đồng bộ reply** vào hộp thư. Hộp thư chỉ chứa *bình luận của
khách* (đánh giá cần xử lý); câu trả lời của chính quán không phải thứ cần quản lý ở đây. Bỏ
hướng này cũng tránh luôn cái bẫy nghiêm trọng bên dưới, nên **không mở lại trừ khi đổi quyết định**.

> Vì sao hướng này nguy hiểm (ghi lại để không ai "khôi phục" nhầm): với `filter=stream`,
> **reply do chính Page đăng cũng là một comment** — bao gồm **chính câu trả lời mà ReviewRadar
> vừa đăng** ở F4. Nó sẽ quay lại hộp thư như một "đánh giá mới", AI lại soạn trả lời cho câu
> trả lời của chính mình. Vòng lặp tự sinh nội dung.

Nếu về sau đổi ý mà vẫn muốn làm: bắt buộc lấy thêm `from{id}` và **bỏ qua mọi comment có
`from.id === pageId`**, kèm test hồi quy riêng cho đúng tình huống này, và cân nhắc thêm cột
`parentExternalId` trên `Review` để hiển thị dạng cây thay vì danh sách phẳng.

### C3. ~~Hiện lý do kênh chết ra giao diện~~ **XONG 2026-07-25** (kèm i18n Phase 3)

Đã làm i18n-native: thay vì phơi `lastErrorMsg` (chuỗi VN), backend expose **`lastErrorCode`**
(`SYNC_ERROR_AUTH` | `SYNC_ERROR_TEMPORARY`) trong `ConnectionResponse`; FE dịch `syncError.<code>`
(nội suy tên kênh) và hiện dưới badge "Cần kết nối lại" ở `connection-row.tsx`. Chủ quán giờ
phân biệt được **mất quyền / phải kết nối lại** vs **nền tảng lỗi tạm thời kéo dài**.
`lastErrorMsg` (VN, đã làm sạch) vẫn giữ nội bộ cho cảnh báo Telegram/email — KHÔNG expose ra
API (tránh rủi ro lộ raw error). Xem [03 §3.4](03-business-flows.md).

### C4. ~~Tìm kiếm toàn văn trong hộp thư~~ **XONG 2026-08-02** — công M

Param `q` (≤100) trong `ListReviewsDto` → `ReviewsService.buildWhere` thêm `OR` ILIKE
(`contains` + `mode:'insensitive'`) trên `content` **và** `authorName`, AND với các bộ lọc khác;
áp cho cả `GET /reviews/export` (C12). Tie-breaker `id` giữ nguyên. FE: ô tìm kiếm ở thanh lọc
(debounce 400ms, lưu vào URL `q`, reset trang về 1). Khi dữ liệu lớn có thể nâng GIN trigram
(`pg_trgm`) sau — chưa cần ở quy mô MVP.

### C5. ~~Webhook Facebook thay cho polling 15 phút~~ **XONG (code) 2026-08-02** — công L

`GET/POST /api/webhooks/facebook` (public, `ApiExcludeController` — hợp đồng với FB, không vào
openapi/FE). GET trả `hub.challenge` khi `hub.verify_token` khớp env `FB_WEBHOOK_VERIFY_TOKEN`.
POST verify chữ ký `X-Hub-Signature-256` bằng HMAC(`FB_APP_SECRET`) trên **rawBody** (bật
`rawBody:true` ở main.ts) → rút `post_id` từ event `feed`/`comment`/`add` → tìm Connection FB
active khớp `externalId` → `enqueueSyncConnection` (job `sync-connection` sẵn có, dedup). Trả 200
nhanh; cron 15' vẫn là **lưới an toàn**. 12 unit test (verify chữ ký, extract, handle).

> **⚠️ Còn bước OPS (chủ dự án làm, không phải code):** trong Facebook App Dashboard đăng ký
> callback URL `https://<backend>/api/webhooks/facebook` + `FB_WEBHOOK_VERIFY_TOKEN`, rồi
> **subscribe Page vào field `feed`**. Chưa làm bước này thì webhook chưa nhận sự kiện (vẫn chạy
> nhờ cron). Không test end-to-end được ở máy dev (cần FB gọi vào) — mới verify bằng unit test.

### C6. ~~Mẫu câu trả lời nhanh~~ **XONG 2026-08-02** — công S–M

Mẫu trả lời soạn sẵn theo org, **đăng thẳng KHÔNG qua LLM** (tiết kiệm quota AI cho review 5★
không nội dung). Đã làm trọn 2 repo:
- **BE**: model `ReplyTemplate` (orgId, title, content, có RLS+FORCE + policy như bảng org khác —
  bất biến P1-5; migration `add_reply_template`). Module CRUD `/reply-templates` (JwtAuthGuard,
  owner+manager): GET/POST/PATCH/DELETE, tối đa **30 mẫu/org** (`REPLY_TEMPLATE_LIMIT`), scope
  `forOrg`. **KHÔNG đụng luồng reply**: `postReply(finalText)` sẵn có đã set `source='manual'` +
  không gọi AI/quota. 8 unit test.
- **FE**: card **"Mẫu trả lời nhanh"** ở Cài đặt (thêm/sửa/xoá, hint `{ten}`); dropdown **"Chèn
  mẫu"** ở reply-panel → điền nội dung (thay `{ten}` = tên khách, fallback "quý khách") vào ô
  soạn, rồi đăng qua `POST /reply` như thường. `AiUsage` đo được chênh lệch trước/sau.

### C7. ~~Trả lời hàng loạt~~ **XONG 2026-08-02** — công M

Chốt phạm vi với chủ dự án: **chỉ review 5★ KHÔNG nội dung**. `POST /reviews/bulk-reply`
(`BulkReplyDto { items: [{ reviewId, text }] }`, **1–20 mục**): xử lý tuần tự, mỗi review một
kết quả (`posted`/`copied`/`ineligible`/`failed`), 1 lỗi không hỏng cả lô. **Backend TỰ chặn**
review không đủ điều kiện (chỉ đăng khi `rating===5` + `content` rỗng + `unanswered`) ⇒ dù FE gửi
nhầm review xấu cũng không bị trả lời. Đăng qua đúng luồng `postReply` (`source='manual'`, không
tốn AI). FE: chế độ chọn (checkbox ở dòng đủ điều kiện) + thanh `BulkReplyBar` chọn mẫu (C6) →
**xem trước từng câu** (đã điền `{ten}`) → đăng loạt → toast tổng kết. 6 unit test (đã cân nhắc
queue nhưng lô ≤20 nên xử lý đồng bộ đơn giản hơn, cho kết quả từng mục ngay).

### C8. ~~Nhắc "chưa trả lời sau X giờ" (SLA)~~ **XONG 2026-08-02** — công S

`AlertsCron.scanOverdueReviews` (mặc định mỗi giờ, env `SLA_ALERT_CRON`) quét review **xấu**
(`rating ≤ 2`, tự loại FB null) `status='unanswered'` quá `SLA_ALERT_HOURS` (mặc định **24**,
chốt với chủ dự án) chưa nhắc → enqueue job `sla-reminder` (cùng queue `notifications`, có
retry). Idempotent qua cột mới `Review.slaAlertSent` (**tách** khỏi `alertSent`); nhắc **1
lần/review**; đã trả lời trước khi nhắc thì bỏ. `AlertsService.sendSlaReminderAlert`. SLA luôn
realtime, KHÔNG phụ thuộc `alertMode`.

### C9. ~~Digest hàng ngày thay vì bắn từng cái~~ **XONG 2026-08-02** — công S

Thêm cột `Org.alertMode` (`realtime` mặc định | `daily`). Org chọn `daily`: `AlertsWorker.
handleBadReview` KHÔNG gửi ngay & KHÔNG set `alertSent`; `AlertsCron.sendDailyDigests` (mặc
định **08:00 giờ VN**, env `DIGEST_CRON`) gom review xấu chưa cảnh báo của org thành **1 bản
tin** (`AlertsService.sendBadReviewDigest`), gửi rồi mới set `alertSent`; gửi hỏng thì để ngày
sau gộp lại. Toggle ở FE trong **AlertSettingsCard** (owner). Chốt với chủ dự án: chỉ gom cảnh
báo review xấu; nhắc SLA (C8) vẫn realtime.

### C10. ~~Phân loại chủ đề bằng AI~~ **XONG 2026-08-02** — công M–L

7 nhãn cố định `food/service/price/ambience/delivery/hygiene/other` (chốt với chủ dự án). Schema
`Review.topics String[]` + `topicsAt DateTime?` (migration `add_review_topics`, expand-only).
`ClassificationCron` (env `CLASSIFY_CRON`, mặc định 10') quét review CÓ nội dung mà `topicsAt` null,
gọi `AiService.classifyTopics` (model rẻ `CLASSIFY_MODEL`/`AI_MODEL`, trả mảng JSON đã `sanitizeTopics`),
ghi `AiUsage` qua `recordClassificationUsage` — **TÁCH khỏi quota reply** (không tăng `aiQuotaUsed`).
Lỗi AI → không set `topicsAt` (thử lại). `GET /dashboard/topics` đếm nhãn theo org (giảm dần).
FE: chips nhãn ở pane chi tiết review + card **"Chủ đề nổi bật"** ở Dashboard (tự ẩn khi chưa có).
`ReviewResponse.topics`. 18 unit test (sanitize, classifyBatch, topicStats). Nội dung rỗng → đánh
dấu đã xử lý không tốn AI.

### C11. Mời thành viên / phân quyền — công M · **XONG cả 2 phần 2026-08-04**

> **Phần 1 (mời & phân quyền) đã làm trọn 2 repo 2026-08-04** theo phương án v1 **1-user-1-org**
> (chủ dự án chốt). BE: model `OrgInvite` (RLS+FORCE, migration `add_org_invite` — **đã áp DB 2026-08-06**,
> cùng đợt A11), module `members` với `GET /org/members`, `POST /org/members/invites`,
> `DELETE /org/members/invites/:id`, `PATCH/DELETE /org/members/:userId`, và luồng CÔNG KHAI
> `GET /org/members/invites/lookup` + `POST /org/members/accept` (`AuthService.acceptInvite` tạo tài
> khoản mới + auto-login, claim lời mời nguyên tử chống double-accept). Chốt an toàn: **chỉ mời được
> email CHƯA có tài khoản** — vừa giữ 1-user-1-org (người nhận luôn tạo tài khoản mới ⇒ chỉ thuộc 1
> org, không đụng JWT/đổi-org) vừa chặn đường "chiếm tài khoản cũ" bằng link mời. Gỡ thành viên thu
> hồi luôn phiên (`revokeAllForUser`); chặn gỡ/hạ owner cuối. Contract §13 + openapi/types sync đủ.
> 19 test BE mới (431/431 pass). FE: card "Thành viên" ở Cài đặt (owner) + trang công khai
> `/accept-invite` + i18n song ngữ (parity 1131/1131). typecheck+lint+unit+build sạch.
>
> **Phần 2 (gán đánh giá cho người xử lý) XONG 2026-08-04.** BE: `Review.assigneeId` (nullable,
> FK User onDelete SetNull, migration `add_review_assignee` — **đã áp DB 2026-08-06** (đợt A11), expand-only) VUÔNG GÓC
> với status; `PATCH /reviews/:id/assign {assigneeId|null}` (kiểm assignee thuộc org, không thì
> `REVIEW_ASSIGNEE_NOT_IN_ORG`); `ListReviewsDto.assigneeId` để lọc; `ReviewResponse.assignee
> {id,name}` trên MỌI endpoint trả review (include dùng chung). Contract §3.6 + sync đủ; 4 test mới
> (435/435). FE: chip người phụ trách + control giao trong pane chi tiết (owner chọn bất kỳ thành
> viên qua `GET /org/members`; manager "Giao cho tôi"/"Bỏ giao" self-serve — không cần danh sách) +
> filter **"Được giao cho tôi"** (`?assignee=me` → userId của mình) ở Hộp thư + i18n song ngữ
> (1140/1140). typecheck (bắt fixture E2E thiếu `assignee` — đúng tác dụng types sinh) + lint + unit
> + build sạch.

> Chủ dự án yêu cầu **mô tả rõ chức năng để chốt phạm vi trước, chưa code**. Phần dưới là đặc
> tả gốc (Phần 1 nay đã theo phương án giới hạn hơn: chỉ mời email chưa có tài khoản).

**Vấn đề.** Hiện mỗi org chỉ có đúng một người dùng thao tác: người đăng ký trở thành
`OrgMember` với `role='owner'`. Schema đã có sẵn `OrgMember.role` (`owner | manager`) và
`@@unique([userId, orgId])`, nhưng **không có đường nào để đưa người thứ hai vào org** — quán
có quản lý ca / nhiều nhân viên trực đánh giá không dùng chung được một tài khoản mà không chia
sẻ mật khẩu. `OwnerGuard` đã phân biệt owner với thành viên thường ở tầng route; cái thiếu là
(1) mời người vào org và (2) một khái niệm "ai phụ trách đánh giá này".

**Phạm vi đề xuất (2 phần, có thể tách 2 đợt):**

**Phần 1 — Mời thành viên & phân quyền (lõi C11).**
- **Vai trò**: giữ đúng 2 mức đã có, không phát minh thêm:
  - `owner` — toàn quyền: kết nối/ngắt kênh, đổi cài đặt org, gói & thanh toán, **quản lý thành
    viên** (mời/đổi vai trò/gỡ). Là các route đang sau `OwnerGuard`.
  - `manager` — vận hành hằng ngày: xem hộp thư, soạn/đăng trả lời, ghim, xuất CSV. **Không**
    đụng cài đặt org, gói, kết nối, hay thành viên.
- **Mời bằng email** (không cần người được mời có sẵn tài khoản):
  - Model mới `OrgInvite { id, orgId, email, role, tokenHash, expiresAt, acceptedAt?, invitedByUserId, createdAt }`
    — token thô gửi qua email, **lưu hash** (giống `RefreshToken`); có RLS+FORCE + policy như
    mọi bảng có `orgId` (bất biến P1-5). Hết hạn ví dụ 7 ngày; `@@unique([orgId, email])` để
    không mời trùng.
  - `POST /org/members/invite {email, role}` (OwnerGuard) → tạo invite + gửi email (tái dùng
    hạ tầng Resend của F5) chứa link `.../accept-invite?token=…`.
  - `POST /org/members/accept {token}`:
    - Người **chưa có tài khoản** → đăng ký (đặt mật khẩu) rồi gắn `OrgMember`.
    - Người **đã có tài khoản** (đang đăng nhập) → chỉ gắn `OrgMember(role)` cho org đó.
    - ⚠️ **Bẫy đa-tenant phải chốt trước khi code**: toàn hệ thống hiện coi *1 user = 1 org*
      (`auth.service` lấy `findFirst OrgMember where userId` để dựng `app.current_org_id`; JWT
      chỉ mang một `orgId`). Cho một user thuộc **nhiều** org đòi cơ chế **chọn/đổi org đang
      xem** (org switcher + orgId trong JWT/refresh theo phiên). Nếu chưa muốn mở hộp đó: giới
      hạn v1 = **một user chỉ thuộc một org** (accept vào org thứ hai → từ chối với thông báo
      rõ). Khuyến nghị v1 chọn cách giới hạn này để không phải đụng luồng phiên đăng nhập.
  - `GET /org/members` (OwnerGuard) liệt kê thành viên + lời mời đang treo; `PATCH /org/members/:userId {role}`
    đổi vai trò; `DELETE /org/members/:userId` gỡ (chặn tự gỡ owner cuối cùng — org phải luôn có ≥1 owner).
- **FE**: card "Thành viên" trong Cài đặt (chỉ owner thấy): danh sách thành viên + vai trò,
  form mời, nút đổi vai trò/gỡ; trang `/accept-invite` công khai nhận token. i18n song ngữ.

**Phần 2 — Gán đánh giá cho người xử lý (tuỳ chọn, đi kèm).**
- `Review.assigneeId String?` (nullable ⇒ expand-only; FK tới `User`, `onDelete: SetNull`).
  Cột này **vuông góc** với `status` (giống `pinnedAt`) — gán ≠ đã trả lời.
- `PATCH /reviews/:id/assign {userId | null}` (chỉ nhận user thuộc cùng org).
- `ListReviewsDto.assigneeId` để lọc "đánh giá của tôi"; `ReviewResponse.assignee { id, name }`.
- FE: chip người phụ trách + bộ lọc "Được giao cho tôi" ở Hộp thư.

**Ràng buộc phải giữ:** vai trò chỉ 2 mức đã có (đừng thêm enum mới); mọi bảng mới có `orgId`
phải RLS+FORCE (P1-5); `assigneeId` không được nhập vào `status`; contract sync đầy đủ nếu đổi
shape API (`openapi.json` → `api.gen.ts`). **Quyết định treo cho chủ dự án trước khi code:**
v1 giới hạn 1-user-1-org hay mở multi-org ngay (ảnh hưởng lớn tới luồng đăng nhập/JWT).

### C12. ~~Xuất CSV~~ **XONG 2026-08-02** — công S

`GET /reviews/export` dùng CHUNG `ReviewsService.buildWhere`/`buildOrderBy` với `GET /reviews`
(bỏ phân trang, cắt 5000 dòng) → chuỗi CSV có **BOM UTF-8** (Excel đọc đúng tiếng Việt), cột
`Ngày/Kênh/Sao/Khách/Trạng thái/Đã ghim/Nội dung/Trạng thái trả lời`. FE: nút **"Xuất CSV"**
ở header Hộp thư (`exportReviewsCsv` → Blob → tải; qua Bearer nên không dùng `<a href>` trần).

### C13. ~~Chọn kênh tiếp theo bằng dữ liệu~~ **XONG 2026-08-02** — công S

`GET /channel-interest/stats` (**OwnerGuard**) đếm TỔNG HỢP toàn hệ thống số org quan tâm mỗi
kênh (`groupBy channel`, `forSystem` bypass RLS; chỉ trả `channel`+`count`, không lộ org nào),
sắp giảm dần. FE: card **"Nhu cầu kênh sắp ra mắt"** (thanh ngang) ở trang Cài đặt, chỉ hiện
với owner.

---

## D. Thứ tự đề xuất

```
Đợt tới (rẻ, giá trị thấy ngay):   C3 → C1 → C2(a) → C8   ✅ xong
Sau đó (giảm chi phí + giữ chân):  C6 → C9 → C4            ✅ xong
Đầu tư lớn hơn:                    C5 (webhook) → C10 (phân loại) → C2(b: KHÔNG làm)
Khi có khách thật:                 C11 ✅ xong · B5 (audit log) ✅ xong · B6 (thanh toán) ⏸ hoãn
```

> **Trạng thái 2026-08-06:** C1–C13 đã XONG hết (C2(b) chốt không làm; C11 cả 2 phần xong).
> Nút thắt còn lại KHÔNG phải code mà là **ops**: (1) ~~áp loạt migration mới lên DB~~ **XONG 2026-08-06**
> — chủ dự án đã `migrate deploy` cả staging+prod ([A11](#a-việc-đang-dở-ngay-bây-giờ)); (2) đăng ký webhook FB ([C5](#c5-webhook-facebook-thay-cho-polling-15-phút--xong-code-2026-08-02--công-l));
> (3) kiểm thật trên live ([A5](#a-việc-đang-dở-ngay-bây-giờ)). Nợ kỹ thuật còn lại (B4 residual,
> B6, B7) đều **cố ý hoãn**.

**Nguyên tắc chọn việc**: ưu tiên thứ dùng lại được hạ tầng đã có (queue, cảnh báo, adapter,
`AiUsage`) và không đụng tới những chỗ đã ghi rõ là *cố ý làm vậy* trong
[02](02-database-spec.md) và [04](04-requirements-and-status.md).

---

## E. Thiết kế lại giao diện app — **XONG cả 5 đợt (E0–E4) 2026-07-26**

Bắt đầu 2026-07-25 từ góp ý của chủ dự án về thanh header. Chỉ đụng
`review-radar-frontend/`; E4 là phần duy nhất cần backend.

**Nguyên tắc xuyên suốt — kim tự tháp hành động**: xếp trang theo mức cần hành động
giảm dần → *việc phải làm* → *chỉ số* → *đang diễn ra* → *bối cảnh dài hạn*. Và:
**tránh mọi sự lặp lại** (một thông tin chỉ xuất hiện đúng một chỗ).

### E0. Header app — **XONG 2026-07-25** (FE `0072dc6`)

Bỏ `<h1>` tiêu đề trang khỏi topbar (trùng với `<h1>` mỗi page tự render); trái để trống
từ `lg` (sidebar đã có logo), dưới `lg` hiện thương hiệu; phải gom nhóm ngôn ngữ + avatar;
avatar tròn chữ cái đầu thay cho email thô, tên/email chỉ nằm trong menu; menu đóng bằng
Esc + tự đóng khi đổi route; banner onboarding đổi sang nền teal nhạt + icon + nút bấm thật.

File: `components/layout/topbar.tsx`, `components/layout/nav.ts` (xoá bảng `TITLES`),
`components/language-switcher.tsx` (thêm prop `compact`), `i18n/config.ts`
(`LOCALE_SHORT_LABELS`), `components/dashboard/onboarding-hero.tsx`.

### E1. Đợt 1 — **XONG 2026-07-25** (FE `78369d5`)

Thanh việc cần làm + KPI có phân cấp + khối Sức khoẻ kênh + sắp lại thứ tự trang Tổng quan.

File mới: `lib/weekly-trend.ts`, `hooks/use-connections.ts`,
`hooks/use-bad-unanswered-count.ts`, `components/dashboard/action-bar.tsx`,
`components/dashboard/channel-health-card.tsx`.
File sửa: `app/(dashboard)/dashboard/page.tsx`, `hooks/use-connections-attention.ts`,
`i18n/vi.json` + `i18n/en.json` (thêm 17 key, xoá `dashboard.kpiBad`).

Hai thay đổi có chủ ý, đừng "sửa lại": (1) ô KPI *Đánh giá xấu* bị bỏ, thay bằng *Điểm
trung bình* — phần cần hành động của nó đã lên ActionBar và chính xác hơn (chỉ đếm review
xấu **chưa trả lời**); (2) điểm TB bị gỡ khỏi header khối *Phân bố sao* để không trùng ô KPI.

### E2. Đợt 2 — **XONG 2026-07-26** (FE `b4c4a57` + `ddda363`)

Nâng cấp khối nội dung trang Tổng quan (không đụng backend). Bốn phần đều đã làm:

- **E2a. Tab lọc nhanh trong "Đánh giá gần đây"**: `Tất cả | Chưa trả lời | Xấu`, lọc
  client-side trên `DashboardStats.recentReviews` (10 review mới nhất) ⇒ **không thêm
  request**. Cố tình **KHÔNG hiện số đếm trên tab**: con số trong phạm vi 10 review này
  sẽ lệch với KPI/ActionBar (đếm toàn org) và làm người đọc hiểu sai. Tab "Xấu" =
  `rating ≤ 2` và bỏ qua `rating: null` (bình luận Facebook) — đúng như `badOnly` của BE.
- **E2b. Nút "Trả lời"/"Xem" trên từng dòng** → `/reviews?open=<id>`. Tham số `open` là
  **mới**, đã thêm vào `/reviews`: id từ URL được **ghim** (`pinnedId`) để effect "tự chọn
  review đầu tiên" không đè lên — review đó có thể không nằm trong trang danh sách hiện
  tại. `open` bị xoá khỏi URL khi user tự chọn review khác hoặc đổi bộ lọc (một lần dùng).
  Nhãn "Xem" thay cho "Trả lời" khi review đã trả lời/đã bỏ qua.
- **E2c. Phân bố sao bấm được**: mỗi hàng sao → `/reviews?rating=<n>`; hàng `count = 0`
  render bằng `<div>` (không bấm được, không vào focus order).
- **E2d. Khối "Hạn mức AI"** ở cột phải, dưới Phân bố sao: thanh tiến trình từ
  `GET /billing/usage`, ngưỡng màu **giống panel ở `/billing`** (≥70% amber, ≥90% đỏ),
  link nâng gói chỉ hiện từ 70%. `aiQuotaLimit` null/0 ⇒ "không giới hạn"; lỗi API ⇒ ẩn
  hẳn khối (không dựng thêm error state trên trang Tổng quan).
  **Promo card cứng ở cuối sidebar đã bị BỎ HẲN** (chủ dự án chốt 2026-07-26, FE `6590cf4`):
  nó là quảng cáo tĩnh, hiện với mọi user trên mọi trang — kể cả người đã ở gói Pro/Business
  và cả khi hạn mức còn nguyên. Việc nhắc nâng gói giờ chỉ còn ở khối này (có căn cứ) và ở
  mục "Gói & hạn mức" trong nav chính. Đã xoá kèm 3 key `nav.promo*` ở cả hai file i18n.

Hai việc làm kèm để khối E2d không nói sai số:

1. `hooks/use-billing-usage.ts` giữ query key `["billing","usage"]` duy nhất; trang
   `/billing` đã chuyển sang dùng hook này thay cho `useQuery` thẳng.
2. `reply-panel.tsx` invalidate `["billing","usage"]` sau khi **tạo nháp** (chỉ tạo nháp ăn
   hạn mức; lưu/đăng thì không) ⇒ số lượt còn lại cập nhật ngay.

**Soi thử trên browser (Playwright + mock offline, 1440 & 390) đã bắt 3 lỗi, đã sửa ở FE
`ddda363`** — đáng nhớ vì hai cái đầu là bẫy chung của trang này:

1. `?open=<id>` không mở đúng review (pane vẫn tự chọn review đầu danh sách). Hai nguyên
   nhân chồng nhau: `useSearchParams()` **có thể trả rỗng ở lần render đầu** (page nằm
   trong `<Suspense>`) nên `useState(openParam)` mãi là null; và **StrictMode chạy effect
   hai lượt** nên mọi cách "ghim bằng effect" đều bị effect khác xoá ở lượt hai (ref kiểu
   "bỏ qua lần đầu" chỉ chặn được lượt một). Cách đúng: **lấy URL làm nguồn duy nhất** —
   `openedId = openParam ?? selectedId`, thắng ngay ở tầng render, không phụ thuộc thứ tự
   effect. `closeMobileDetail` cũng phải xoá `?open=`, còn key đó thì pane không đóng được.
2. Grid Tổng quan thiếu `items-start`: mặc định `stretch` kéo card "Đánh giá gần đây" cao
   bằng cột phải — cột phải giờ có 3 card nên đáy card trái trống một khoảng lớn.
3. `AiQuotaCard` để chữ amber trong khi thanh đã đỏ (≥90%) — hai thứ nói hai mức độ khác nhau.

File mới: `hooks/use-billing-usage.ts`, `components/dashboard/ai-quota-card.tsx`.
File sửa: `app/(dashboard)/dashboard/page.tsx`, `app/(dashboard)/reviews/page.tsx`,
`app/(dashboard)/billing/page.tsx`, `components/reviews/reply-panel.tsx`,
`i18n/vi.json` + `i18n/en.json` (thêm 15 key), `e2e/helpers/fixtures.ts` +
`e2e/login.spec.ts` (mock `GET /billing/usage` cho test render dashboard).

### E3. Đợt 3 — **XONG 2026-07-26** (FE `44a69f6`)

Khối Xu hướng, không đụng backend. **Hai mục trong kế hoạch cũ đã lạc hậu**: cột chồng
`bad` (đỏ) và line `avgRating` *đã được vẽ từ đợt 1* — đừng "làm lại". Phần thực làm:

- **Tab chỉ số**: *Số lượng* (cột stacked) / *Điểm TB* (line). Trước đây vẽ cả hai cùng lúc
  với 2 trục Y trái/phải — hai thang đo trên cùng một khung 12 cột rất dễ đọc sai (cột cao
  ≠ điểm cao). Chú giải, `aria-label` và trục Y đổi theo chế độ; chú giải chỉ liệt kê chuỗi
  đang thực sự được vẽ.
- **Cột tuần cuối vẽ mờ** (`fillOpacity` 0.4 qua `<Cell>`) + chú thích **riêng theo chỉ số**:
  số đếm bị *thấp giả*, còn điểm TB chỉ *nhiễu hơn* (ít mẫu) — và line không mờ nên nói
  "vẽ mờ" ở chế độ đó là nói sai.
- **Ẩn hẳn khối** khi **dưới 4 tuần có review** (12 cột với 9 cột rỗng trông như lỗi, mà cũng
  không có xu hướng nào để đọc) và **ẩn dưới breakpoint `sm`**. Empty state cũ bỏ ⇒ đã xoá
  key `dashboard.trendEmpty`.
- Chiều cao 256px → **180px** (kể cả skeleton của `next/dynamic`).
- i18n: +6 key, −1 key. Parity vi/en 997 key mỗi bên.

**Hai bẫy đã trả giá để biết — nhớ khi sửa chart:**

| | |
|---|---|
| **recharts + Fragment** | recharts quét children **trực tiếp** của `ComposedChart` để dựng series ⇒ bọc `<Bar>` trong `<>…</>` làm **mất sạch cột**, mà trục vẫn vẽ bình thường nên rất dễ tưởng lỗi dữ liệu. Mỗi series phải là một nhánh điều kiện riêng |
| **Ảnh chụp chart bị rỗng** | Playwright `screenshot({ fullPage: true })` **resize viewport** ⇒ `ResponsiveContainer` vẽ lại, animation chạy lại từ 0 ⇒ ảnh ra chart rỗng dù DOM có cột thật. Chụp riêng element chart (`div[role="img"]`), đừng fullPage |

### E4. Đợt 4 — **XONG 2026-07-26** (BE `a11f44e` + FE `63bed19`)

Đợt duy nhất cần backend. Trước đó chỉ *Tổng đánh giá* và *Điểm trung bình* có so sánh tuần.

1. **BE**: `WeeklyTrendItem` thêm **`answered` VÀ `unanswered`** (không chỉ `answered` như kế
   hoạch ban đầu). Lý do: `status` có **ba** giá trị nên `total - answered` sẽ gộp cả review
   `ignored` thành "chưa trả lời" — để FE tự trừ là để FE nói sai số. `'ignored'` cố tình không
   vào ô nào. **Ý nghĩa**: đếm theo *trạng thái hiện tại* của review có `reviewedAt` trong tuần
   đó, KHÔNG phải "được trả lời trong tuần đó".
2. **BE**: thêm `unansweredBad` vào `DashboardStatsResponse` (`rating <= 2` **và**
   `status=unanswered`, đúng điều kiện của `GET /reviews?badOnly=true&status=unanswered`). FE
   **đã xoá** hook `use-bad-unanswered-count` ⇒ bớt một request mỗi 60s. Đã kiểm trong browser:
   không còn request nào chứa `badOnly` trên trang Tổng quan.
3. `docs/CONTRACT-API.md` §5.1 cập nhật trong cùng thay đổi; chạy trọn quy trình sync
   (BE `openapi:gen` → copy sang FE root → `types:gen`). Typecheck của FE **đã bắt** fixture E2E
   thiếu field mới — đúng tác dụng của types sinh tự động.
4. **FE**: `WeekDelta` thêm prop `higherIsBetter` (mặc định `true`); ô *Chưa trả lời* truyền
   `false` ⇒ mũi tên vẫn chỉ đúng chiều, chỉ **màu** đảo lại (tăng = đỏ). Đã xác nhận bằng
   `getComputedStyle`: tăng → `rgb(225,29,72)` = rose-600. Ô *Chưa trả lời* vẫn giữ câu "đã trả
   lời hết" khi bằng 0 — câu đó giá trị hơn mọi mũi tên.

**Một chỗ lệch mẫu số phải biết**: delta của *Tỉ lệ phản hồi* tính
`answered / (answered + unanswered)` của tuần (loại `ignored`), còn con số lớn do BE tính trên
**tổng review CÓ rating**. Hai mẫu số khác nhau ⇒ dòng delta chỉ để đọc **chiều** của tuần,
đừng đem khớp từng phần trăm với số lớn. (Đã ghi comment tại chỗ trong `dashboard/page.tsx`.)

### Ràng buộc kỹ thuật phải nhớ khi làm tiếp

| | |
|---|---|
| **Tuần đang chạy** | Phần tử **cuối** `weeklyTrend` là tuần chưa đủ 7 ngày. `compareLastCompleteWeek()` (`lib/weekly-trend.ts`) cố tình so `n-2` với `n-3`. Đem tuần cuối đi so là ra "giảm" giả mỗi thứ Ba |
| **Số đếm phải khớp link** | Con số trên ActionBar và bộ filter của CTA phải **cùng một truy vấn**, nếu không user bấm vào sẽ thấy số khác |
| **`badReviews` ≠ việc cần làm** | `DashboardStats.badReviews` đếm cả review xấu đã trả lời/đã bỏ qua. Việc cần làm là **xấu + `status=unanswered`** |
| **i18n song ngữ** | Mọi chuỗi mới phải có ở **cả** `vi.json` và `en.json`; số nhiều theo quy ước `<key>One` / `<key>Other` (tiếng Việt hai key giống nhau) |
| **Query key dùng chung** | `["connections"]` qua `useConnections()`, `["dashboard","stats"]` qua `useDashboardStats()` — thêm chỗ dùng mới thì gọi hook có sẵn để React Query dedupe, đừng `useQuery` thẳng |
| **Thứ tự DOM ở mobile** | Đã cân nhắc và **cố ý không** dùng CSS `order` để đảo Sức khoẻ kênh lên trên danh sách review: thứ tự nhìn thấy khác thứ tự DOM sẽ hỏng điều hướng bàn phím/screen reader. Kênh hỏng đã được ActionBar bắt ở dòng đầu trang |
| **Kiểm trước khi báo xong** | `npm run typecheck` + `npm run lint` + `npm run build` trong `review-radar-frontend/`. Chưa có unit test cho FE (xem B3) |

---

## F. Đợt UX vòng 2 — review UI/UX 9 màn hình

Một bản review UX độc lập (9 màn: Đăng nhập, Tổng quan, Hộp thư, Kết nối, Gói & hạn mức,
Cài đặt, Hướng dẫn, FAQ, Sidebar) chấm theo 4 tiêu chí (tiện lợi · thẩm mỹ · nhất quán ·
thu hút) và xếp P0/P1/P2. Đây là **vòng tiếp sau đợt E** (E chủ yếu sửa Tổng quan; vòng này
soi cả app).

> **2026-08-01:** hai doc nguồn `REVIEW-UI-UX.md` (review 9 màn, 18 mục, lộ trình A–D) và
> `SPEC-review-card.md` (đặc tả component review-card dùng chung) đã **gộp cốt lõi vào**
> [04 §5](04-requirements-and-status.md) rồi **xoá** — phần theo dõi F.1/F.2 dưới đây vẫn giữ
> làm bản ghi việc đã làm. Mockup `mockup-hop-thu.html` / `mockup-dashboard.html` còn giữ.

### F.1. Đối chiếu code 3 lỗi P0 (xác minh 2026-07-31) — **quan trọng: không phải cái nào cũng là bug**

Review dựa trên ảnh chụp nên vài "lỗi" có thể là **dữ liệu seed test**, không phải code. Đã
kiểm nguồn:

| Mục review | Kết luận sau khi soi code | Việc |
|---|---|---|
| **"No rating" trần trụi** (review §2.3, spec §3.2) | ✅ **BUG CODE THẬT.** `components/ui/stars.tsx` render **chuỗi cứng tiếng Anh** `"No rating"` khi `rating == null` (comment Facebook). Vừa xấu UX vừa **vi phạm i18n** (chuỗi cứng, không qua `t()`) | Sửa `Stars`: `rating == null` ⇒ chip **"💬 Bình luận"** qua i18n (thêm key `reviews.commentBadge` cả vi/en), KHÔNG dùng "No rating". Theo spec §3.2 |
| **Tên khách = "ReviewRadar"** (review §2.3 #1) | ⚠️ **KHÔNG phải bug code.** FE **đã có** fallback: `review-list-item.tsx` dùng `authorName ?? t("reviews.anonymous")` = "Khách ẩn danh". Ảnh hiện "ReviewRadar" là **dữ liệu seed test** | Không sửa code. Cần **kiểm dữ liệu thật** (tên tác giả Google/FB) để xác nhận. Nếu prod cũng "ReviewRadar" thì là lỗi tầng sync/seed, không phải render |
| **Hạn mức AI Free 50 vs 30** (review §2.5 #2) | ✅ **BUG CODE THẬT.** BE `PLAN_AI_QUOTA.free = **30**` (`billing.service.ts`) là nguồn chuẩn; nhưng FE i18n `vi.json` ghi **`freeQuota` = "50 lượt AI / tháng"** và `freeFeature4` = "50 gợi ý AI/tháng" (dòng ~542/548). Thẻ tóm tắt lấy `aiQuotaLimit` từ API (=30) ⇒ **mâu thuẫn 30 vs 50 ngay trên cùng trang** | Sửa FE: thẻ tính năng gói Free lấy số từ nguồn động thay vì text cứng, hoặc sửa cả `vi.json` + `en.json` về **30**. Nhớ i18n song ngữ |

### F.2. Ưu tiên & lộ trình (từ review §4–§5)

Các mục P1/P2 còn lại (button trông như disabled, sidebar-vs-topnav ở Hướng dẫn/FAQ, 2 banner
onboarding chiếm nửa màn, nút "Gợi ý bằng AI" chưa nổi, Google Business thiếu logo, field
email khoá trông như placeholder, ý nghĩa dot sidebar…) — bảng 18 mục nằm trong doc
`REVIEW-UI-UX.md` đã xoá (xem git nếu cần). Lộ trình đề xuất (theo review §5):

- **Đợt A — "Sửa niềm tin"** ✅ **XONG 2026-07-31** (FE `4fc2f96`): 2 bug code thật ở F.1
  (Stars "No rating"→chip "Bình luận"; hạn mức Free 50→30). Mục "ReviewRadar" là seed data,
  không sửa code.
- **Đợt B — "Chuẩn hoá hệ thống"** ✅ **XONG 2026-07-31** (FE `471c905`, `ea87be3`,
  `e920192`, `5c62e7f`; đã soi Playwright 1440 & 390 với mock offline):
  - ✅ **ReviewCard dùng chung** (`components/reviews/review-card.tsx`, variant list/dashboard)
    — Hộp thư + Dashboard hết render trùng lệch; giữ master-detail (chủ dự án chốt: không đổi
    Hộp thư sang feed 1 cột). Kèm **nhấn mạnh review xấu** ≤2 sao (sao đỏ, SPEC §3.2).
  - ✅ **Trạng thái nút**: pricing "Nâng cấp" non-Pro `secondary`(xám)→outline viền teal;
    Pro là primary duy nhất. (Nút Lưu ở Settings vốn disabled-until-dirty ĐÚNG, không sửa.)
  - ✅ **Quy ước dot sidebar** (#12): bỏ chấm active thừa (active=nền pill), dot/badge chỉ còn
    nghĩa "việc cần chú ý"; đồng bộ sidebar↔topbar.
  - ✅ **App shell** (#5): Hướng dẫn/FAQ mở **tab mới** từ app (chủ dự án chốt giữ trang công
    khai dùng kép) + icon ↗ + sr-only. Route không đổi.
  - ✅ **Empty state Dashboard** (#3): KPI "Điểm trung bình" khi chưa có sao hiện "—" **kèm dòng
    "Chưa có đánh giá có sao"**; "Phân bố sao" khi toàn 0 hiện **câu giải thích** thay 5 thanh 0.
  - **Đã soi Playwright** (mock offline, 1440 & 390): ReviewCard nhất quán Hộp thư↔Dashboard,
    review xấu ≤2 sao ra **sao đỏ**, comment Facebook ra chip **"Bình luận"**, hai empty state
    hiện đúng, nút pricing đúng cấp, sidebar Trợ giúp có icon ↗. Master-detail Hộp thư giữ nguyên.
- **Đợt C — "Đẩy giá trị & chuyển đổi"** 🟡 **phần chính XONG 2026-08-01** (FE `2522240`; đã
  soi Playwright 1440):
  - ✅ **#8 Nút "Gợi ý bằng AI"** (reply-panel): primary **đổi theo ngữ cảnh** (SPEC §4.1) —
    chưa có nội dung ⇒ AI là primary (đặc teal, ✨); có nội dung ⇒ "Đăng phản hồi" mới primary.
    Luôn đúng 1 nút nổi bật; tính năng AI hết bị chìm.
  - ✅ **#10 Logo Google Business**: thay emoji 🟦 (như placeholder lỗi) bằng **logo Google thật**;
    tách `GoogleIcon` dùng chung (login + register + card kênh), hết lặp SVG inline.
  - ✅ **#11 Field email khoá** (settings): nền muted + **icon khoá 🔒** + chữ đọc rõ (thay
    `opacity-50` làm giá trị mờ như placeholder).
  - **Đã ổn sẵn / hoãn**: **#9** nút đăng nhập đã phân cấp (Google outline vs email primary) —
    không sửa. **#14** toggle tháng-năm review ghi "khi triển khai thật" ⇒ hoãn. **#18** KPI bấm
    được (P2) — mục chính "Chưa trả lời → hộp thư" đã có nút "Xem hộp thư" sẵn; các KPI khác
    không map filter sạch ⇒ hoãn để tránh bấm-được-lệch-lạc.
- **Đợt D — "Chăm sóc & giữ chân"** 🟡 **phần thuần code XONG 2026-08-01** (FE `f3156fd`; đã
  soi qua `export:screens`):
  - ✅ **#17 preview tông giọng**: mỗi card tông giọng có **câu ví dụ tĩnh** (i18n) để "nghe thử"
    trước khi chọn — không gọi AI.
  - ✅ **3.7 a11y**: `--muted-foreground` L 47%→44% (light) cho chữ phụ đạt WCAG AA ≥4.5:1 kể cả
    trên nền tinted.
  - ✅ **#13 (phần code)**: icon 3 lợi ích panel trái login rõ hơn (nền trắng 20% + viền, icon
    trắng full-opacity) thay vì mờ.
  - ✅ **#16**: hướng dẫn lấy Chat id Telegram **đã có sẵn** ở Settings — không sửa.
  - **Còn — cần input của chủ dự án (không bịa)**: **#13** proof số liệu/ảnh mockup panel trái
    (cần số/asset thật); **#15** ảnh minh hoạ trong Hướng dẫn/FAQ (cần screenshot thật); **#17
    nâng cao** preview AI thật (gọi sample) + tông giọng tuỳ chỉnh (cần backend — `Org.tone` chỉ
    `friendly|formal`); **#14** toggle tháng-năm (cần thanh toán thật).

### F.3. Ràng buộc phải giữ khi làm (đừng để review đè lên quyết định đã chốt)

- **Rating `null` = comment Facebook là CỐ Ý** (`comment-as-review`), không phải thiếu dữ
  liệu — spec §3.2 xử lý đúng bằng nhãn "Bình luận". Đừng "sửa" để ép có sao.
- **Review ≤2 sao mới là "xấu"; Facebook `null` KHÔNG tính xấu** (đúng logic F5) — spec §4.2
  giữ đúng điều này.
- **Nhãn trạng thái chỉ có 3 enum** `unanswered/answered/ignored` — spec §3.4 cấm phát minh
  `pending/replied`. Reply chỉ có `draft/posted/failed/copied`.
- **i18n song ngữ**: mọi chuỗi mới (kể cả "Bình luận") phải có ở **cả** `vi.json` + `en.json`
  (xem ràng buộc ở [mục E](#ràng-buộc-kỹ-thuật-phải-nhớ-khi-làm-tiếp)).
- **Không lặp thông tin** (nguyên tắc kim tự tháp của đợt E): card ở Dashboard là bản **gọn**
  (`variant='dashboard'`, clamp 2 dòng), không lặp y nguyên Hộp thư.
