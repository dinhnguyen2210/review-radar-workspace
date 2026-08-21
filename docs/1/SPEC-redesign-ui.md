# SPEC — Re-design UI (thoát khỏi "giống AI làm")

> Lập 2026-08-21 sau khi soi 13 màn export (`npm run export:screens`). Mục tiêu: nâng UI từ
> "template shadcn/Tailwind mặc định" lên một hệ thiết kế **có chủ đích, có cá tính**, giữ nguyên
> chức năng + i18n + ràng buộc dữ liệu đã chốt. **Chọn 1 trong 3 hướng ở canvas Claude Design trước**,
> rồi mới áp cho từng màn theo spec dưới.

## 1. Vì sao hiện tại "giống AI làm" (chẩn đoán cụ thể)

Soi Dashboard/Reviews/Login/Connections thấy đúng các "AI-slop tropes" mà rule design-quality liệt kê:

1. **4 thẻ KPI giống hệt nhau** xếp một hàng — "dashboard-by-numbers", không phân cấp cái nào quan trọng.
2. **Mọi card cùng một khuôn**: cùng `rounded-lg`, cùng `shadow-soft`, cùng padding → không có nhịp, không có lớp.
3. **Teal-trên-trắng an toàn**, tương phản thấp, teal dùng trang trí chứ chưa dùng ngữ nghĩa.
4. **Không phân cấp bằng kích cỡ** — tiêu đề, nhãn, số liệu chênh nhau ít; mắt không biết nhìn đâu trước.
5. **Font phổ thông** (Sora + Inter Tight — Inter nằm trong danh sách "overused" của chính rule).
6. **Phẳng, không chiều sâu/atmosphere** — nền trắng trơn, không lớp phủ, không texture, không điểm nhấn biên tập.

→ Không phải lỗi code; là thiếu **một quyết định thẩm mỹ dứt khoát**. Đó là việc của đợt này.

## 2. Ba hướng đưa lên canvas (chọn 1)

Mỗi hướng đổi **font + tông màu + triết lý layout + cách xử lý card/phân cấp**. Xem trực quan ở canvas
(link đính kèm khi bàn giao). Tóm tắt trục khác biệt:

| Hướng | Trục | Font | Màu | Layout/card | Cảm giác |
|-------|------|------|-----|-------------|----------|
| **A — Editorial ấm** | Biên tập, giấy ấm | Newsreader (serif) + Be Vietnam Pro | Nền giấy `#FAF8F4`, teal phụ, cam đất nhấn | Bỏ hộp → dùng đường kẻ mảnh + phân cấp cỡ lớn; 1 metric "anh hùng" | Sản phẩm được chăm chút, có gu |
| **B — Focused calm** | Product-grade, gọn tĩnh | Hanken Grotesk + IBM Plex Mono (số) | Slate gần đơn sắc, 1 accent kiềm chế, hỗ trợ dark | Viền mảnh thay đổ bóng, metric bar nén, dày mà tĩnh | Kiểu Linear/Vercel, tập trung |
| **C — Bold brand** | Thương hiệu tự tin | Epilogue (đậm) + Be Vietnam Pro | Teal làm màu khối lớn, amber nhấn sắc | Bento — card to nhỏ khác nhau, phá lưới, số cỡ đại | Ấn tượng, dễ nhớ, "của riêng" |

**Nguyên tắc chung dù chọn hướng nào** (rule design-quality — mỗi màn đạt ≥4):
phân cấp bằng tương phản cỡ · nhịp spacing có chủ đích (không padding đều tăm tắp) · lớp/chiều sâu ·
typography có cá tính · màu dùng ngữ nghĩa · trạng thái hover/focus/active có thiết kế ·
đôi chỗ phá lưới kiểu bento · data-viz là một phần hệ thiết kế.

## 3. Ràng buộc PHẢI giữ khi re-design (đừng để đẹp mà sai)

- **i18n song ngữ**: mọi chuỗi mới vào **cả** `vi.json` + `en.json`. Font phải hỗ trợ **tiếng Việt**
  (dấu) — đã chọn các face có VN subset.
- **Dữ liệu**: `rating null` = nhãn "Bình luận" (không ép sao); review ≤2★ mới "xấu"; trạng thái chỉ
  `unanswered/answered/ignored`; reply `draft/posted/failed/copied`. (docs 06 mục F.3)
- **Facebook = post URL**, không phải trang. Google Business dùng **logo Google thật** (`GoogleIcon`).
- **Không lặp thông tin** (kim tự tháp đợt E): card Dashboard là bản gọn của Hộp thư, không lặp y nguyên.
- **A11y AA**: chữ phụ ≥4.5:1; giữ `--muted-foreground` đủ tương phản kể cả trên nền tinted.
- **Chỉ đổi lớp trình bày** — không đụng logic React Query/API/route. Đổi tokens + component UI + layout.

## 4. Spec theo từng màn

Thứ tự ưu tiên = tác động thị giác × tần suất dùng.

### 4.1. Dashboard `/` (Tổng quan) — ƯU TIÊN 1 (bộ mặt)
- **Vấn đề**: 4 KPI đồng hạng; recent reviews + phân bố + hạn mức + chart rời rạc, đều một khuôn.
- **Re-design**: 1 **metric anh hùng** ("Chưa trả lời = 3" — việc cần làm ngay) to hẳn, có CTA; 3 KPI
  còn lại thu nhỏ thành dải phụ. Gom "Sức khoẻ kênh" + "Hạn mức AI" thành cụm phụ bên phải. Chart xu
  hướng thành khối rộng dưới cùng, tô màu theo hệ (data-viz). Dùng phân cấp cỡ + đường kẻ/nền tint thay
  vì 6 hộp giống nhau. Banner cảnh báo "ngừng đồng bộ" giữ nổi nhưng hợp tông hướng đã chọn.

### 4.2. Reviews `/reviews` (Hộp thư) — ƯU TIÊN 1 (màn dùng nhiều nhất)
- **Vấn đề**: master-detail ổn về chức năng nhưng thẻ review đều đều, panel trả lời hơi trơn.
- **Re-design**: giữ master-detail (chủ dự án đã chốt không đổi cấu trúc). Nâng **ReviewCard**: phân cấp
  tên/sao/nhãn rõ hơn, trạng thái "Chưa trả lời/Đã trả lời/Bình luận" thành chip có ngữ nghĩa màu; review
  xấu (≤2★) có dấu hiệu thị giác riêng. Panel trả lời: nút "Gợi ý bằng AI" là primary theo ngữ cảnh, khu
  soạn thảo có chiều sâu hơn. Bộ lọc/segmented control gọn theo hướng.

### 4.3. Connections `/connections` (Kết nối) — ƯU TIÊN 2
- **Re-design**: mỗi kênh là một "channel card" có trạng thái rõ (đã nối/ngừng/cần nối lại) + logo thật
  (Google/Facebook). Ô dán **post URL** Facebook có hint mạnh (numeric permalink / `{pageId}_{postId}`,
  không nhận `pfbid`). Empty state có hướng dẫn 1-2-3.

### 4.4. Settings `/settings` — ƯU TIÊN 2
- **Re-design**: nhóm card theo chủ đề (Hồ sơ/Thành viên/Tông giọng/Cảnh báo/Mẫu trả lời/Đổi mật khẩu);
  field email khoá giữ nền muted + icon 🔒 (đã có). Áp typography + spacing hướng đã chọn.

### 4.5. Billing `/billing` (Gói & hạn mức) — ƯU TIÊN 3
- **Re-design**: bảng gói `free/pro/business` (BillingPlan — KHÔNG trộn OrgPlan) có phân cấp gói nổi bật;
  thanh hạn mức AI đồng bộ với widget ở Dashboard.

### 4.6. Auth `/login` `/register` — ƯU TIÊN 2 (ấn tượng đầu)
- **Re-design**: panel trái (brand) theo hướng đã chọn — thay 3 icon mờ bằng bố cục có cá tính; thẻ proof
  (#13) điền số thật. Nút Google outline vs email primary giữ phân cấp. Đã có mockup panel ở canvas brand-assets.

### 4.7. Guide/FAQ `/guide` `/faq` (landscape) — ƯU TIÊN 3
- **Re-design nhẹ**: đã nhúng screenshot thật (#15). Áp typography hướng đã chọn cho hero + Section; mục
  lục và accordion giữ nguyên cơ chế.

### 4.8. Legal `/privacy` `/terms` `/data-deletion` — ƯU TIÊN 4
- **Giữ tĩnh, luôn mở** (compliance cho Facebook/Google review). Chỉ áp typography/spacing, không đổi cấu trúc.

### 4.9. Empty states + App shell — xuyên suốt
- Empty state có minh hoạ + 1 hành động rõ (không để trống trơn). App shell (sidebar/header) theo hướng đã chọn.

## 5. Cách triển khai sau khi chốt hướng (thứ tự)
1. **Design tokens trước** (`globals.css`): đổi bảng màu (light + dark), thang chữ, radius, shadow, spacing
   theo hướng đã chọn — đây là đòn bẩy đổi cả app một lần.
2. **Font**: nạp face đã chọn (next/font hoặc `<link>` Google Fonts), cập nhật `--font-display`/`--font-body`.
3. **Component nền** (Card, Button, Badge/chip, StatTile, Segmented, Note) — sửa ở gốc để lan toả.
4. Áp lần lượt theo ưu tiên 1→4; mỗi màn kiểm `tsc` + `lint` + soi lại bằng `export:screens`.
5. Data-viz (chart Dashboard) theo skill dataviz: màu series là hex literal, hệ nhất quán light/dark.

> Canvas 3 hướng (Claude Design) là nơi chốt thẩm mỹ trực quan trước bước 1. Sau khi bạn chọn A/B/C,
> hướng thắng được dựng đầy đủ vào màn chủ đạo rồi mới nhân ra toàn bộ.
