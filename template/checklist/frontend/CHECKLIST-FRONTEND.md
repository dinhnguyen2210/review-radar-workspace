# ✅ CHECKLIST RÀ LỖI — FRONTEND (ReviewRadar)

> Tách từ `CHECKLIST-AUDIT.md` gốc — giữ nguyên số mục để tham chiếu chéo không đổi.
> Phạm vi: repo `review-radar-frontend/` (Next.js App Router + TailwindCSS + React Query).
> Quy ước đánh dấu & mức độ: xem `../CHECKLIST-AUDIT.md`.

---

## 2. 🎨 FRONTEND — Next.js (App Router)

### 2.1 Kiến trúc App Router
- [ ] 🟠 Phân biệt rõ **Server Component** vs **Client Component**; chỉ thêm `"use client"` khi thật cần (dùng hook/state/event) — *xem `src/app/`*
- [ ] 🔴 **Không** để `"use client"` ở `layout.tsx` gốc nếu không cần — kéo cả cây thành client, mất lợi ích SSR
- [ ] 🟠 Route group `(auth)` / `(dashboard)` có `layout.tsx` riêng đúng mục đích — *xem `src/app/(auth)`, `src/app/(dashboard)`*
- [ ] 🟠 Trang cần bảo vệ có kiểm tra đăng nhập (redirect nếu chưa auth), không render lộ dữ liệu rồi mới đá ra
- [ ] 🟡 Có `loading.tsx` / `error.tsx` cho các route chính để UX mượt khi tải/lỗi

### 2.2 Gọi API & State
- [ ] 🔴 **Base URL API đọc từ env** (`NEXT_PUBLIC_API_URL`), không hardcode `localhost` — *xem `src/lib/api/`, `.env.local.example`*
- [ ] 🟠 API client tập trung một chỗ (interceptor gắn token, xử lý 401 → logout/refresh) thay vì `fetch` rải rác — *xem `src/lib/api/`*
- [ ] 🟠 React Query (`query-provider.tsx`) cấu hình `staleTime`, `retry` hợp lý; không refetch vô tội vạ
- [ ] 🟠 Query key đặt nhất quán và **invalidate đúng** sau mutation (duyệt/đăng reply → refresh danh sách review)
- [ ] 🟡 Có xử lý optimistic update hoặc loading state cho hành động đăng reply

### 2.3 Auth phía client
- [ ] 🔴 Token lưu **an toàn**: ưu tiên **httpOnly cookie**. Nếu buộc dùng `localStorage`, phải ý thức rủi ro XSS — *xem `src/lib/auth.ts`, `src/hooks/use-auth.ts`*. **Ghi chú dự án:** ReviewRadar đã chốt dùng Bearer + localStorage (FE/BE khác domain) — khi review, soi biện pháp giảm rủi ro XSS đi kèm thay vì báo blocker.
- [ ] 🟠 Không log token ra console; không nhét token vào URL
- [ ] 🟠 Xử lý hết hạn token: bắt 401 toàn cục → điều hướng về đăng nhập, xoá state cũ
- [ ] 🟡 Callback OAuth (`src/app/auth/`) xử lý cả nhánh lỗi (user từ chối cấp quyền), không chỉ nhánh thành công

### 2.4 UI / UX / Accessibility
- [ ] 🟠 Có xử lý 3 trạng thái: **loading / empty / error** cho danh sách review, kênh, dashboard
- [ ] 🟠 Nút thao tác nguy hiểm (ngắt kết nối kênh, huỷ gói) có xác nhận trước
- [ ] 🟡 Ảnh dùng `next/image`; icon/nút có `aria-label`; form input có `<label>` liên kết
- [ ] 🟡 Responsive tốt trên mobile (sidebar: Tổng quan / Đánh giá / Kết nối / Gói & hạn mức / Cài đặt)
- [ ] 🟡 Không có warning `key` khi render list; không mutate state trực tiếp

### 2.5 Type & Contract khớp Backend
- [ ] 🔴 Kiểu dữ liệu ở `src/types/index.ts` **khớp** response backend (theo `CONTRACT-API.md`) — lệch type là nguồn bug số 1
- [ ] 🟠 Không dùng `any` cho response API; enum/union khớp backend
- [ ] 🟠 CI `type-drift-check.yml` chạy được và không bị bỏ qua — *xem `.github/workflows/`*

---

## 4.2 ⚡ PERFORMANCE — Frontend

- [ ] 🟠 React Query `staleTime` hợp lý để tránh refetch thừa; dùng `keepPreviousData` khi phân trang
- [ ] 🟠 Import nặng (chart, editor) dùng `dynamic()` / lazy load
- [ ] 🟡 `next/image` cho ảnh; tránh re-render lớn do context đặt sai chỗ
- [ ] 🟡 Bundle không kéo lib server-only vào client; kiểm tra kích thước bundle route dashboard

---

## 11 (phần i18n & a11y)

- [ ] 🟡 Chuỗi UI tập trung, dễ dịch; hiện dùng tiếng Việt (sidebar: Tổng quan/Đánh giá/Kết nối/Gói & hạn mức/Cài đặt)
- [ ] 🟡 Định dạng ngày/giờ, số nhất quán theo locale
- [ ] 🟡 Tương phản màu đạt WCAG AA; thao tác được bằng bàn phím; focus state rõ ràng

---

## 12. 🖼️ UI / GUI — Giao diện người dùng

> Rà soát **chất lượng giao diện** ReviewRadar dựa trên layout thật: sidebar trái (logo teal + 5 mục **Tổng quan / Đánh giá / Kết nối / Gói & hạn mức / Cài đặt**) và vùng nội dung bên phải.
> *Xem ở đâu:* `frontend/src/app/(dashboard)/**`, `frontend/src/components/**`, `frontend/src/app/globals.css` (hoặc `tailwind.config.ts`).

### 12.1 Layout & Cấu trúc trang
- [ ] 🟠 Layout dashboard tách bằng route group (`(dashboard)/layout.tsx`) — sidebar + header render 1 lần, không lặp ở mỗi page — *xem `app/(dashboard)/layout.tsx`*
- [ ] 🟠 Vùng nội dung có `max-width` + padding nhất quán giữa các trang (không trang rộng trang hẹp)
- [ ] 🟡 Header/topbar cố định (sticky) khi cuộn dài; sidebar cuộn độc lập với nội dung
- [ ] 🟡 Khoảng cách (spacing scale) dùng token thống nhất (4/8/12/16px…), không hardcode lẻ tẻ

### 12.2 Sidebar & Điều hướng
- [ ] 🔴 Mục đang active tô đúng trạng thái (nền teal nhạt + chữ đậm, có dot bên phải như thiết kế) dựa trên `usePathname()`, không hardcode — *xem `components/Sidebar.tsx`*
- [ ] 🟠 Mỗi item sidebar là `<a>`/`<Link>` thật (điều hướng được, mở tab mới được), không phải `<div onClick>`
- [ ] 🟠 Icon có `aria-hidden`; item có nhãn text rõ ràng cho screen reader
- [ ] 🟠 Dot "có thông báo" ở mục **Kết nối** phản ánh state thật (kênh lỗi/hết hạn token), không phải chấm tĩnh trang trí
- [ ] 🟡 Sidebar collapse được trên màn nhỏ (hamburger) hoặc ẩn hợp lý ở mobile
- [ ] 🟡 Trạng thái active giữ đúng khi refresh trang (không nhảy về Tổng quan)

### 12.3 Responsive
- [ ] 🟠 Kiểm tra 3 breakpoint: mobile (~375px), tablet (~768px), desktop (~1280px) — không vỡ layout, không tràn ngang
- [ ] 🟠 Bảng danh sách review có xử lý mobile (scroll ngang hoặc chuyển card), không cắt mất cột
- [ ] 🟡 Font-size & touch target ≥ 44px trên mobile; nút không sát mép
- [ ] 🟡 Ảnh/avatar dùng `next/image` với `sizes` phù hợp, không tải ảnh to trên mobile

### 12.4 Trạng thái dữ liệu (Loading / Empty / Error)
- [ ] 🔴 Mọi màn gọi API đều có **3 trạng thái**: loading (skeleton/spinner), empty (chưa có dữ liệu), error (thông báo + nút thử lại) — *xem các page dùng React Query*
- [ ] 🟠 Empty state có hướng dẫn hành động (vd: "Chưa kết nối kênh nào → Kết nối ngay") thay vì màn trắng
- [ ] 🟠 Error state hiển thị message thân thiện, **không** lộ stack trace/response thô
- [ ] 🟠 Skeleton khớp bố cục thật (đúng số dòng/cột) để tránh layout shift khi data về
- [ ] 🟡 Nút đang submit có trạng thái `disabled` + loading, chặn double-click

### 12.5 Form & Nhập liệu
- [ ] 🔴 Lỗi validate hiển thị **cạnh field** (không chỉ toast), gắn `aria-describedby` với message lỗi
- [ ] 🟠 Field bắt buộc có dấu hiệu rõ; nhãn `<label htmlFor>` gắn đúng input
- [ ] 🟠 Thông báo lỗi từ backend (4xx/422) map về đúng field, không nuốt lỗi
- [ ] 🟡 Input có `autoComplete`, `inputMode`, `type` đúng (email/password/number)
- [ ] 🟡 Ngăn mất dữ liệu khi lỡ rời trang form đang nhập dở (confirm/beforeunload nếu cần)

### 12.6 Feedback & Toast
- [ ] 🟠 Thao tác thành công/thất bại (kết nối kênh, tạo reply, đổi gói) đều có toast/thông báo rõ ràng
- [ ] 🟠 Toast tự đóng, không chồng vô hạn; lỗi nghiêm trọng thì giữ lại cho người dùng đọc
- [ ] 🟡 Hành động phá huỷ (xoá kênh, huỷ gói) có dialog xác nhận, không xoá ngay lập tức

### 12.7 Nhất quán thị giác (Design System)
- [ ] 🟠 Màu chủ đạo teal/xanh ngọc định nghĩa 1 chỗ (CSS var/Tailwind theme), không rải hex khắp nơi — *xem `tailwind.config.ts` / `globals.css`*
- [ ] 🟠 Button/Input/Card/Badge dùng component tái sử dụng chung, không copy style mỗi trang
- [ ] 🟡 Bo góc, đổ bóng, weight chữ nhất quán toàn app (giống phong cách sidebar mềm mại trong thiết kế)
- [ ] 🟡 Trạng thái review (mới/đã trả lời/nháp AI) dùng badge màu quy ước thống nhất

### 12.8 Accessibility (a11y)
- [ ] 🔴 Điều hướng bằng bàn phím được toàn bộ (Tab/Enter/Esc), **focus ring rõ ràng**, không `outline:none` mà không thay thế
- [ ] 🟠 Tương phản màu đạt WCAG AA (chữ teal trên nền trắng, chữ xám nhạt phải đủ đậm)
- [ ] 🟠 Ảnh/icon chức năng có `alt`/`aria-label`; icon trang trí `aria-hidden`
- [ ] 🟠 Dialog/menu bẫy focus (focus trap) và trả focus về nút mở khi đóng
- [ ] 🟡 Có landmark (`<nav>`, `<main>`, `<header>`) để screen reader nhảy vùng nhanh
