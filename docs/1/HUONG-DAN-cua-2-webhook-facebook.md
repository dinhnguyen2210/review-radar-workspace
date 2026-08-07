# Hướng dẫn chi tiết — Cửa 2: Đăng ký Webhook Facebook (C5)

> **Mục tiêu:** comment mới trên Page về Hộp thư ReviewRadar **gần như tức thì**, thay vì đợi cron 15 phút.
> **Người thực hiện:** chủ dự án (cần quyền Railway + Meta App Dashboard + là admin của Page).
> **Thời gian:** ~30–45 phút. **Không viết code** — code webhook đã xong; đây là các bước OPS chạy tay.
> **Điều kiện:** Cửa 0 (rotate DB) + Cửa 1 (migration) đã xong; backend đã deploy và UP.

---

## 0. Bối cảnh — webhook chạy thế nào (đọc để hiểu khi debug)

Endpoint (đã có sẵn, PUBLIC — Facebook gọi vào, không qua JWT):

- **GET `/api/webhooks/facebook`** — bước Facebook **xác minh đăng ký**. App trả lại `hub.challenge` **chỉ khi** `hub.mode=subscribe` **và** `hub.verify_token` **khớp** env `FB_WEBHOOK_VERIFY_TOKEN`. Sai/thiếu token ⇒ **403**.
- **POST `/api/webhooks/facebook`** — Facebook đẩy sự kiện. App:
  1. Verify header `X-Hub-Signature-256` = `sha256=` + HMAC‑SHA256(**`FB_APP_SECRET`**, *rawBody*). Sai chữ ký ⇒ **403** (chống giả mạo vì endpoint public).
  2. Rút các `post_id` có **bình luận MỚI** (chỉ `field=feed`, `item=comment`, `verb=add` — bỏ qua like/reaction/comment do chính Page đăng).
  3. Tìm **Connection Facebook đang `active`** có `externalId` khớp `post_id` → enqueue job `sync-connection` (SyncService kéo comment về).
  4. Luôn trả **200** nhanh (kể cả khi xử lý lỗi) để Facebook không retry‑storm; cron 15' vẫn là lưới an toàn.

> ⚠️ **Gotcha quan trọng nhất:** webhook **chỉ** kích sync cho **bài viết ĐÃ được kết nối** trong ReviewRadar (đã là một Connection `active`). Comment trên một bài **chưa kết nối** → event vẫn về nhưng bị **bỏ qua** (không có Connection khớp). Muốn theo dõi bài nào thì phải kết nối bài đó trong app trước (dán URL bài viết).

Biến môi trường liên quan (Railway, môi trường **production**):

| Env | Vai trò | Ghi chú |
|---|---|---|
| `FB_WEBHOOK_VERIFY_TOKEN` | Chuỗi bí mật tự đặt; khai TRÙNG ở Meta khi đăng ký callback (GET verify) | **Cần đặt mới** ở bước 1. Rỗng ⇒ GET luôn 403 (webhook chưa bật) |
| `FB_APP_SECRET` | Khoá HMAC verify POST | **Đã có sẵn** từ luồng OAuth Facebook — không tạo mới |
| `FB_APP_ID` | Định danh app Meta | Đã có |
| `FB_GRAPH_VERSION` | Phiên bản Graph API | Mặc định `v22.0` (dùng đúng version này trong các lệnh curl bên dưới) |

---

## 1. Đặt `FB_WEBHOOK_VERIFY_TOKEN` trên Railway

- [ ] **1.1** Sinh một chuỗi ngẫu nhiên bí mật:
  ```bash
  openssl rand -hex 24
  ```
  Ghi lại (password manager) — sẽ dán vào Meta ở bước 3.
- [ ] **1.2** Railway → service **backend (production)** → **Variables** → thêm/sửa:
  - `FB_WEBHOOK_VERIFY_TOKEN` = chuỗi vừa sinh.
- [ ] **1.3** Kiểm `FB_APP_SECRET` đã có sẵn (từ khi bật OAuth Facebook). Nếu chưa có → lấy từ Meta App Dashboard → **Settings → Basic → App secret** và đặt vào Railway.
- [ ] **1.4** Lưu → Railway **tự redeploy**. Chờ app **UP** (health xanh) rồi mới sang bước 2.

> Chuỗi production KHÔNG nằm trong `.env` dev (luật 2026‑07‑26). Chỉ đặt trên Railway.

---

## 2. Xác nhận endpoint verify sống (trước khi mở Meta)

- [ ] **2.1** Thay `<backend-domain>` và `<VERIFY_TOKEN>` rồi chạy:
  ```bash
  curl "https://<backend-domain>/api/webhooks/facebook?hub.mode=subscribe&hub.verify_token=<VERIFY_TOKEN>&hub.challenge=test123"
  ```
  **Kỳ vọng:** in ra đúng `test123`.
- [ ] **2.2** Nếu **không** trả `test123`:
  - Trả rỗng/403 → sai token, **thiếu `/api`** trong path, hoặc app **chưa redeploy** xong env mới.
  - 404 → sai domain hoặc route không tồn tại (kiểm lại deploy).
  - Sửa xong lặp lại 2.1 tới khi ra `test123`. **Không sang bước 3 khi 2.1 chưa pass** — Meta "Verify and Save" sẽ đỏ.

---

## 3. Đăng ký callback ở Meta App Dashboard

- [ ] **3.1** Vào <https://developers.facebook.com/apps> → chọn app ReviewRadar (khớp `FB_APP_ID`).
- [ ] **3.2** Menu trái → **Webhooks**. Nếu chưa có: **Add Product** → **Webhooks** → **Set up**.
- [ ] **3.3** Ở dropdown đối tượng, chọn **Page** → **Subscribe to this object**.
- [ ] **3.4** Điền hộp thoại:
  - **Callback URL:** `https://<backend-domain>/api/webhooks/facebook`  *(nhớ `/api`)*
  - **Verify Token:** đúng giá trị `FB_WEBHOOK_VERIFY_TOKEN` ở bước 1.1.
  - Bấm **Verify and Save**. Meta gọi GET tới endpoint → nếu bước 2.1 đã pass thì sẽ **xanh**.
- [ ] **3.5** Lỗi "The URL couldn't be validated" thường do: sai verify token, thiếu `/api`, app chưa redeploy, hoặc domain chưa public.

---

## 4. Subscribe field `feed`

- [ ] **4.1** Trong danh sách field của đối tượng **Page**, tìm dòng **`feed`** → bấm **Subscribe**.
- [ ] **4.2** ⚠️ **Chỉ** subscribe **`feed`**. KHÔNG cần `ratings`/`mentions`/`conversations` (app dùng chiến lược comment‑as‑review, chỉ quan tâm bình luận trên bài).

---

## 5. Gắn từng Page cụ thể vào app (bước hay bị quên)

> Bước 3–4 mới **bật khả năng** nhận field `feed`. Còn phải **đăng ký từng Page thật** vào app thì Facebook mới đẩy event của Page đó. Thiếu bước này = "Verify and Save" xanh nhưng **không có event nào về**.

- [ ] **5.1** Lấy **Page Access Token** của Page muốn theo dõi. Hai cách:
  - **Cách A (nhanh):** Graph API Explorer (<https://developers.facebook.com/tools/explorer>) → chọn app → **Get Page Access Token** → chọn Page → cấp quyền `pages_read_engagement`, `pages_manage_metadata`.
  - **Cách B:** dùng chính token Page mà ReviewRadar đã lưu khi kết nối bài của Page đó (nếu tiện lấy ra).
- [ ] **5.2** Lấy **Page ID**: Graph API Explorer gọi `GET /me?fields=id,name` bằng Page token, hoặc xem ở **Page → About**.
- [ ] **5.3** Đăng ký Page vào app:
  ```bash
  curl -X POST "https://graph.facebook.com/v22.0/{page-id}/subscribed_apps" \
    -d "subscribed_fields=feed" \
    -d "access_token={PAGE_ACCESS_TOKEN}"
  # Kỳ vọng: {"success": true}
  ```
- [ ] **5.4** Kiểm đã subscribe:
  ```bash
  curl "https://graph.facebook.com/v22.0/{page-id}/subscribed_apps?access_token={PAGE_ACCESS_TOKEN}"
  # Kỳ vọng: có app ReviewRadar trong data[], subscribed_fields chứa "feed"
  ```
- [ ] **5.5** Lặp 5.1–5.4 cho **mỗi** Page cần theo dõi.

---

## 6. Xác minh webhook chạy thật (end‑to‑end)

> Nhớ Gotcha ở §0: bài test phải **đã được kết nối** trong ReviewRadar (là Connection `active`).

- [ ] **6.1** Trong ReviewRadar: kết nối **URL một bài viết** của Page (nếu chưa) → chờ vòng sync đầu kéo comment hiện có về.
- [ ] **6.2** Vào đúng **bài đó** trên Facebook → **comment thử** một câu.
- [ ] **6.3** Xem **log backend (Railway)** → phải thấy: nhận `POST /api/webhooks/facebook` → verify chữ ký OK → dòng `Webhook FB: enqueue sync cho N kết nối (...)`.
- [ ] **6.4** Trong app → comment vừa đăng xuất hiện ở **Hộp thư trong vài giây** (không phải chờ 15').

**✅ Cửa 2 hoàn thành khi:** comment mới trên Page về app gần như tức thì qua webhook; cron 15' giờ chỉ còn là lưới an toàn.

---

## 7. Bảng lỗi thường gặp

| Triệu chứng | Nguyên nhân hay gặp | Cách sửa |
|---|---|---|
| curl 2.1 không trả `test123` | Sai verify token · thiếu `/api` · app chưa redeploy env mới | Đối chiếu token với Railway; thêm `/api`; chờ redeploy UP |
| Meta "Verify and Save" đỏ | 2.1 chưa pass · domain chưa public | Sửa cho 2.1 xanh trước rồi Save lại |
| POST về nhưng **403** (log "Chữ ký webhook không hợp lệ") | `FB_APP_SECRET` trên Railway **khác** app secret ở Meta | Đồng bộ `FB_APP_SECRET` = App secret hiện tại của app |
| "Verify and Save" xanh nhưng **không có event nào** | Quên **§5** (chưa gắn Page vào app) · subscribe sai field | Chạy `POST /{page-id}/subscribed_apps` với `subscribed_fields=feed` |
| Event về (log nhận POST) nhưng **không sync** | Bài **chưa kết nối** trong app · Connection không `active` · `post_id` không khớp `externalId` | Kết nối bài trong ReviewRadar; kiểm Connection đang active; đối chiếu định dạng `post_id` FB gửi (`{pageId}_{postId}`) với `externalId` đã lưu |
| Chỉ nhận được khi mình comment, không nhận khi khách comment | App còn **Development mode** / thiếu quyền `pages_read_engagement` được duyệt | Chuyển app sang Live + hoàn tất App Review các quyền Page |
| Reply/like không kích sync | **Đúng thiết kế** — chỉ `verb=add` của `item=comment` mới xử lý | Không cần sửa |

---

## 8. Lưu ý bảo mật

- **Không** log `rawBody`/toàn bộ header webhook ra nơi lưu dài hạn (tránh lộ chữ ký/nội dung).
- Giữ `FB_WEBHOOK_VERIFY_TOKEN` bí mật như secret; nếu lộ thì rotate (đổi ở Railway **và** Meta).
- Endpoint public nên **HMAC verify là bắt buộc** — đừng tắt. Thiếu `FB_APP_SECRET` ⇒ app từ chối mọi POST (đúng, an toàn).
- Cron 15' **giữ nguyên** làm lưới an toàn — webhook rớt event vẫn không mất dữ liệu.

---

## 9. Chốt & nhật ký (sau khi xong)

- [ ] **9.1** Ghi vào `05-operations-and-security.md`: ngày đăng ký webhook FB + danh sách Page đã `subscribed_apps`.
- [ ] **9.2** `06-todo-and-backlog.md`: C5 chuyển từ "XONG (code)" → "XONG (đã đăng ký webhook, chạy live)".
- [ ] **9.3** `OPS-tuan-1-go-live.md`: tick các ô mục 2 (Cửa 2) + tick trạng thái ở đầu file này.
- [ ] **9.4** Lưu bằng chứng: `{"success": true}` của subscribed_apps + ảnh log Railway nhận POST + comment về Hộp thư.
