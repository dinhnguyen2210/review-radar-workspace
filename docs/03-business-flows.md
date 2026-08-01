# 03 — Luồng nghiệp vụ

Mọi route backend đều có prefix `/api`. Mọi endpoint nghiệp vụ đều lấy `orgId` **từ JWT** —
`orgId` do client gửi lên **không bao giờ được tin**.

## 1. Đăng ký / đăng nhập / giữ phiên

```mermaid
sequenceDiagram
    participant FE
    participant API
    participant DB

    FE->>API: POST /auth/login {email, password}
    API->>DB: kiểm passwordHash
    API-->>FE: accessToken (JWT 15 phút) + refreshToken (chuỗi ngẫu nhiên)
    Note over FE: lưu ở localStorage

    FE->>API: mọi request kèm Authorization: Bearer <accessToken>

    Note over FE,API: access token hết hạn
    FE->>API: POST /auth/refresh {refreshToken}
    API->>DB: tra SHA-256(token), kiểm expiresAt + revokedAt
    API->>DB: revoke token cũ, cấp token mới (XOAY VÒNG)
    API-->>FE: cặp token mới
```

Endpoint: `POST /auth/register`, `POST /auth/login`, `POST /auth/refresh`,
`POST /auth/logout`, `GET /auth/me`, `PATCH /auth/me`, `GET /auth/google`,
`GET /auth/google/callback`.

**Google SSO:** backend kiểm `email_verified` trước khi chấp nhận. Token trả về frontend
qua **URL fragment** `#token=` (không phải query `?token=`) để không lọt vào server log /
Referer; frontend đọc từ `window.location.hash` rồi `history.replaceState` dọn sạch.

**Quyết định kiến trúc auth (chốt 2026-07-09):** giữ **Bearer + localStorage**, *không*
chuyển sang cookie httpOnly. Lý do: FE (Vercel) và BE (Railway) khác registrable domain ⇒
cookie sẽ là cross-site, buộc `SameSite=None; Secure`, mở lại CSRF và bị trình duyệt chặn
dần third-party cookie. Biện pháp giảm rủi ro XSS đúng ở đây là **CSP khoá `connect-src`**
(đã có trong `next.config.mjs`), không phải cookie. Chỉ xét lại nếu sau này FE+BE về cùng
một domain cha.

Rate limit: global 100 req/phút; `/auth/login` và `/auth/register` **5 req/phút**.

## 2. Kết nối kênh (F1)

### 2.1 Facebook — "Đăng nhập với Facebook"

```mermaid
sequenceDiagram
    participant FE
    participant API
    participant FB as Facebook Graph
    participant DB

    FE->>API: POST /connections/facebook/oauth/url
    API-->>FE: URL uỷ quyền
    FE->>FB: chủ quán đăng nhập + cấp quyền
    FB->>API: GET /connections/facebook/oauth/callback?code=...
    API->>FB: đổi code → short-lived token → LONG-LIVED user token
    API->>DB: lưu FacebookAuthSession (mã hoá, hạn 30 phút)

    FE->>API: GET /connections/facebook/pages
    API-->>FE: danh sách Page
    FE->>API: GET /connections/facebook/pages/:pageId/posts
    API-->>FE: bài viết gần đây (id, nội dung rút gọn, thời gian đăng, permalink)
    FE->>API: POST /connections/facebook/connect {pageId, postId}
    API->>FB: lấy page token + thông tin bài viết (best-effort)
    API->>DB: upsert Connection (token mã hoá) + postMessage/postCreatedAt/postPermalink
    API->>API: enqueue job sync riêng cho kết nối này
```

Điểm cần nhớ:

- **Bắt buộc đổi sang long-lived user token** ở callback (`fb_exchange_token`). Page token
  thừa hưởng vòng đời user token; dùng short-lived thì kết nối chết sau ~1 giờ.
- **Phiên OAuth cố ý không bị xoá sau mỗi lần connect** — chủ quán thường theo dõi nhiều
  bài; giữ phiên cho phép thêm bài liên tiếp trong cửa sổ 30 phút.
- Kể cả khi phiên **đã hết hạn**, vẫn thêm được bài mới của Page đã kết nối: hệ thống lùi
  về **page token đã lưu** (`resolvePageToken`), không bắt đăng nhập lại.
- Bước chọn bài viết **xoá hẳn** nỗi đau dán URL bài viết và cái bẫy link `pfbid...`.

### 2.2 Google Business Profile

Cùng khung: `POST /connections/google/oauth/url` → callback → `GET /connections/google/accounts`
→ `GET /connections/google/accounts/:accountId/locations` → `POST /connections/google/connect`.

Khác Facebook một điểm: Google **bắt buộc lưu refresh token** (không có page token thừa
hưởng vòng đời) để `GoogleProvider.refreshAccessToken()` tự làm mới access token mỗi vòng sync.

⚠️ `GOOGLE_BUSINESS_REDIRECT_URI` (kết nối kênh) **phải khác** `GOOGLE_REDIRECT_URI`
(đăng nhập SSO) — Google khớp redirect URI chính xác theo từng giá trị đã đăng ký.

### 2.3 Đường dán tay (`POST /connections`)

Vẫn còn cho trường hợp không qua OAuth. Facebook nhận **URL bài viết**, được parse ra post
id. **Link `pfbid...` không parse được** (share token, không chứa id số) — đây là giới hạn
của Graph API, **đừng "sửa" bằng cách chấp nhận pfbid**. Hướng dẫn người dùng bấm vào
*thời gian đăng* của bài viết để lấy permalink có id số.

### 2.4 Ngắt / tạm dừng kết nối

| Thao tác | Endpoint | Hiệu ứng |
|---|---|---|
| Tạm dừng / bật lại | `PATCH /connections/:id/toggle` | `active ⇄ paused`. **Không đụng token.** Bật lại không cần đăng nhập lại |
| Ngắt hẳn | `DELETE /connections/:id` | Thu hồi token phía nền tảng (best-effort) → **xoá token khỏi DB** → `status='revoked'`. **Row vẫn giữ** để không mồ côi review |

`paused` và `revoked` đều bị loại khỏi sync và bị chặn đăng trả lời. Gọi toggle khi đang
`error`/`revoked` sẽ trả 400 — phải kết nối lại trước.

## 3. Đồng bộ (sync)

### 3.1 Ba nguồn kích hoạt

| Nguồn | Job | Khi nào |
|---|---|---|
| Cron producer | `sync-all` | Mỗi `SYNC_CRON` (mặc định `*/15 * * * *`) |
| Kết nối mới | `sync-connection` | Ngay sau khi tạo/kết nối lại một kênh |
| Nút "Đồng bộ lại" | `sync-connection` | Chủ quán bấm refresh trên giao diện |

Job dùng `attempts: 3` + exponential backoff. `jobId` theo connection ⇒ bấm hai lần liên
tiếp không tạo job trùng.

**Không có `@nestjs/bullmq`** — queue/worker được tạo tay trong `onModuleInit` và đóng
trong `onModuleDestroy`. Queue mới phải theo đúng khuôn đó. Kết nối Redis parse từ một
biến `REDIS_URL` (`rediss://` tự bật TLS) qua `redisConnection()`; `maxRetriesPerRequest: null`
là **bắt buộc** với BullMQ.

### 3.2 Một vòng sync của một kết nối

```mermaid
flowchart TD
    A[Lấy connection status=active và có token] --> B[Giải mã token]
    B --> C{Token sắp/đã hết hạn?}
    C -->|có| D[provider.refreshAccessToken]
    C -->|không| E[fetchRecentReviews]
    D --> E
    E --> F[Upsert Review theo orgId+channel+externalId]
    F --> G[lastSyncAt = now, syncFailCount = 0, lastErrorMsg = null]
    G --> H{Review MỚI có rating <= 2?}
    H -->|có| I[enqueue bad-review lên queue notifications]
    H -->|không| J[Xong]
    I --> J
    G --> K[Facebook: backfill thông tin bài viết - best effort]
```

Sync dùng `prisma.forSystem()` (bỏ qua RLS) vì worker không chạy trong ngữ cảnh org.

### 3.3 Xử lý lỗi — hai loại, hai cách

| Loại lỗi | Ví dụ | Hành vi |
|---|---|---|
| **Tạm thời** | mạng, timeout, 5xx | `syncFailCount++`. Chỉ khi đạt **5 lần liên tiếp** (`MAX_CONSECUTIVE_SYNC_FAILS`) mới chuyển `status='error'` + gửi cảnh báo |
| **Quyền/token** (`ProviderAuthError`) | token bị thu hồi, mất quyền, Page bị xoá | Chuyển `status='error'` **ngay**, không qua đếm |

`lastErrorMsg` chứa **câu tiếng Việt đã làm sạch** do SyncService tự dựng theo loại lỗi —
**không bao giờ** ghi raw error của nền tảng (có thể kèm token/URL/trace id).

### 3.4 Hình dạng lỗi HTTP + mã lỗi (i18n)

Mọi lỗi thoát khỏi controller đều đi qua `AllExceptionsFilter`
(`backend/src/common/http-exception.filter.ts`) và trả về **cùng một shape**
(CONTRACT-API §0.2):

```
{ statusCode, message, error, timestamp, path, code?, params?, fields? }
```

- **`code`** (2026-07-25, *optional*) — **mã lỗi máy-đọc, tiếng Anh** dạng `DOMAIN_REASON`
  (vd `AUTH_INVALID_CREDENTIALS`, `FACEBOOK_SESSION_EXPIRED`; lỗi validate = `VALIDATION_FAILED`).
  Nguồn sự thật: enum `backend/src/common/error-codes.ts`; bảng đầy đủ ở **CONTRACT-API §0.2.1**.
  Lỗi nghiệp vụ (`throw new XxxException({ code, message })`) đều mang code.
- **`params?`** (*optional*) — giá trị nội suy cho lỗi động, vd `BILLING_AI_QUOTA_EXCEEDED` →
  `{ limit, plan }`, các `REPLY_*` → `{ channel }`. FE nội suy `{param}` vào bản dịch để giữ
  số/tên cụ thể. Lỗi passthrough của provider (Graph/Google API) KHÔNG có params (text thượng nguồn).
- **`fields?`** (*optional*, **Phase 2 — xong 2026-07-25**) — CHỈ với lỗi validate: mảng
  `{ field, code, message }`, mỗi phần tử = một ràng buộc fail. `code` = `VALIDATION_<...>`
  (bảng ở **CONTRACT-API §0.2.2**); `message` = câu gốc class-validator (fallback). FE map
  `field → validation.<code>`, thiếu bản dịch thì hiện `message`.
- **`message`** — vẫn là **câu tiếng Việt/EN gốc** (validate: **mảng**), đóng vai trò **fallback**.

**Vì sao có `code`/`params`/`fields`:** để **frontend dịch lỗi theo ngôn ngữ** (i18n) mà không
đoán chuỗi. FE: nghiệp vụ → `errors.<CODE>` (+ `params`); validate → `validation.<CODE>` theo
`fields[]`; helper `lib/api/error-message.ts` (`translateApiError`, `translateValidationField`).
**Không có code / chưa có bản dịch ⇒ hiện `message` server.** Regex khớp text VN cũ chỉ còn là
fallback cho server không trả `fields[]`.

Tất cả `code`/`params`/`fields` là field **thêm, optional** ⇒ client cũ không vỡ. Đổi/thêm mã phải
cập nhật `error-codes.ts`/`validation-error-codes.ts` **và** CONTRACT-API + regen `openapi.json`
(đồng bộ sang FE theo [§8 doc 01](01-architecture-overview.md)).

**Lỗi sync đã lưu (Phase 3 — xong 2026-07-25):** `Connection.lastErrorMsg` (câu VN, xem §3.3)
là dữ liệu lưu DB, KHÔNG trả ra API. Song song có cột **`lastErrorCode`** (`SYNC_ERROR_AUTH` |
`SYNC_ERROR_TEMPORARY` | null) — mã máy-đọc DUY NHẤT được expose trong `ConnectionResponse`.
FE dịch `syncError.<code>` (nội suy tên kênh từ `connection.channel`) và hiện lý do dưới badge
lỗi ở trang Kết nối. `lastErrorMsg` giữ nội bộ cho cảnh báo Telegram/email (người nhận VN).
Bảng mã sync ở **CONTRACT-API §0.2.3**.

## 4. Hộp thư đánh giá (F2)

`GET /reviews` — lọc + sắp xếp + phân trang, tất cả làm **phía server**:

| Query param | Giá trị |
|---|---|
| `channel` | `google` \| `facebook` |
| `status` | `unanswered` \| `answered` \| `ignored` |
| `rating` | 1–5 |
| `badOnly` | `'true'` ⇒ chỉ review ≤ 2 sao |
| `connectionId` | Lọc theo **một bài viết** Facebook (mỗi bài = một Connection) |
| `sortBy` | `reviewedAt` \| `rating` \| `authorName` |
| `sortOrder` | `asc` \| `desc` (mặc định `desc`) |
| `page`, `pageSize` | Mặc định 1 / 20, tối đa 100 |

Quy tắc sắp xếp:

- **Không truyền `sortBy`** ⇒ giữ thứ tự mặc định: `status asc → rating asc → reviewedAt desc`
  (việc cần xử lý nổi lên trước).
- `rating`/`authorName` là null ⇒ **luôn xuống cuối** ở cả `asc` lẫn `desc`. Nếu không,
  toàn bộ bình luận Facebook (rating null) sẽ chiếm hết đầu bảng.
- Mọi thứ tự đều có tie-breaker `id asc` ⇒ phân trang không nhảy bản ghi.
- `connectionId` không thuộc org ⇒ trả **danh sách rỗng**, không phải 403/404 (không lộ
  sự tồn tại của dữ liệu org khác).

Khác: `GET /reviews/:id`, `PATCH /reviews/:id/ignore`.

## 5. Trả lời bằng AI (F3 → F4)

```mermaid
sequenceDiagram
    participant FE
    participant API
    participant Billing
    participant AI as Claude
    participant P as Provider
    participant DB

    FE->>API: POST /reviews/:reviewId/draft
    API->>Billing: còn hạn mức AI tháng này?
    Billing-->>API: có / hết
    Note over API: HẾT ⇒ 403, KHÔNG gọi LLM
    API->>AI: prompt từ src/ai/prompts + tông giọng của org
    AI-->>API: bản nháp tiếng Việt
    API->>DB: lưu Reply (source=ai, status=draft) + ghi AiUsage
    API-->>FE: bản nháp

    FE->>API: PUT /reviews/:reviewId/draft (chủ quán sửa)
    FE->>API: POST /reviews/:reviewId/reply
    API->>P: postReply(...)
    alt đăng được
        P-->>API: mode = posted
        API->>DB: Reply.status=posted, Review.status=answered
    else comment đã bị xóa trên FB (Graph subcode 33)
        P-->>API: ok=false + REPLY_TARGET_DELETED
        API->>DB: Reply.status=failed + errorMsg
        API-->>FE: 502 code=REPLY_TARGET_DELETED (FE hiện "đã bị xóa")
    else không đăng được (thiếu quyền…)
        P-->>API: mode = copy_fallback + lý do
        API->>DB: Reply.status=copied
        API-->>FE: trả text để chủ quán tự dán
    end
```

> **Comment đã bị xóa (2026-08-01):** trả lời một comment đã bị xóa trên Facebook nay
> cho `Reply.status=failed` với lý do rõ (`REPLY_TARGET_DELETED`), thay vì gộp vào
> `copy_fallback` như trước (chẳng còn comment để dán tay). Nhận diện qua Graph
> `error_subcode 33`; các lỗi đăng khác (thiếu quyền…) vẫn là `copy_fallback`. Không
> dùng đối soát định kỳ để phát hiện comment xóa (sync incremental không biết cái nào
> biến mất; đối soát đầy đủ tốn Graph API) — bắt lỗi ngay lúc trả lời rẻ hơn.

**Kiểm soát chi phí AI:** kiểm hạn mức **trước** khi gọi LLM, dùng model rẻ (`AI_MODEL`,
mặc định Claude Haiku), giới hạn `max_tokens`, và **ghi lại mọi lần gọi** vào `AiUsage`.
Prompt nằm trong `src/ai/prompts/` — **không hardcode prompt inline**. Prompt có lớp chống
prompt-injection (nội dung review là dữ liệu không tin cậy).

Hạn mức theo gói (`PLAN_AI_QUOTA`, số lượt sinh nháp mỗi tháng):

| `free` | `basic` | `pro` | `business` |
|---|---|---|---|
| 30 | 300 | 1 500 | 5 000 |

Reset đầu tháng theo **giờ VN**, bằng cron `0 0 1 * *` **cộng lazy reset**: bất kỳ request
nào chạm quota mà thấy org chưa reset trong tháng hiện tại thì reset ngay tại chỗ. Lớp lazy
chống trường hợp cron 00:00 ngày 1 bị miss vì deploy/restart. Chống race bằng `updateMany`
có điều kiện ⇒ chỉ request đầu tiên ghi thắng, không double-reset.

⚠️ `ok = true` của `postReply` nghĩa là **"luồng đã hoàn tất"**, KHÔNG đồng nghĩa "đã đăng
lên nền tảng". Muốn biết đăng thật hay chưa phải kiểm `mode === 'posted'`.

## 6. Cảnh báo đánh giá xấu (F5)

Sync **không bao giờ** gửi cảnh báo trực tiếp. Review mới có `rating != null && rating <= 2`
được đẩy thành job `bad-review` (`jobId: bad-review-<reviewId>`) lên queue `notifications`;
`AlertsWorker` mới gửi.

- Gửi **Telegram + Email**. Chỉ set `Review.alertSent = true` khi **ít nhất một kênh thành
  công**; tất cả cùng fail thì ném lỗi để BullMQ retry.
- Người nhận **theo từng org**: `Org.alertEmail` (null ⇒ fallback email của owner) và
  `Org.telegramChatId`. Bot Telegram thì dùng chung toàn hệ thống.
- **Đánh giá Facebook không bao giờ được cảnh báo** — `rating` luôn null (comment-as-review).
  Đây là hành vi cố ý, không phải bug.
- Kết nối chuyển `status='error'` cũng gửi cảnh báo riêng (`sendConnectionErrorAlert`), nội
  dung lấy từ `lastErrorMsg`.

## 7. Dashboard (F6) và cấu hình quán

- `GET /dashboard/stats` — số liệu tổng quan + 10 review mới nhất.
- `GET/PATCH /org/settings` — tên quán, tông giọng AI, email/Telegram nhận cảnh báo.
- `POST /org/settings/test-alert` — bắn thử một cảnh báo để chủ quán kiểm cấu hình.
- `GET /billing/usage`, `POST /billing/plan` — hạn mức và gói. Tự nâng gói bị **chặn mặc
  định**, chỉ mở khi đặt `ALLOW_SELF_UPGRADE=true`.
- `GET/POST /channel-interest` — vote kênh sắp ra mắt (Shopee/Zalo/TikTok).
- `GET /health`, `GET /health/ready` — health check cho hạ tầng.
