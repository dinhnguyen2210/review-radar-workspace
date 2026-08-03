# 02 — Đặc tả cơ sở dữ liệu

Nguồn sự thật: `review-radar-backend/prisma/schema.prisma`. Tài liệu này giải thích **vì
sao** schema như vậy — phần code không nói hết được.

PostgreSQL (Neon). Prisma dùng hai chuỗi kết nối:

- `DATABASE_URL` — **runtime**, qua Neon pooler, đăng nhập bằng role `app_user`
  (**NOBYPASSRLS** — bắt buộc, xem §5).
- `DIRECT_URL` — **migration**, kết nối trực tiếp bằng role owner.

> ⚠️ **`.env` trên máy dev chỉ được trỏ local/staging** (luật 2026-07-26). Chuỗi production
> chỉ sống ở env của Railway và **truyền inline** cho đúng lệnh `npm run prisma:deploy`. Lý do:
> `npm run prisma:migrate` là `prisma migrate dev` (đề nghị **RESET** DB khi có drift) và
> `npm run verify:rls` (**ghi rồi xoá** dữ liệu seed) đều đọc `.env`. Chi tiết + lệnh mẫu:
> `review-radar-backend/DEPLOY.md` mục "Chuỗi kết nối".

## 1. Sơ đồ quan hệ

```mermaid
erDiagram
    User ||--o{ OrgMember : "thành viên"
    User ||--o{ RefreshToken : "phiên dài hạn"
    Org  ||--o{ OrgMember : ""
    Org  ||--o{ Connection : "kênh đã kết nối"
    Org  ||--o{ Review : ""
    Org  ||--o| FacebookAuthSession : "phiên OAuth tạm"
    Org  ||--o| GoogleAuthSession : "phiên OAuth tạm"
    Org  ||--o{ ChannelInterest : "vote kênh sắp ra mắt"
    Connection ||--o{ Review : "nguồn"
    Review ||--o| Reply : "trả lời"
```

`AiUsage` đứng riêng (chỉ mang `orgId` dạng cột thường, không có quan hệ) — nó là bảng ghi
chi phí, cố ý không ràng buộc để không cản việc xoá.

## 2. Từng bảng

### `User` — tài khoản đăng nhập
`email` unique. `passwordHash` **nullable**: null nghĩa là tài khoản chỉ đăng nhập bằng
Google SSO, không phải "chưa đặt mật khẩu". `tokenVersion Int @default(0)` — cơ chế **thu
hồi access token** (JWT stateless, hết hạn 15′): mỗi token nhúng claim `tv` = giá trị lúc ký;
`JwtStrategy` so `tv` với DB, lệch ⇒ từ chối ngay. Tăng cột này ở sự kiện "giết mọi phiên"
(phát hiện tái dùng refresh token; sau này đổi mật khẩu / đăng xuất mọi thiết bị).

### `RefreshToken` — phiên đăng nhập dài hạn
Access token sống ngắn (15 phút), refresh token sống dài (mặc định 30 ngày).

- `tokenHash` là **SHA-256 của token thô**, unique. DB lộ cũng không dùng lại được.
- Token thô là **chuỗi ngẫu nhiên, không phải JWT** → không thể dùng thay access token
  (JwtStrategy verify không nổi) và ngược lại.
- **Xoay vòng:** mỗi lần refresh, token cũ bị `revokedAt`, cấp token mới.
- `@@index([userId])` để thu hồi hàng loạt (logout mọi thiết bị, phát hiện tái sử dụng
  token đã revoke).

### `Org` — một quán (aggregate root của mọi dữ liệu nghiệp vụ)
| Cột | Ý nghĩa cần nhớ |
|---|---|
| `tone` | Tông giọng AI: `friendly` \| `formal`, mặc định `friendly` |
| `toneConfiguredAt` | Mốc chủ quán **chủ động bấm lưu**. Không suy "đã cấu hình" từ `tone` — mọi org đều có tone mặc định, suy vậy thì bước onboarding luôn hiện DONE sai |
| `plan` | Chuỗi gói. Về **kiểu** là `OrgPlan` (`free`\|`basic`\|`pro`) nhưng ở tầng lưu trữ giữ **hợp** của cả hai enum: đổi gói qua billing ghi thẳng `BillingPlan` (`free`\|`pro`\|`business`) vào đây. Xem bảng ánh xạ ngay dưới |
| `aiQuotaUsed` | Số câu AI đã dùng trong tháng |
| `aiQuotaResetAt` | Mốc reset gần nhất. Có **lazy reset**: đọc quota mà mốc cũ hơn 00:00 ngày 1 (giờ VN) thì reset trước — chống việc cron 00:00 bị miss vì deploy/restart khiến org bị giữ quota cũ nguyên tháng |
| `alertEmail` | null ⇒ fallback về email owner |
| `telegramChatId` | Chat id **theo org** (bot thì dùng chung toàn hệ thống) |

#### Gói & hạn mức — ánh xạ `OrgPlan` ⇄ `BillingPlan` (P2-2)

Hai enum `plan` **cố ý khác nhau** và **cùng tên** ⇒ bẫy trộn lẫn. `Org.plan` giữ hợp của
cả hai tập tên; nguồn DUY NHẤT của thứ bậc + hạn mức là `src/billing/plans.ts` (`PLANS`).
Đổi ở đây phải đồng bộ file đó (và ngược lại):

| `Org.plan` (key) | Thuộc enum | Rank | Hạn mức AI/tháng |
|---|---|---|---|
| `free` | OrgPlan **và** BillingPlan | 0 | 30 |
| `basic` | chỉ OrgPlan | 1 | 300 |
| `pro` | OrgPlan **và** BillingPlan (trùng tên) | 2 | 1500 |
| `business` | chỉ BillingPlan | 3 | 5000 |

- `ChangePlanDto` chỉ nhận `BillingPlan` (`free`\|`pro`\|`business`); `basic` là gói cũ/seed
  của OrgPlan, không bán qua billing.
- Gói lạ trong `Org.plan` (dữ liệu cũ/sai) ⇒ `aiQuotaFor`/`planRank` **fail-closed về `free`**
  (không cho quota cao bất ngờ).
- Mọi so sánh gói phải qua `plans.ts` (`aiQuotaFor` / `planRank` / `isKnownPlan`) — **đừng**
  rải chuỗi `plan === 'pro'` khắp code.

### `OrgMember` — quan hệ người ↔ quán
`role`: `owner` \| `manager`. Unique `[userId, orgId]`.

### `Connection` — kênh đã kết nối (F1)
Unique `[orgId, channel, externalId]`.

| Cột | Ghi chú |
|---|---|
| `channel` | `google` \| `facebook` |
| `externalId` | Google: resource name `accounts/{id}/locations/{id}`. Facebook: **post id** `{pageId}_{postId}` |
| `accessToken`, `refreshToken` | **Mã hoá AES-256-GCM** trước khi ghi (`common/crypto.util`). **Nullable có chủ đích**: ngắt kết nối thì token bị **xoá hẳn** (set null), không giữ lại |
| `status` | `active` \| `paused` \| `error` \| `revoked` |
| `syncFailCount` | Đếm lỗi **tạm thời liên tiếp** (mạng/timeout/5xx). Sync thành công ⇒ reset 0. Vượt ngưỡng mới chuyển `error`. Lỗi token/quyền chuyển `error` **ngay**, không qua đếm. **Không** trả ra API |
| `lastErrorMsg` | Câu tiếng Việt **đã làm sạch** cho người dùng cuối. ⚠️ Tuyệt đối không ghi raw error của Graph/Google vào đây (có thể chứa token/URL/trace id). Hiện **không** trả ra API |
| `postMessage`, `postCreatedAt`, `postPermalink` | Thông tin **bài viết Facebook** đang theo dõi. Best-effort: null = chưa lấy được, **không phải lỗi**. Vòng sync sau tự thử lại nên kết nối cũ tự có dữ liệu, không cần kết nối lại. Kênh google luôn null |

**Vì sao không xoá cứng row khi ngắt kết nối:** `Review.connectionId` là quan hệ bắt buộc
với `onDelete: Restrict`. Xoá Connection sẽ làm mồ côi/vỡ toàn bộ review đã đồng bộ. Nên
row ở lại với `status='revoked'`, phần nhạy cảm (token) bị xoá sạch — đúng kỳ vọng của
chủ quán khi bấm "Ngắt kết nối", mà lịch sử vẫn còn.

### `FacebookAuthSession` / `GoogleAuthSession` — phiên OAuth **tạm**
Mỗi org giữ **một** phiên (`orgId @unique` ⇒ upsert ghi đè). `expiresAt` là hạn của
**phiên** (30 phút), không phải hạn token của nền tảng.

- Facebook lưu **long-lived user token** (đã mã hoá). Bắt buộc long-lived: page token lấy
  từ `/me/accounts` thừa hưởng vòng đời user token — đổi bằng short-lived thì page token
  chết sau ~1 giờ, trong khi cron chạy mỗi 15 phút ⇒ kết nối hỏng ngay trong ngày.
- Google lưu **cả access lẫn refresh token** (đã mã hoá) vì Google không có khái niệm page
  token; `GoogleProvider.refreshAccessToken()` cần refresh token mỗi vòng sync.
- Phiên **không** bị xoá sau mỗi lần connect: quán thường theo dõi nhiều bài (khai trương,
  món mới, khuyến mãi); xoá ngay thì mỗi bài phải OAuth lại một vòng. Phiên tự hết hạn và
  bị dọn lazy khi truy cập.

### `Review` — đánh giá đã đồng bộ (F2)
| Cột | Ghi chú |
|---|---|
| `rating` | 1–5, **nullable** — bình luận Facebook luôn null |
| `status` | `unanswered` \| `answered` \| `ignored` (**không** phải pending/replied) |
| `alertSent` | true khi cảnh báo đã gửi được ít nhất một kênh |

**Khoá chống trùng `@@unique([orgId, channel, externalId])`** — `orgId` ở đầu khoá là bắt
buộc. Bản cũ dùng `[channel, externalId]` unique toàn hệ thống: hai org cùng theo dõi một
bài viết Facebook thì upsert của org thứ hai khớp trúng row org thứ nhất và rơi vào
`update: {}` ⇒ sync báo "thành công" nhưng hộp thư trống **vĩnh viễn**, không lỗi nào bật
ra. Hỏng thầm lặng đúng nghĩa.

**Ba index, mỗi cái phục vụ một truy vấn thật:**

| Index | Phục vụ |
|---|---|
| `[orgId, status, rating, reviewedAt DESC]` | Hộp thư mặc định (lọc status/rating + sắp xếp) |
| `[orgId, reviewedAt DESC]` | Dashboard (10 review mới nhất) — index trên không dùng được vì thiếu status/rating ở đầu khoá |
| `[orgId, connectionId, reviewedAt DESC]` | Lọc hộp thư **theo bài viết** Facebook |

`reviewedAt` để `DESC` trong index là có chủ đích: btree chỉ khớp `ORDER BY` khi thứ tự
cột trùng index hoặc ngược hoàn toàn.

### `Reply` — trả lời (F3/F4)
`reviewId @unique` (một review một reply). `source`: `ai` \| `manual`. `status`: `draft` \|
`posted` \| `failed` \| `copied`. `copied` = không đăng được lên nền tảng, đã trả text cho
chủ quán tự dán.

### `ChannelInterest` — vote kênh sắp ra mắt
Unique `[orgId, channel]` ⇒ bấm "Quan tâm" nhiều lần không tạo phiếu trùng.

### `AiUsage` — theo dõi chi phí AI
`costUsd Decimal(10,6)`. Index `[orgId, createdAt]`.

## 3. Quy tắc thiết kế phải giữ

**Dùng `String`, không dùng Postgres enum** cho `channel` / `status` / `plan` / `role` /
`source`. Cố ý: thêm giá trị mới không cần migration. **Đừng "chuẩn hoá" thành enum.**

**Hành vi xoá (`onDelete`) đã khai báo tường minh** ở migration `20260718120000_explicit_ondelete`:
Cascade từ `Org` xuống mọi bảng con; `Review → Connection` là **Restrict** (không cho xoá
kết nối khi còn review).

## 4. Migration

15 migration tính đến 2026-07-24, thư mục `review-radar-backend/prisma/migrations/`.

Các mốc đáng nhớ:

| Migration | Nội dung |
|---|---|
| `20260706185055_init` | Khởi tạo |
| `20260709120000_enable_rls` | Bật Row Level Security |
| `20260712093000_refresh_token_and_review_indexes` | Refresh token + index hộp thư |
| `20260713150000_connection_token_nullable` | Token nullable (ngắt kết nối xoá hẳn token) |
| `20260723120000_review_unique_per_org_and_updated_at` | **Đưa `orgId` vào khoá unique của Review** (vá lỗi hỏng thầm lặng) |
| `20260724090000_add_facebook_post_meta` | 3 cột thông tin bài viết Facebook |
| `20260724093000_add_review_connection_index` | Index lọc hộp thư theo bài viết |

### ⚠️ Luật đổi schema trên production (quan trọng nhất tài liệu này)

`prisma migrate deploy` **chạy thủ công từ máy dev/CI TRƯỚC khi deploy code**, dùng
`DIRECT_URL`. Không nhét vào start command của Railway — đã kiểm chứng là **treo**.

Hệ quả: **luôn tồn tại một khoảng thời gian schema-mới chạy cùng code-cũ.** Vì vậy mọi
migration bắt buộc backward-compatible theo mô hình **expand/contract**:

```
thêm cột nullable  →  backfill dữ liệu  →  deploy code mới  →  (lần deploy sau) mới siết/xoá
```

Các thao tác **bắt buộc tách hai lần deploy**: đổi tên cột, thêm `NOT NULL`, thêm unique
lên bảng đã có dữ liệu.

> Code rollback được một click (Vercel/Railway). **Migration DB thì không.** Cân nhắc theo
> mức đó.

## 5. Row Level Security (RLS)

Bật **RLS + FORCE** trên 6 bảng nhạy cảm: `Connection`, `Review`, `AiUsage`,
`FacebookAuthSession`, `GoogleAuthSession`, `ChannelInterest` (bảng cuối bật từ
2026-07-31, migration `enable_rls_channel_interest` — finding P1-2, đưa về đúng chuẩn
"có `orgId` ⇒ có RLS").

Cố ý **không** bật (mỗi ngoại lệ có lý do, và được `verify:rls` canh bằng bất biến bên dưới):

- `Reply` — không có `orgId`; mọi truy cập đã đi qua `review` vốn đã scope theo org.
- `User` / `Org` — luồng login/register phải đọc ghi khi **chưa có** ngữ cảnh org.
- `OrgMember` — **bảng bootstrap ngữ cảnh tenant**: `auth.service` đọc nó bằng client
  KHÔNG ngữ cảnh lúc login (`orgMember.findFirst({ where: { userId } })`) để xác định user
  thuộc org nào — TRƯỚC khi có `app.current_org_id`. Bật RLS theo `current_org_id` ở đây sẽ
  fail-closed ⇒ không đọc được membership ⇒ **gãy login** (chicken-and-egg). Đây là ngoại lệ
  duy nhất trong allowlist của bất biến RLS (`scripts/verify-rls.ts`).

Cách dùng trong code (`PrismaService`):

| Helper | Dùng ở đâu |
|---|---|
| `forOrg(orgId)` | Mọi service scope theo org — set GUC `app.current_org_id` |
| `txForOrg(orgId, fn)` | Như trên nhưng trong transaction |
| `forSystem()` | **Chỉ** sync worker — cờ `app.bypass_rls='on'` |

**Fail-closed:** quên set ngữ cảnh ⇒ RLS chặn (đọc ra rỗng), không rò rỉ dữ liệu org khác.

### ⚠️ Mấu chốt vận hành: role phải NOBYPASSRLS

RLS **chỉ có tác dụng khi app runtime kết nối bằng role NOBYPASSRLS**. Role owner mặc định
của Neon (`neondb_owner`) có **BYPASSRLS** ⇒ nối bằng nó là RLS coi như không tồn tại.

- Role runtime `app_user` tạo bằng `scripts/create-app-role.sql` (LOGIN, NOBYPASSRLS,
  grant DML + default privileges).
- Cấu hình: `DATABASE_URL` = `app_user`, `DIRECT_URL` = owner (cho migration).
- Kiểm chứng: `npm run verify:rls` — **PASS 6/6 trên staging, lần gần nhất 2026-07-31**
  (hạ tầng RLS đã áp cho production ngày 2026-07-09). Ngoài 5 phép kiểm cô lập theo dữ liệu,
  script còn một **phép kiểm bất biến** đọc `pg_catalog`: *mọi bảng có cột `orgId` (trừ
  allowlist `OrgMember`) đều phải `relrowsecurity` VÀ `relforcerowsecurity`* — tự động bắt
  mọi bảng `orgId` tương lai bị quên bật RLS (finding P1-5). Script tự dọn dữ liệu test và
  **từ chối chạy** nếu thiếu cờ `RLS_TARGET_IS_THROWAWAY=1`.
- Sau khi FORCE RLS, mở Prisma Studio/psql bằng role app sẽ **không thấy row nào** nếu
  chưa set `app.bypass_rls='on'` — đây là đúng, không phải mất dữ liệu.

## 6. Những gì cố ý CHƯA có (đừng tưởng là quên)

- **Không có bảng subscription/payment.** `Org.plan` chỉ là chuỗi, không `planExpiresAt`,
  không lịch sử thanh toán. Hoãn tới khi chốt mô hình giá — thiết kế sớm dễ sai.
- ~~**Không có audit log**~~ **ĐÃ CÓ (P0-4, 2026-08-03)**: bảng `AuditLog` ghi hành động nhạy
  cảm (connect/disconnect kênh, đăng trả lời, đổi settings) — best-effort, RLS+FORCE, metadata
  không nhạy cảm. Chưa có endpoint đọc log (để làm khi cần màn "Nhật ký hoạt động").
- ~~Jest chưa phủ RLS~~ **ĐÃ vào CI (B2, 2026-08-03)**: job `rls` chạy `verify:rls` trên
  Postgres throwaway bằng role `app_user` hạn chế (superuser bỏ qua RLS nên phải role hạn chế).
  Gồm cả phép kiểm bất biến "có `orgId` ⇒ có RLS+FORCE" (xem §5).
