# SPEC — Ảnh/asset còn thiếu (ReviewRadar frontend)

> Nguồn: rà soát repo `review-radar-frontend` ngày 2026-08-21. `public/` **hiện chưa tồn tại** —
> mọi asset dưới đây phải tạo thư mục `review-radar-frontend/public/` rồi đặt vào đúng path.
>
> **Brand token (lấy từ `src/app/globals.css` + `layout.tsx`) — bắt buộc gen đúng:**
> - Primary (teal): `hsl(173 80% 28%)` ≈ `#0D9488` (teal-600). Dark variant `#2DD4BF`.
> - Primary foreground: trắng `#FFFFFF`.
> - Accent (amber, dùng nhấn nhẹ): `hsl(38 92% 50%)` ≈ `#F59E0B`.
> - Nền sáng: `#F5F9FB` (hsl 210 40% 98.5%). Chữ đậm: `#0F1B2D` (hsl 222 47% 11%).
> - Font hiển thị: **Sora** (700). Font thân: **Inter Tight**.
> - Logo hiện tại: **icon Radar của lucide** (vòng radar đồng tâm + tia quét) trên nền teal bo góc.
>   Giữ đúng ẩn dụ "radar quét review" — KHÔNG đổi sang chuông/ngôi sao/bong bóng chat.

---

## 1. `public/favicon.svg` — 🔴 BẮT BUỘC (đang gãy)

- **Path:** `public/favicon.svg`
- **Định dạng:** SVG vuông, viewBox `0 0 32 32`, không phụ thuộc font ngoài.
- **Kích thước hiển thị:** nét phải đọc được ở 16×16px.
- **Nội dung:** biểu tượng radar đơn giản hoá — nền bo góc `rounded-[7px]` màu teal `#0D9488`,
  bên trong là glyph radar trắng: 2–3 cung tròn đồng tâm + 1 tia quét chéo, stroke ~2px.
  Không chữ, không gradient phức tạp (để render sắc nét ở size nhỏ).
- **Prompt gen (nếu dùng AI):**
  > "Minimal app favicon, 32×32, rounded-square teal (#0D9488) background, white radar sweep
  > glyph (concentric arcs + one diagonal sweep line), flat, no text, crisp at 16px, SVG style."
- **Ghi chú:** nếu tự vẽ tay còn nhanh hơn — đây là SVG ~15 dòng. Sau khi thêm, `icons` trong
  `layout.tsx:34` sẽ hết trỏ vào file rỗng.

## 2. `public/og-image.png` — 🔴 BẮT BUỘC (social preview)

- **Path:** `public/og-image.png` — rồi bổ sung vào `metadata.openGraph.images` trong `layout.tsx`
  (`images: [{ url: "/og-image.png", width: 1200, height: 630 }]`) và `twitter.card = "summary_large_image"`.
- **Kích thước:** **1200×630px**, PNG (hoặc JPG < 300KB).
- **Bố cục:** nền sáng `#F5F9FB` có lưới mờ + 2 vệt radial teal/amber rất nhạt (giống hero hiện tại).
  Bên trái: logo Radar + wordmark **"ReviewRadar"** (Sora 700), dưới là dòng
  *"Một hộp thư cho mọi đánh giá Google & Facebook"*. Bên phải: ảnh mock hộp thư/thẻ review gọn
  (1–2 review card có sao + nút "Gợi ý bằng AI"). Tông teal chủ đạo, amber chỉ để nhấn 1 điểm.
- **Chữ trên ảnh:** tiếng Việt, tối đa ~8 từ ở tiêu đề để đọc được khi thu nhỏ.
- **Prompt gen:**
  > "Open Graph banner 1200x630 for a SaaS called ReviewRadar. Light background #F5F9FB with subtle
  > grid and faint teal/amber radial glows. Left: teal radar logo + 'ReviewRadar' wordmark in a
  > geometric sans, tagline underneath. Right: a clean product mockup of a review inbox card with
  > star rating and an 'AI reply' button. Teal (#0D9488) primary, amber (#F59E0B) single accent,
  > modern, flat, generous whitespace, no lorem ipsum."

## 3. Icon PWA/Apple — 🟡 NÊN

- **Paths + size:**
  - `public/apple-touch-icon.png` — **180×180**, nền teal đặc (không trong suốt), glyph radar trắng, viền an toàn ~20px.
  - `public/icon-192.png` — **192×192**.
  - `public/icon-512.png` — **512×512** (maskable: chừa safe-zone 10% mỗi cạnh).
  - (tuỳ chọn) `public/manifest.webmanifest` khai báo 2 icon trên + `theme_color: "#0D9488"`.
- **Nội dung:** cùng glyph radar ở mục 1 nhưng bản raster nền đặc.
- **Prompt gen:** như favicon nhưng "solid teal background, centered white radar glyph, 512x512, maskable safe-zone".

## 4. Ảnh minh hoạ Hướng dẫn / FAQ (#15) — 🟡 NÊN

- **Vị trí dùng:** `src/app/(landscape)/guide/guide-content.tsx` và `faq/faq-content.tsx`
  (hiện thuần chữ). Đặt file ở `public/guide/`.
- **Bộ ảnh đề xuất (screenshot sản phẩm, KHÔNG phải minh hoạ AI bịa):**
  1. `public/guide/connect-google.png` — bước nối kênh Google (màn Connections).
  2. `public/guide/connect-facebook.png` — dán **post URL** Facebook (nhấn: là URL bài đăng, không phải trang).
  3. `public/guide/inbox-reply.png` — hộp thư + panel trả lời có nút "Gợi ý bằng AI".
  4. `public/guide/alert-settings.png` — bật cảnh báo review xấu.
- **Cách tạo (khuyến nghị):** dùng sẵn `npm run export:screens` (đã có) để chụp màn thật, crop 16:10,
  bo góc `rounded-xl`, thêm khung viền `#E2E8F0`. **Nên chụp thật thay vì gen** để khớp UI hiện tại
  và không lệch khi UI đổi.
- **Kích thước:** rộng ~1280px, PNG; cùng tỉ lệ để layout đều.
- ⚠️ Ràng buộc nội dung (docs 06 mục F.3): Facebook nhận **post URL**; rating `null` = "Bình luận",
  không phải thiếu sao — ảnh minh hoạ không được vẽ sai hai điểm này.

## 5. Mockup "proof" panel trái Login (#13) — ⚪ TUỲ CHỌN

- **Vị trí:** `src/app/(auth)/layout.tsx` — panel teal bên trái (hiện là 3 icon + text).
- **Ý tưởng:** thay/độn thêm 1 ảnh mock nhỏ "hộp thư gom review" hoặc số liệu proof
  (vd "Trả lời nhanh hơn 3×"). **Chỉ làm khi có số/asset thật** — docs 06 ghi rõ "không bịa số".
- **Nếu làm:** `public/auth/inbox-mock.png`, nền trong suốt hoặc teal, ~720px rộng, phong cách phẳng
  đồng bộ OG image. Ưu tiên tái dùng crop từ `export:screens`.

---

## Thứ tự làm gợi ý
1. **favicon.svg** (đang gãy — sửa ngay, rẻ nhất).
2. **og-image.png** + cập nhật `openGraph.images` (ảnh hưởng mọi lượt share).
3. Icon PWA/Apple.
4. Screenshot Hướng dẫn/FAQ qua `export:screens`.
5. (Sau) mockup login khi có số liệu thật.

## Sau khi có ảnh — việc code kèm theo
- Tạo thư mục `review-radar-frontend/public/`, đặt file đúng path.
- `layout.tsx`: thêm `openGraph.images`, `twitter`, và `apple` vào `metadata.icons`.
- Kiểm tra `npm run build` không cảnh báo asset thiếu; soi lại bằng `npm run export:screens`.
- Commit trong repo `review-radar-frontend` trước, rồi cập nhật pointer ở root (quy tắc submodule).
