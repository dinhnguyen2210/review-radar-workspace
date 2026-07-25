# 06 — Việc cần làm và hướng phát triển

Cập nhật **2026-07-24**. Chia làm ba phần: việc đang dở ngay bây giờ, nợ kỹ thuật, và
nghiên cứu tính năng mới **dựa trên code hiện có**.

---

## A. Việc đang dở ngay bây giờ

| # | Việc | Ghi chú |
|---|---|---|
| A1 | **Áp 2 migration lên production** | `20260724090000_add_facebook_post_meta`, `20260724093000_add_review_connection_index`. Chạy `npx prisma migrate deploy` với `DIRECT_URL` **từ máy dev/CI, TRƯỚC khi deploy code**. Cả hai expand-only ⇒ an toàn với DB đang chạy |
| A2 | **Commit + push** | Backend → frontend → repo workspace (con trỏ submodule). Subrepo push trước, root sau |
| A3 | **Cài Playwright ở máy dev** | `npx playwright install` — E2E hiện không chạy được (`chrome-headless-shell` chưa có) |
| A4 | Thêm E2E cho luồng "Đồng bộ lại" | Chưa có spec nào mock `POST /connections/:id/sync` (202 + các mã lỗi) |
| A5 | Kiểm thật trên môi trường chạy | Sau khi deploy: bấm kết nối bài mới → xem có đồng bộ ngay không; bấm "Đồng bộ lại"; kiểm 2 kết nối cũ có tự hiện thông tin bài viết sau vòng sync kế tiếp không |

---

## B. Nợ kỹ thuật đã biết

| # | Việc | Vì sao chưa làm |
|---|---|---|
| B1 | `ChannelInterest` chưa bật RLS | Có `orgId` mà chưa bật — **lệch chuẩn, đã biết**, độ nhạy cảm thấp |
| B2 | Jest chưa phủ RLS | Đang kiểm thủ công bằng `npm run verify:rls` |
| B3 | Frontend không có unit test | Chỉ có lint + typecheck + Playwright E2E |
| B4 | `npm audit` còn lỗ hổng cần nâng major | uuid/googleapis, `@nestjs/schedule`, `@nestjs/core`, Next 15/16 — làm riêng, có kiểm thử |
| B5 | Không có audit log | Cố ý hoãn |
| B6 | Không có bảng subscription/payment | Cố ý hoãn tới khi chốt mô hình giá |
| B7 | OAuth `state`/CSRF, refresh+revoke JWT, CSP nonce | Cố ý hoãn — xem [05 §8](05-operations-and-security.md) |
| B8 | i18n lỗi validate (ValidationPipe) — **Phase 2** | Phase 1 (lỗi nghiệp vụ có `code`, xem [03 §3.4](03-business-flows.md)) đã xong 2026-07-25. Lỗi validate còn trả mảng string tiếng Việt không code ⇒ FE hiện nguyên văn; muốn dịch cần `exceptionFactory` phát code theo constraint |
| B9 | i18n `lastErrorMsg` (lỗi sync đã lưu) — **Phase 3** | Là chuỗi VN lưu DB ⇒ cần thêm cột `lastErrorCode` + migration (expand/contract) rồi FE dịch. Ưu tiên thấp |

---

## C. Nghiên cứu tính năng mới

Đánh giá dựa trên code thật. **Công**: S = vài giờ, M = 1–2 ngày, L = nhiều ngày.
**Giá trị**: đứng từ góc nhìn chủ quán.

### C1. Ghim bình luận quan trọng ⭐ nên làm sớm — công S

Chủ quán muốn đánh dấu vài bình luận cần theo dõi (khách khiếu nại, khách VIP, phản hồi
lặp lại nhiều lần).

Cách làm rẻ nhất, khớp với schema hiện tại:

- Thêm `Review.pinnedAt DateTime?` (nullable ⇒ **expand-only**, an toàn). Dùng `DateTime`
  thay vì `Boolean` để biết luôn *ghim lúc nào* và sắp xếp ghim mới nhất lên trước — cùng
  triết lý với `toneConfiguredAt`.
- `PATCH /reviews/:id/pin` `{ pinned: boolean }`, đối xứng với `/reviews/:id/ignore` đã có.
- Query param `pinned=true` trong `ListReviewsDto`, và thứ tự mặc định thêm một bậc:
  **ghim lên trước** → rồi mới tới `status → rating → reviewedAt`.
- Index: `@@index([orgId, pinnedAt(sort: Desc)])` nếu bộ lọc "chỉ xem ghim" được dùng nhiều.
- Frontend: nút ghim trên từng dòng + một filter "Đã ghim" cạnh các filter sẵn có.

**Bẫy cần tránh:** đừng gộp "ghim" vào `Review.status` (đang là `unanswered/answered/ignored`).
Ghim là **trạng thái vuông góc** với đã-trả-lời-hay-chưa; nhét chung sẽ mất thông tin.

### C2. Số bình luận thật của bài viết, gồm cả reply ⭐ nên làm — công M

Hiện tại giao diện hiện `reviewCount` = **số đã đồng bộ về ReviewRadar**. Chủ quán còn muốn
biết **tổng số bình luận thật trên bài viết** để đối chiếu.

Những gì đã kiểm chứng trong code:

- `FacebookProvider.fetchRecentReviews` gọi `/{post-id}/comments` với
  `fields=id,message,created_time,from{name}`.
- Graph API mặc định là **`filter=toplevel`** ⇒ **hiện chỉ đồng bộ bình luận gốc, KHÔNG
  lấy reply lồng bên trong**. Đây là điều chủ quán đang không biết.

Hai việc tách bạch, đừng làm lẫn:

**(a) Chỉ hiển thị tổng số** — rẻ, ít rủi ro:
thêm `summary=true` vào request comments ⇒ Graph trả `summary.total_count`. Lưu vào cột mới
`Connection.postCommentCount Int?`, cập nhật trong đúng bước backfill đã có. Giao diện hiện
"8/12 bình luận đã đồng bộ" — chủ quán thấy ngay là còn thiếu.

**(b) Đồng bộ luôn cả reply** (`filter=stream`) — ⚠️ **có bẫy nghiêm trọng**:

> Với `filter=stream`, **reply do chính Page đăng cũng là một comment** — bao gồm **chính
> câu trả lời mà ReviewRadar vừa đăng** ở F4. Nó sẽ quay lại hộp thư như một "đánh giá mới",
> AI lại soạn trả lời cho câu trả lời của chính mình. Vòng lặp tự sinh nội dung.

Bắt buộc nếu làm (b): lấy thêm `from{id}` và **bỏ qua mọi comment có `from.id === pageId`**.
Cần test hồi quy riêng cho đúng tình huống này. Cân nhắc thêm cột `parentExternalId` trên
`Review` để hiển thị dạng cây thay vì danh sách phẳng.

### C3. Hiện lý do kênh chết ra giao diện ⭐ rẻ nhất trong danh sách — công S

`Connection.lastErrorMsg` **đã có sẵn trong DB**, đã được làm sạch tiếng Việt cho người dùng
cuối, và đang được dùng trong cảnh báo gửi cho org. Chỉ là chưa trả ra API — comment trong
schema ghi rõ *"Khi FE làm UI thì mới thêm vào toPublic + CONTRACT-API.md"*.

Hiện tại chủ quán chỉ thấy "Cần kết nối lại" mà không biết vì mất quyền, Page bị xoá, hay
mạng chập chờn kéo dài — ba việc xử lý khác hẳn nhau.

Việc cần làm: thêm `lastErrorMsg` vào `toPublic()` + `ConnectionResponse` + contract, rồi
hiện dưới badge lỗi. **Kiểm lại một lần** rằng không có đường nào ghi raw error của
Graph/Google vào cột này trước khi phơi ra API.

### C4. Tìm kiếm toàn văn trong hộp thư — công M

Lọc theo kênh/sao/trạng thái/bài viết đã có, nhưng không tìm được "khách nào nhắc tới món
bún bò". Với quy mô MVP, `ILIKE '%từ khoá%'` trên `content` + `authorName` là đủ; khi dữ
liệu lớn thì chuyển sang index GIN trigram (`pg_trgm`) hoặc `tsvector`. Nhớ giữ tie-breaker
`id` để phân trang vẫn ổn định.

### C5. Webhook Facebook thay cho polling 15 phút — công L, giá trị cao

Hiện độ trễ tối đa 15 phút (`SYNC_CRON`), trừ khi bấm "Đồng bộ lại". Facebook Graph có
webhook cho field `feed` của Page ⇒ bình luận mới bắn về gần như tức thì.

Thuận lợi sẵn có: `FB_APP_SECRET` đã có trong env để verify chữ ký `X-Hub-Signature-256`;
hạ tầng queue đã có sẵn — webhook chỉ cần **enqueue đúng job `sync-connection` đang dùng**,
không phải viết đường xử lý mới.

Rủi ro phải xử lý: endpoint webhook **public, không có JWT** ⇒ bắt buộc verify chữ ký và
rate limit riêng; vẫn phải **giữ cron làm lưới an toàn** (webhook có thể rớt); Facebook yêu
cầu trả 200 nhanh, mọi việc nặng phải đẩy vào queue.

### C6. Mẫu câu trả lời nhanh — công S–M

Nhiều đánh giá 5 sao không có nội dung ⇒ câu trả lời gần như giống nhau, không đáng tốn
lượt AI (gói free chỉ có 30 lượt/tháng). Lưu vài mẫu theo org, chèn tên khách, đăng thẳng
không qua LLM. Tác động trực tiếp tới chi phí — có `AiUsage` để đo trước/sau.

### C7. Trả lời hàng loạt — công M

Chọn nhiều đánh giá 5 sao không nội dung → áp một mẫu (C6) → đăng loạt qua queue. Bắt buộc:
xem trước từng câu, làm theo lô có giới hạn, và **không** dùng cho đánh giá xấu (những cái
đó cần người thật đọc).

### C8. Nhắc "chưa trả lời sau X giờ" (SLA) — công S

Đã có cron, có queue, có `Review.status` và `reviewedAt`. Thêm một cron quét review
`unanswered` quá X giờ → gửi qua đúng `AlertsWorker` đang dùng. Rẻ vì tái sử dụng toàn bộ
hạ tầng cảnh báo.

### C9. Digest hàng ngày thay vì bắn từng cái — công S

Hiện mỗi review xấu là một thông báo. Quán đông khách sẽ bị spam. Thêm tuỳ chọn theo org:
`realtime` (như hiện tại) hoặc `daily` (gom một lần/ngày). Không đổi kiến trúc, chỉ thêm
cột cấu hình + một cron.

### C10. Phân loại chủ đề bằng AI — công M–L

Gắn nhãn mỗi đánh giá (món ăn / phục vụ / giá / không gian / giao hàng) để dashboard trả lời
được "tháng này khách phàn nàn gì nhiều nhất" — đây mới là thứ đổi được cách vận hành quán.

Cân nhắc chi phí: phân loại **mọi** review sẽ ăn quota. Hướng rẻ: chạy nền theo lô bằng model
rẻ nhất, tách khỏi quota soạn trả lời, và ghi vào `AiUsage` để theo dõi.

### C11. Mời thành viên / phân quyền — công M

`OrgMember.role` đã có `owner | manager` nhưng **chưa có giao diện mời thành viên**. Quán có
quản lý ca sẽ cần. Kèm theo: gán đánh giá cho một người xử lý.

### C12. Xuất CSV — công S

Xuất danh sách đánh giá theo bộ lọc hiện tại. Dùng lại đúng phần lọc/sắp xếp vừa làm ở
`ListReviewsDto`, chỉ đổi cách render đầu ra.

### C13. Chọn kênh tiếp theo bằng dữ liệu — công S

Bảng `ChannelInterest` đang thu phiếu "Quan tâm" cho Shopee/Zalo/TikTok mà **chưa ai đọc số
liệu đó**. Một truy vấn đếm là đủ để quyết định adapter tiếp theo viết cho kênh nào — thay
vì đoán.

---

## D. Thứ tự đề xuất

```
Đợt tới (rẻ, giá trị thấy ngay):   C3 → C1 → C2(a) → C8
Sau đó (giảm chi phí + giữ chân):  C6 → C9 → C4
Đầu tư lớn hơn:                    C5 (webhook) → C10 (phân loại) → C2(b)
Khi có khách thật:                 C11, B5 (audit log), B6 (thanh toán)
```

**Nguyên tắc chọn việc**: ưu tiên thứ dùng lại được hạ tầng đã có (queue, cảnh báo, adapter,
`AiUsage`) và không đụng tới những chỗ đã ghi rõ là *cố ý làm vậy* trong
[02](02-database-spec.md) và [04](04-requirements-and-status.md).
