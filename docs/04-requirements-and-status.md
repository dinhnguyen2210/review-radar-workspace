# 04 — Yêu cầu sản phẩm và trạng thái

Cập nhật: **2026-07-30**. Trạng thái phản ánh code thật, không phải kế hoạch.

Ký hiệu: ✅ xong · 🟡 xong một phần · ⛔ cố ý chưa làm

## 1. Người dùng mục tiêu

Chủ quán ăn / F&B nhỏ ở Việt Nam, tự quản lý trang Facebook và địa điểm Google Maps, không
có nhân sự chuyên chăm sóc đánh giá. Giao diện và mọi nội dung sinh ra đều **tiếng Việt**.

Giả định vận hành: **một org = một quán**, một người dùng chính (`role=owner`). Nhiều
location cho một org là hướng mở rộng, **chưa** làm.

> ℹ️ "Một owner" là **giả định vận hành hiện tại, không phải ràng buộc cứng của schema**.
> `OrgMember.role` đã có sẵn `owner | manager` và bảng quan hệ người↔quán là nhiều-nhiều —
> nghĩa là schema **đã sẵn sàng đa thành viên**, chỉ chưa có giao diện mời thành viên (xem
> C11 trong [06](06-todo-and-backlog.md)). Đừng hiểu "1 owner" là chặn cứng ở tầng dữ liệu.

## 2. Tính năng F1–F6

### F1 — Kết nối kênh ✅

| Yêu cầu | Trạng thái |
|---|---|
| Kết nối Google Business Profile qua OAuth | ✅ |
| Kết nối Facebook qua OAuth, chọn Page rồi chọn bài viết | ✅ |
| Không bắt người dùng tự lấy access token / resource name | ✅ |
| Token mã hoá at-rest (AES-256-GCM) | ✅ |
| Tạm dừng / bật lại kênh mà không mất token | ✅ |
| Ngắt kết nối: thu hồi token + **giữ row ở trạng thái `revoked`** (KHÔNG xoá row Connection — `Review→Connection` là `onDelete: Restrict`), token bị xoá sạch, giữ lịch sử review | ✅ |
| Thêm bài viết thứ 2+ của Page đã kết nối, không đăng nhập lại | ✅ |
| Hiển thị **thông tin bài viết** (nội dung rút gọn, ngày đăng, link, số bình luận đã đồng bộ) | ✅ (FE đã hiện ở hàng kết nối) |
| Đồng bộ ngay khi vừa kết nối (không chờ cron) | ✅ |
| Nút "Đồng bộ lại" thủ công | ✅ (FE 2026-08-01; nút "Làm mới" ở Hộp thư cũng kích sync **mọi** kết nối active rồi refetch — `useSyncAllConnections`) |
| **Nút ngắt kết nối hiện rõ** trên mỗi hàng (trước ẩn trong menu ⋮) | ✅ 2026-08-01 |
| **"Ngắt cả Page"** — gỡ toàn bộ bài của một Page cùng lúc (chỉ hiện khi Page >1 bài) | ✅ 2026-08-01 |
| Hiện **lý do** kênh lỗi trên giao diện | ✅ **2026-07-25** — expose `lastErrorCode` (`SYNC_ERROR_AUTH` \| `SYNC_ERROR_TEMPORARY`), FE dịch theo locale dưới badge "Cần kết nối lại". `lastErrorMsg` (câu VN) vẫn **giữ nội bộ**, KHÔNG expose. Xem C3 trong [06](06-todo-and-backlog.md) |

### F2 — Hộp thư đánh giá ✅

| Yêu cầu | Trạng thái |
|---|---|
| Gom Google + Facebook về một danh sách | ✅ |
| Lọc theo kênh / trạng thái / số sao / chỉ đánh giá xấu | ✅ (lọc phía server) |
| Lọc theo **bài viết** Facebook | ✅ |
| Sắp xếp theo thời gian / số sao / tên khách | ✅ |
| **Hiện nguồn Page/bài** của mỗi comment (list + chi tiết, kèm link "Xem bài") | ✅ 2026-08-01 — suy từ `review.connectionId`, xem `connectionSourceLabel` |
| Phân trang ổn định (không nhảy bản ghi) | ✅ tie-breaker `id` |
| Bỏ qua một đánh giá | ✅ |
| Trạng thái lọc + trang lưu trong URL (chia sẻ được link) | ✅ |
| Tìm kiếm toàn văn theo nội dung / tên khách | ⛔ chưa có |
| Ghim đánh giá quan trọng | ⛔ chưa có — đề xuất ở [06](06-todo-and-backlog.md) |

### F3/F4 — Soạn và đăng trả lời ✅

| Yêu cầu | Trạng thái |
|---|---|
| Sinh nháp tiếng Việt theo tông giọng của quán | ✅ |
| Chủ quán sửa nháp trước khi đăng | ✅ |
| Đăng ngược lên Google | ✅ |
| Đăng ngược lên Facebook (reply vào comment) | ✅ |
| Fallback "copy để dán tay" khi không đăng được | ✅ `mode: 'copy_fallback'` → Reply=`copied` |
| **Comment đã bị xóa trên FB → reply báo lỗi** (không gộp vào copy_fallback) | ✅ 2026-08-01 — `REPLY_TARGET_DELETED`, Reply=`failed`, hiện "Bình luận này đã bị xóa…" |
| Chặn gọi AI khi hết hạn mức (kiểm **trước** khi gọi LLM) | ✅ |
| Ghi lại chi phí từng lần gọi AI | ✅ bảng `AiUsage` |
| Chống prompt-injection từ nội dung đánh giá | ✅ |
| Mẫu câu trả lời nhanh (không tốn AI) | ⛔ chưa có |
| Trả lời hàng loạt | ⛔ chưa có |

### F5 — Cảnh báo đánh giá xấu ✅

| Yêu cầu | Trạng thái |
|---|---|
| Cảnh báo khi có đánh giá ≤ 2 sao | ✅ qua queue riêng |
| Gửi Telegram + Email | ✅ |
| Người nhận cấu hình **theo từng org** | ✅ |
| Bắn thử cảnh báo để kiểm cấu hình | ✅ `POST /org/settings/test-alert` |
| Cảnh báo khi kênh chết (`status='error'`) | ✅ |
| Cảnh báo cho bình luận Facebook | ⛔ **cố ý không** — comment không có số sao |
| Digest hàng ngày/tuần thay vì bắn từng cái | ⛔ chưa có |

### F6 — Dashboard 🟡

| Yêu cầu | Trạng thái |
|---|---|
| Số liệu tổng quan + review mới nhất | ✅ |
| Xu hướng theo tuần | ✅ |
| Onboarding nhắc việc chưa làm | ✅ |
| Phân tích chủ đề (món ăn / phục vụ / giá) | ⛔ chưa có |

## 3. Yêu cầu phi chức năng

| Yêu cầu | Trạng thái |
|---|---|
| Đa tenant, cách ly dữ liệu giữa các org | ✅ `orgId` từ JWT + **RLS ở tầng DB** |
| Token nền tảng mã hoá at-rest | ✅ AES-256-GCM |
| Rate limit | ✅ global 100/phút, auth 5/phút |
| Security headers + CSP | ✅ `helmet` (BE) + `next.config.mjs` (FE) |
| Sync idempotent (không nhân bản review) | ✅ unique `[orgId, channel, externalId]` |
| Chịu lỗi tạm thời của nền tảng | ✅ đếm 5 lần liên tiếp mới báo hỏng |
| Kiểm soát chi phí AI | ✅ hạn mức + model rẻ + ghi log chi phí |
| CI chạy trên mọi push/PR | ✅ (là **tín hiệu**, không chặn merge — xem [05](05-operations-and-security.md)) |
| Test tự động backend | ✅ Jest, hiện > 300 test (**chưa** gồm test RLS — xem dòng dưới) |
| Test tự động frontend | 🟡 không có unit test; có lint + typecheck + Playwright E2E |
| Test phủ RLS | 🟡 `npm run verify:rls` thủ công — nay có cả phép kiểm **bất biến** "mọi bảng `orgId` (trừ `OrgMember`) đều RLS+FORCE" (PASS 6/6 staging). Chưa đưa vào CI |
| Audit log | ⛔ cố ý chưa làm |
| Thanh toán / subscription | ⛔ cố ý chưa làm, chờ chốt mô hình giá |

## 4. Giới hạn đã biết, **không** phải bug

1. **Bình luận Facebook không có số sao** ⇒ không cảnh báo, và khi sắp xếp theo sao thì
   luôn nằm cuối. Hệ quả trực tiếp của chiến lược comment-as-review.
2. **Link `pfbid...` không dùng được.** Không có id số ⇒ Graph API không giải được. Người
   dùng phải lấy permalink có id số.
3. **Độ trễ đồng bộ tới 15 phút** với đánh giá mới (trừ khi bấm "Đồng bộ lại"). Có hướng
   giảm bằng webhook — xem [06](06-todo-and-backlog.md).
4. **Hai enum `plan` khác nhau** (`OrgPlan` vs `BillingPlan`) — cố ý, đừng gộp.
5. **Không tự nâng gói được** trừ khi bật `ALLOW_SELF_UPGRADE=true`.

## 5. Nguyên tắc sản phẩm & UX (đúc kết — đã gộp từ các doc review/advice)

> Phần này gộp phần **cốt lõi** của các tài liệu review/khuyên nay đã xoá:
> `02-LOI-KHUYEN` (BE), `REVIEW-UI-UX`, `SPEC-review-card`. Chi tiết đầy đủ nằm trong
> lịch sử git nếu cần tra lại.

**Sản phẩm (định hướng):**
- **MVP = "một việc làm cực tốt"**: giúp quán không bỏ sót & trả lời review nhanh, lịch sự,
  đúng tông giọng. Đừng ôm Google + Facebook + Zalo trong v1.
- **Bán "sự an tâm", không bán "AI".** Chủ quán mua kết quả (không mất khách vì review xấu),
  không mua công nghệ.
- **Pricing phải > cost.** Luôn tính chi phí AI/hạ tầng theo org trước khi định giá gói.
- **Human-in-the-loop bắt buộc:** AI chỉ soạn nháp, người luôn duyệt trước khi đăng.

**UX (đối tượng: chủ quán F&B Việt Nam, KHÔNG rành công nghệ):**
- **Kim tự tháp hành động**: việc phải làm → chỉ số → đang diễn ra → bối cảnh dài hạn.
- **Tránh mọi lặp lại**: một thông tin xuất hiện đúng **một** chỗ (điểm TB, tiêu đề trang…).
- **Ngôn ngữ tích cực, phi-đổ-lỗi**; **empty state** phải kèm hướng dẫn bước tiếp theo;
  **app shell nhất quán** (sidebar desktop / drawer mobile, không lẫn top-nav).

**Review-card (component hiển thị đánh giá — dùng chung Hộp thư + Dashboard):**
- **KHÔNG bao giờ render dữ liệu thô của backend ra thẳng UI** — mọi field qua một lớp
  *format* thuần (dễ test). Một `ReviewCard` duy nhất là "nguồn sự thật", tránh Hộp thư và
  Dashboard render lệch nhau. Rating `null` (Facebook) → chip "Bình luận"; ≤2 sao → sao đỏ.
