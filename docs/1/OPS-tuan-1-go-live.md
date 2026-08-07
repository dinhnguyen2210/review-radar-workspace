# OPS — Checklist Tuần 1: Đưa ReviewRadar lên live thật

> **Mục tiêu tuần:** gỡ 3 nút thắt OPS chặn phát hành + 1 việc bảo mật khẩn.
> Không viết code mới. Đây là tài liệu **chạy tay từng bước**, tick từng ô.
>
> **Ngày lập:** 2026-08-05 · **Người thực hiện:** chủ dự án (cần credential thật)
>
> ⚠️ **Đọc trước 3 luật vàng (từ `05` §0):**
> 1. **Migration chạy TỪ MÁY DEV/CI**, dùng `DIRECT_URL` truyền **inline** — KHÔNG nhét vào Railway start command (sẽ treo).
> 2. **Migration trước, code sau.** Luôn tồn tại khoảng "schema mới + code cũ" → mọi migration phải backward-compatible.
> 3. **Xác nhận host bằng Railway/Neon dashboard**, đừng suy từ hình dạng chuỗi (staging giống hệt công thức production → rất dễ nhắm nhầm — bẫy A9).

---

## Thứ tự thực hiện (làm đúng thứ tự)

```
0. Rotate mật khẩu DB (KHẨN — đã lộ)   ─┐
1. Đối soát + áp migration [A11]         ├─ chặn phát hành
2. Đăng ký webhook Facebook [C5]         │
3. Kiểm live end-to-end [A5]            ─┘
4. Chốt & ghi nhật ký
```

---

## 0. 🔴 KHẨN — Rotate mật khẩu DB (đã lộ trong git history 2026-07-09)

> ✅ **XONG 2026-08-08** (chủ dự án báo): đã reset password Neon + cập nhật `DATABASE_URL`+`DIRECT_URL` trên Railway; `ENCRYPTION_KEY` giữ nguyên. Các ô dưới để lại làm tham chiếu quy trình.
>
> Mật khẩu DB từng xuất hiện trong chat/history → coi như đã lộ. Làm việc này **TRƯỚC** mọi thứ, vì các bước sau đều cần chuỗi kết nối mới.
>
> ⚠️ **Không hoàn tác (`05` §7):** rotate mật khẩu DB bắt buộc cập nhật ĐỒNG THỜI `DATABASE_URL` (Railway) **và** `DIRECT_URL`. Sót một cái → app hoặc migration chết.

- [ ] **0.1** Xác nhận cả 3 repo đang **private** trên GitHub (Settings → General → Danger Zone). Nếu lỡ public → chuyển private ngay.
- [ ] **0.2** Vào **Neon dashboard** → project production (`ep-restless-thunder-ao2p83n1`) → **Roles** → role `app_user` và role owner → **Reset password**. Ghi lại mật khẩu mới vào password manager (KHÔNG dán vào file/chat).
- [ ] **0.3** Làm tương tự cho staging (`ep-autumn-violet-aolfkb3j`).
- [ ] **0.4** Cập nhật biến môi trường **Railway (production)**:
  - `DATABASE_URL` → chuỗi runtime mới (role `app_user`, có pooler).
  - `DIRECT_URL` → chuỗi migration mới (role owner, direct — không qua pooler).
- [ ] **0.5** Cập nhật `.env` máy dev: chỉ trỏ **local/staging** (luật 2026-07-26 — chuỗi production KHÔNG nằm trong `.env` dev).
- [ ] **0.6** Railway tự redeploy sau khi đổi env → chờ app **UP** → mở app, đăng nhập thử 1 lần để xác nhận DB runtime OK.
- [ ] **0.7** (khuyến nghị) Cân nhắc rotate luôn `ENCRYPTION_KEY`? → **KHÔNG.** Đổi `ENCRYPTION_KEY` làm chết mọi token đã mã hoá (`05` §7). Chỉ rotate mật khẩu DB.

---

## 1. 🔴 Đối soát & áp migration [A11] — nút thắt rủi ro cao nhất

> Nhiều migration expand-only đã tạo trong code nhưng **chưa chắc đã áp lên DB**. Nếu chưa áp → C1/C6/C8/C9/C10 **lỗi trắng trên live** dù code đã merge.
>
> Danh sách migration nghi vấn cần kiểm:
> `add_review_pinned_at` · `add_sla_and_alert_mode` · `add_reply_template` · `add_review_topics` · `add_connection_comment_count`

### 1A. Đối soát STATUS trên PRODUCTION

```bash
# Chạy TỪ MÁY DEV, DIRECT_URL production truyền INLINE (không lưu vào .env)
cd review-radar-backend

DIRECT_URL="<chuỗi-DIRECT-production-mới-từ-bước-0.4>" \
  npx prisma migrate status
```

- [ ] **1.1** Đọc kỹ output. Xác nhận nó đang nhắm **đúng production** — đối chiếu host trong chuỗi với Neon dashboard (`ep-restless-thunder-ao2p83n1`). **Đừng suy từ hình dạng chuỗi.**
- [ ] **1.2** Ghi lại kết quả vào 3 nhóm:
  - `Database schema is up to date!` → **không cần làm gì** ở prod, sang staging (mục 1C).
  - `Following migration(s) have not yet been applied:` + danh sách → có migration **pending** → sang **1B**.
  - `Following migration(s) are applied to the database but missing from the local migrations directory` hoặc cảnh báo **drift/P3018** → sang **1D (xử lý P3018)**.

### 1B. Áp migration pending trên PRODUCTION

```bash
DIRECT_URL="<chuỗi-DIRECT-production-mới>" \
  npx prisma migrate deploy
```

- [x] **1.3** Chạy lệnh trên. `migrate deploy` chỉ áp phần **pending**, không tạo mới, không reset — an toàn cho prod. → **Đã chạy `prisma migrate deploy` trên prod 2026-08-06.**
- [ ] **1.4** Chạy lại `prisma migrate status` → phải thấy `Database schema is up to date!`. *(còn xác nhận bằng mắt — dùng `npm run prisma:status`)*
- [ ] **1.5** Sanity check nhanh trên live: mở tính năng phụ thuộc migration mới:
  - Ghim 1 review (cột `pinnedAt` — migration `add_review_pinned_at`).
  - Tạo 1 mẫu trả lời nhanh ở Cài đặt (bảng `ReplyTemplate` — `add_reply_template`).
  - Mở Dashboard xem khối phân tích chủ đề (`add_review_topics`).
  - Nếu bất kỳ cái nào lỗi 500 → migration chưa áp đủ, quay lại 1A.

### 1C. Lặp lại y hệt cho STAGING

```bash
DIRECT_URL="<chuỗi-DIRECT-staging-mới>" \
  npx prisma migrate status
# nếu có pending:
DIRECT_URL="<chuỗi-DIRECT-staging-mới>" \
  npx prisma migrate deploy
```

- [x] **1.6** Status staging (`ep-autumn-violet-aolfkb3j`) → nếu pending thì deploy → xác nhận up to date. → **Đã chạy `prisma migrate deploy` trên staging 2026-08-06.**

### 1D. ⚠️ Nếu gặp P3018 (migration failed / drift)

> P3018 thường xảy ra khi một migration đã chạy tay/nửa chừng, hoặc schema đã có sẵn object mà Prisma tưởng chưa áp.

- [ ] **1.7** Xác định migration nào bị kẹt (tên hiện trong lỗi).
- [ ] **1.8** **Nếu thay đổi đó THỰC SỰ đã có trong DB** (kiểm bằng cách query cột/bảng đó tồn tại):
  ```bash
  DIRECT_URL="<chuỗi-DIRECT-mới>" \
    npx prisma migrate resolve --applied <ten_migration_bi_ket>
  ```
  Đánh dấu là đã-áp rồi chạy lại `migrate deploy`.
- [ ] **1.9** **Nếu thay đổi CHƯA có trong DB** và migration lỗi giữa chừng → cân nhắc `--rolled-back` rồi sửa migration, **nhưng** vì expand/contract không rollback tự động (`05` §7) → dừng lại, kiểm bằng tay object nào đã tạo, đừng chạy mù.
- [ ] **1.10** Sau khi resolve → `migrate status` phải sạch trên cả 2 môi trường.

**✅ Cửa 1 hoàn thành khi:** cả prod + staging đều `up to date`, và 4 sanity check ở 1.5 chạy không lỗi.

---

## 2. 🔴 Đăng ký webhook Facebook [C5] — thoát khỏi polling 15'

> 📖 **Hướng dẫn chi tiết từng bước (khuyến nghị dùng):** [`HUONG-DAN-cua-2-webhook-facebook.md`](HUONG-DAN-cua-2-webhook-facebook.md) — có bảng lỗi thường gặp + bước gắn từng Page qua Graph API. Phần dưới là bản tóm tắt.
>
> Code webhook đã XONG (endpoint `GET/POST /api/webhooks/facebook`, verify token + HMAC chữ ký + 12 unit test). **Chưa làm** bước OPS ở Meta App Dashboard → FB chưa gọi vào → hệ thống vẫn dựa vào cron 15'.
>
> Endpoint hoạt động thế nào (để hiểu khi debug):
> - **GET** `/api/webhooks/facebook`: FB gọi để verify. Nếu `hub.verify_token` khớp env `FB_WEBHOOK_VERIFY_TOKEN` → trả lại `hub.challenge`.
> - **POST**: FB đẩy event `feed`. App verify `X-Hub-Signature-256` = HMAC(`FB_APP_SECRET`) trên **rawBody** → rút `post_id` → tìm Connection FB active khớp `externalId` → enqueue `sync-connection` → trả 200 nhanh.

### 2A. Chuẩn bị

- [ ] **2.1** Đặt env `FB_WEBHOOK_VERIFY_TOKEN` trên **Railway (production)** = một chuỗi ngẫu nhiên bí mật (ví dụ sinh bằng `openssl rand -hex 24`). Ghi lại để dán vào Meta ở bước 2.4. Chờ Railway redeploy.
- [ ] **2.2** Xác nhận endpoint public sống: mở trình duyệt / curl:
  ```bash
  curl "https://<backend-domain>/api/webhooks/facebook?hub.mode=subscribe&hub.verify_token=<GIA_TRI_VERIFY_TOKEN>&hub.challenge=test123"
  # Kỳ vọng trả về đúng: test123
  ```
  Nếu trả `test123` → verify token + endpoint OK. Nếu trả rỗng/403 → sai token hoặc app chưa nhận env mới.

### 2B. Đăng ký callback ở Meta App Dashboard (từng bước)

- [ ] **2.3** Vào <https://developers.facebook.com/apps> → chọn app ReviewRadar (khớp `FB_APP_ID`).
- [ ] **2.4** Menu trái → **Webhooks** (nếu chưa thấy: **Add Product** → **Webhooks** → Set up). Ở dropdown chọn đối tượng **Page** → **Subscribe to this object**.
- [ ] **2.5** Điền:
  - **Callback URL:** `https://<backend-domain>/api/webhooks/facebook`
  - **Verify Token:** đúng giá trị `FB_WEBHOOK_VERIFY_TOKEN` ở bước 2.1.
  - Bấm **Verify and Save** → Meta gọi GET tới endpoint; nếu 2.2 đã pass thì bước này sẽ xanh. Lỗi thường gặp: sai token, thiếu `/api`, app chưa redeploy.
- [ ] **2.6** Trong danh sách field của **Page**, tìm dòng **`feed`** → bấm **Subscribe**.
  - ⚠️ Chỉ subscribe **`feed`** (theo `06` C5). Không cần `ratings`/`mentions`.
- [ ] **2.7** **Subscribe từng Page cụ thể vào app** (bước hay bị quên — subscribe object ở 2.6 mới là bật field, còn phải gắn Page thật):
  - Cần **Page Access Token** của Page muốn theo dõi (lấy qua Graph API Explorer hoặc qua chính luồng kết nối FB của ReviewRadar).
  - Gọi:
    ```bash
    curl -X POST "https://graph.facebook.com/v22.0/{page-id}/subscribed_apps" \
      -d "subscribed_fields=feed" \
      -d "access_token={PAGE_ACCESS_TOKEN}"
    # Kỳ vọng: {"success": true}
    ```
  - Kiểm tra đã subscribe:
    ```bash
    curl "https://graph.facebook.com/v22.0/{page-id}/subscribed_apps?access_token={PAGE_ACCESS_TOKEN}"
    ```

### 2C. Xác minh webhook chạy thật

- [ ] **2.8** Vào 1 bài viết của Page đang theo dõi → **comment thử** một câu.
- [ ] **2.9** Xem log backend (Railway) → phải thấy: nhận POST `/api/webhooks/facebook` → verify chữ ký OK → enqueue `sync-connection`.
- [ ] **2.10** Trong app ReviewRadar → comment vừa đăng xuất hiện ở Hộp thư trong vài giây (không phải chờ đủ 15'). Nếu vẫn phải chờ cron → webhook chưa nhận được (kiểm lại 2.6/2.7).

**✅ Cửa 2 hoàn thành khi:** comment mới trên Page về app gần như tức thì qua webhook; cron 15' giờ chỉ còn là **lưới an toàn**.

---

## 3. 🔴 Kiểm live end-to-end [A5] — chỉ chủ dự án chạy được

> Cần OAuth thật + tài khoản Google/Facebook thật. Đây là lần đầu đi hết luồng trên môi trường live sau khi migration + webhook đã sẵn sàng.

### 3A. Kết nối Facebook mới → review về ngay

- [ ] **3.1** Đăng nhập app bằng tài khoản thật → tạo/dùng 1 org (1 quán).
- [ ] **3.2** Kết nối kênh **Facebook**: dán **URL bài viết** (chiến lược comment-as-review) → hoàn tất OAuth (`pages_read_engagement` + `pages_manage_engagement`).
- [ ] **3.3** Sau khi kết nối → các comment hiện có của bài đó phải **đồng bộ về Hộp thư ngay** (lần sync đầu).
- [ ] **3.4** Kiểm nhãn đúng: comment FB có `rating = null` → hiển thị nhãn **"💬 Bình luận"**, KHÔNG ép sao, KHÔNG bị coi là "xấu" (ràng buộc sản phẩm cố ý).

### 3B. Soạn AI → đăng lại

- [ ] **3.5** Chọn 1 comment → bấm soạn trả lời AI (tiếng Việt, đúng tone org) → chỉnh → **Đăng lại**.
- [ ] **3.6** Kiểm reply xuất hiện trên Facebook thật. Trạng thái reply chuyển `posted` (chỉ dùng enum `draft/posted/failed/copied`).
- [ ] **3.7** Kiểm `AiUsage` tăng đúng 1 (và quota Free = **30** hiển thị đúng còn lại).

### 3C. Kết nối Google Maps

- [ ] **3.8** Kết nối kênh **Google** (nếu GBP API đã được duyệt). Nếu chưa duyệt → ghi nhận là **blocker riêng**, không chặn cửa FB.
- [ ] **3.9** Review Google đồng bộ về → review ≤ 2★ kích hoạt cảnh báo.

### 3D. Cảnh báo review xấu (≤2★)

- [ ] **3.10** Có review ≤ 2★ (hoặc tự tạo tình huống test) → nhận cảnh báo qua **Telegram** (dùng `Org.telegramChatId`) **và Email** (`alertEmail`, fallback email owner; hiện gửi từ `onboarding@resend.dev`).
- [ ] **3.11** Xác nhận comment FB `null` sao **KHÔNG** kích hoạt cảnh báo (F5 cố ý không cảnh báo comment FB).

### 3E. "Đồng bộ lại" + backfill kết nối cũ

- [ ] **3.12** Bấm **"Đồng bộ lại"** thủ công → chạy 1 vòng sync ngay, không lỗi.
- [ ] **3.13** Với kết nối FB cũ (nếu có): xác nhận thông tin bài viết (`postMessage`/`postCreatedAt`/`postPermalink`) tự backfill ở vòng sync sau — không cần kết nối lại (best-effort, null ≠ lỗi).

### 3F. Push code còn treo [A2]

- [ ] **3.14** Commit + push **đúng thứ tự**: 2 subrepo trước → repo workspace sau (con trỏ submodule không được trỏ commit chưa push).
- [ ] **3.15** CI xanh (CI-as-signal — đỏ thì không merge).

**✅ Cửa 3 hoàn thành khi:** đi trọn vòng kết nối → đồng bộ → soạn AI → đăng lại → cảnh báo, trên live, với tài khoản thật.

---

## 4. Chốt & nhật ký

- [ ] **4.1** Ghi vào `05-operations-and-security.md` (hoặc nhật ký vận hành): ngày rotate mật khẩu DB, danh sách migration đã áp, ngày đăng ký webhook FB.
- [ ] **4.2** Cập nhật `06-todo-and-backlog.md`: đóng A11, A2, A5; C5 chuyển từ "XONG (code)" → "XONG (đã đăng ký webhook, chạy live)".
- [ ] **4.3** Chụp lại bằng chứng: screenshot `migrate status` sạch, `{"success": true}` của subscribed_apps, ảnh cảnh báo Telegram.

---

## Phụ lục — Sổ tay footgun (dán cạnh màn hình)

| Bẫy | Hậu quả | Cách tránh |
|---|---|---|
| Migration trong Railway start command | App **treo** khi khởi động | Chỉ chạy `prisma migrate deploy` từ dev/CI với `DIRECT_URL` inline |
| Nhắm nhầm staging↔prod | Áp migration sai DB | Đối chiếu host với Neon dashboard, đừng suy từ chuỗi (A9) |
| Đổi `ENCRYPTION_KEY` | Chết mọi token đã mã hoá, **không hoàn tác** | Chỉ rotate mật khẩu DB, không đụng key mã hoá |
| Rotate DB mà quên `DIRECT_URL` | Migration chết dù app chạy | Đổi cả `DATABASE_URL` **và** `DIRECT_URL` cùng lúc |
| `NEXT_PUBLIC_API_URL` thiếu `/api` | FE im lặng gọi localhost | Kèm `/api`; `NEXT_PUBLIC_API_BASE` là host trần |
| Subscribe field `feed` nhưng quên gắn Page | Webhook verify xanh nhưng không có event | Gọi `POST /{page-id}/subscribed_apps` (bước 2.7) |
| Migration đổi tên cột / thêm NOT NULL 1 lần | Vỡ code cũ đang chạy | Tách 2 lần deploy (expand → contract) |

---

*Tài liệu này chạy tay được ngay. Sau khi tick hết 3 cửa 🔴 → ReviewRadar đã live thật, chuyển sang Tuần 2 "Khách thật".*
