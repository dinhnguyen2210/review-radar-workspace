# 01 — Kiến trúc tổng quan

## 1. Sản phẩm giải quyết chuyện gì

ReviewRadar là MVP quản lý đánh giá đa kênh cho quán ăn / F&B Việt Nam. Vấn đề của chủ
quán: đánh giá nằm rải rác ở Google Maps và bình luận Facebook, không ai trả lời kịp,
đánh giá 1–2 sao trôi mất mấy ngày mới biết.

Bốn việc hệ thống làm:

1. **Gom** đánh giá Google + bình luận bài viết Facebook về **một hộp thư**.
2. **Soạn** câu trả lời tiếng Việt bằng AI theo tông giọng của quán.
3. **Đăng** câu trả lời ngược lại nền tảng (hoặc trả text để chủ quán tự dán khi kênh
   không cho đăng).
4. **Cảnh báo** ngay khi có đánh giá xấu (≤ 2 sao) qua Telegram + Email.

## 2. Ba repo, một hệ thống

```
review-radar-workspace  (repo này — private)
├── review-radar-backend/    submodule → NestJS + Prisma + PostgreSQL + Redis/BullMQ
├── review-radar-frontend/   submodule → Next.js App Router + Tailwind + React Query
├── docs/                    ← tài liệu kiến trúc (file bạn đang đọc)
├── template/                khung checklist review
└── review_output/           kết quả các đợt review
```

Hai repo con **chỉ nói chuyện qua HTTP REST + JWT**. Không dùng chung code, không dùng
chung package. Ranh giới duy nhất giữa chúng là `review-radar-backend/docs/CONTRACT-API.md`
và file `openapi.json` sinh ra từ đó.

> Tách khỏi monorepo `review-radar` ngày **2026-07-07**. Một thay đổi chạm cả hai phía
> = **hai commit ở hai repo**, rồi mới cập nhật con trỏ submodule ở repo workspace.
> Luôn push subrepo **trước**, root **sau**.

## 3. Sơ đồ hệ thống

```mermaid
flowchart TB
    subgraph client[Trình duyệt chủ quán]
        FE[Next.js App Router<br/>Vercel]
    end

    subgraph api[API process - Railway]
        NEST[NestJS REST API<br/>prefix /api]
        CRON[Cron producer<br/>SYNC_CRON, mặc định 15 phút]
        SW[SyncWorker<br/>BullMQ consumer]
        AW[AlertsWorker<br/>BullMQ consumer]
    end

    subgraph data[Hạ tầng dữ liệu]
        PG[(PostgreSQL - Neon<br/>Row Level Security)]
        REDIS[(Redis - Upstash<br/>queue review-sync + notifications)]
    end

    subgraph ext[Dịch vụ ngoài]
        G[Google Business Profile API]
        FB[Facebook Graph API]
        AI[Anthropic Claude]
        TG[Telegram Bot]
        RS[Resend Email]
    end

    FE -->|Bearer JWT| NEST
    NEST --> PG
    NEST --> REDIS
    CRON --> REDIS
    REDIS --> SW
    REDIS --> AW
    SW --> G
    SW --> FB
    SW --> PG
    NEST -->|soạn trả lời| AI
    NEST -->|đăng trả lời| G
    NEST -->|đăng trả lời| FB
    AW --> TG
    AW --> RS
```

**Điểm dễ hiểu nhầm nhất:** không có worker process riêng. Cron producer, SyncWorker và
AlertsWorker đều chạy **bên trong đúng process API** (`node dist/main`), vì `SyncModule`
được `AppModule` import. `Procfile` và `docker-compose.yml` cố tình không có entry worker.
Muốn tách sau này thì phải thêm file bootstrap **và** chặn worker bằng biến môi trường để
process web không chạy trùng.

## 4. Stack và lý do chọn

| Lớp | Công nghệ | Ghi chú |
|---|---|---|
| Frontend | Next.js 14 App Router, TailwindCSS, TanStack React Query | Deploy Vercel |
| Backend | NestJS (TypeScript), Prisma ORM | Deploy Railway, mọi route prefix `/api`, port 4000 |
| CSDL | PostgreSQL (Neon) | Bật Row Level Security, xem [02-database-spec.md](02-database-spec.md) |
| Hàng đợi | Redis (Upstash) + BullMQ | Queue `review-sync` và `notifications` |
| AI | Anthropic Claude (model rẻ, mặc định Haiku qua `AI_MODEL`) | Có hạn mức theo org |
| Cảnh báo | Telegram Bot (dùng chung) + Resend Email | Người nhận cấu hình **theo từng org** |

Không repo nào có cấu hình Prettier — **format bằng tay theo style xung quanh**.

## 5. Bản đồ module backend (theo tính năng F1–F6)

| Module | Tính năng | Trách nhiệm |
|---|---|---|
| `auth` | — | Đăng ký/đăng nhập, JWT access 15 phút + refresh token xoay vòng, Google SSO |
| `connections` | **F1** | Kết nối kênh, luồng OAuth Facebook/Google, mã hoá token |
| `reviews` | **F2** | Hộp thư: lọc, sắp xếp, phân trang, bỏ qua |
| `replies` + `ai` | **F3/F4** | Soạn nháp AI, sửa nháp, đăng trả lời |
| `alerts` | **F5** | Cảnh báo đánh giá xấu qua queue riêng |
| `dashboard` | **F6** | Thống kê tổng quan |
| `sync` | xuyên suốt | Cron producer + worker kéo dữ liệu về |
| `billing` | — | Hạn mức AI theo gói, reset hàng tháng |
| `providers` | xuyên suốt | **Adapter** cho từng nền tảng ngoài |
| `org` | — | Cấu hình quán: tông giọng AI, kênh nhận cảnh báo |

## 6. Điểm thiết kế quan trọng nhất: Provider adapter

Mọi tích hợp ngoài đều implement `ReviewProvider`
(`src/providers/review-provider.interface.ts`). Logic nghiệp vụ (`reviews`, `replies`,
`sync`, `ai`, `alerts`) **chỉ nhìn thấy `NormalizedReview`**, không bao giờ thấy payload
thô của Google/Facebook.

```
SyncService ──> ReviewProvider (interface)
                     ├── GoogleProvider    (GBP API v4)
                     └── FacebookProvider  (Graph API, mặc định v22.0)
```

Thêm kênh mới = viết một adapter mới, **không** phải rắc `if (channel === ...)` vào code
nghiệp vụ.

### Facebook = "comment-as-review"

API reviews/ratings của Facebook Page đã bị gỡ (Graph v22.0). Nên ReviewRadar coi **mỗi
bình luận trên một bài viết** là một đánh giá:

- Google: `Connection.externalId` = resource name địa điểm (`accounts/{id}/locations/{id}`).
- Facebook: `Connection.externalId` = **post id** dạng `{pageId}_{postId}` → **mỗi bài
  viết là một Connection riêng**.
- Mỗi comment → một `NormalizedReview` với `rating = null` (bình luận không có sao).

Hệ quả kéo theo khắp hệ thống, phải nhớ:

- Đánh giá Facebook **không bao giờ được cảnh báo** (F5 lọc `rating <= 2`, mà rating null).
- Sắp xếp theo rating phải xử lý null tường minh, nếu không nhóm Facebook chiếm hết đầu bảng.
- Nhiều dòng kết nối Facebook có cùng `displayName` (tên Page) → cần thông tin bài viết
  (`postMessage`, `postCreatedAt`, `postPermalink`) mới phân biệt được.

## 7. Dữ liệu đi đường nào (một vòng đời đánh giá)

```mermaid
sequenceDiagram
    participant Cron as Cron/API
    participant Q as Redis queue
    participant SW as SyncWorker
    participant P as Provider adapter
    participant DB as PostgreSQL
    participant AQ as notifications queue
    participant AW as AlertsWorker

    Cron->>Q: enqueue sync-all (15 phút/lần)<br/>hoặc sync-connection (khi kết nối mới / bấm refresh)
    Q->>SW: nhận job
    SW->>P: fetchRecentReviews(conn, limit)
    P-->>SW: NormalizedReview[]
    SW->>DB: upsert theo unique (orgId, channel, externalId)
    SW->>DB: cập nhật lastSyncAt, reset syncFailCount
    SW->>AQ: review mới có rating <= 2 → job bad-review
    AQ->>AW: nhận job
    AW->>AW: gửi Telegram + Email
    AW->>DB: alertSent = true nếu ít nhất 1 kênh thành công
```

Tính idempotent nằm ở khoá `Review @@unique([orgId, channel, externalId])`: sync lại chỉ
upsert, không bao giờ nhân bản. **`orgId` trong khoá là bắt buộc** — thiếu nó, hai org
cùng theo dõi một bài viết Facebook sẽ đụng nhau và org thứ hai đồng bộ ra hộp thư trống
mà không báo lỗi gì (đã từng là bug, xem comment trong schema).

## 8. Ranh giới FE↔BE và quy trình đồng bộ contract

Contract là **thủ công giữa hai repo** — CI mỗi repo chỉ kiểm artifact của chính nó. Sau
**mọi** thay đổi shape API, làm đủ 4 bước trong một lượt:

1. Sửa `review-radar-backend/docs/CONTRACT-API.md`.
2. Backend: `npm run openapi:gen`, commit `openapi.json`.
3. **Copy `openapi.json`** từ gốc repo backend sang gốc repo frontend.
4. Frontend: `npm run types:gen`, commit cả `openapi.json` lẫn `src/types/api.gen.ts`.

**Lưới an toàn cho bước copy (mới):** repo workspace có CI riêng
`.github/workflows/openapi-sync.yml` + `scripts/check-openapi-sync.sh` **so byte-for-byte**
hai bản `openapi.json` của hai submodule. Đây là mắt xích duy nhất bắt được **bước 3 bị quên**:
CI của BE chỉ bảo đảm openapi.json khớp code BE, CI của FE chỉ bảo đảm `api.gen.ts` khớp
openapi.json ĐÃ COMMIT ở FE — không repo con nào thấy được bản FE bị cũ so với BE. Chạy tay:
`bash scripts/check-openapi-sync.sh` từ gốc workspace. (CI-as-signal, cần secret
`WORKSPACE_SUBMODULE_TOKEN` để checkout submodule private — xem đầu file workflow.)

`frontend/src/types/api.gen.ts` **không bao giờ được sửa tay** — backend sở hữu mọi enum
và mọi shape.

### Hai cái bẫy nằm ngay trên ranh giới này

- **Hai enum `plan` khác nhau, cố ý:** `OrgPlan` = `free/basic/pro` (gói của quán) và
  `BillingPlan` = `free/pro/business` (bậc thanh toán). **Đừng gộp.**
- **`Review.status` là `unanswered/answered/ignored`**, không phải `pending/replied`.

## 9. Chạy toàn stack ở máy local

```bash
# Backend — cổng 4000, mọi route prefix /api
cd review-radar-backend && npm run start:dev
#   hoặc: docker compose up --build   (API + Postgres + Redis)

# Frontend — cổng 3000, mong API ở 4000
cd review-radar-frontend && npm run dev
```

`NEXT_PUBLIC_API_URL` **phải kèm prefix `/api`**. Thiếu nó ở production thì frontend im
lặng gọi về localhost. `NEXT_PUBLIC_API_BASE` là host trần (không `/api`), chỉ dùng dựng
link Google SSO.

Kiểm tra: backend `npm test` (Jest); frontend không có unit test — kiểm bằng
`npm run lint` + `npm run typecheck`, thêm Playwright E2E cho luồng chính.
