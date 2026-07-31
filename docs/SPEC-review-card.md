# SPEC — Component "Review Card" (chuẩn)

> Tài liệu này định nghĩa **một component duy nhất** để hiển thị một đánh giá trong toàn app
> ReviewRadar: dùng lại y nguyên ở **Hộp thư** (list dày) và **Dashboard** (10 review mới nhất).
> Mục tiêu: khắc phục 3 lỗi P0 đã nêu trong [`REVIEW-UI-UX.md`](REVIEW-UI-UX.md) (dữ liệu khó
> hiểu, nhãn trống, mâu thuẫn) và tạo một "nguồn sự thật" duy nhất cho dev.

- **Đối tượng đọc:** FE dev (Next.js 14 App Router + TypeScript), designer.
- **Nguyên tắc vàng:** *Không bao giờ hiển thị dữ liệu thô của backend ra thẳng UI.* Mọi field
  đi qua một lớp "format" trước khi render (xem §7).
- **Khớp data model:** field tham chiếu đúng bảng `Review` / `Reply` trong `02-database-spec.md`.

---

## 1. Vấn đề đang khắc phục (vì sao cần chuẩn hoá)

| Triệu chứng trên UI hiện tại | Nguyên nhân gốc | Cách card chuẩn xử lý |
|---|---|---|
| Sao hiện "3 4" dính nhau | render số thô, không có icon sao | Luôn render **5 icon sao** + số phụ (§3.2) |
| "No rating" trần trụi | `rating = null` (comment Facebook) bị đối xử như lỗi | Hiển thị nhãn **"Bình luận"** thân thiện, không phải "No rating" (§3.2) |
| Tên khách = "ReviewRadar" | thiếu fallback khi `authorName = null` | Fallback rõ ràng: **"Khách ẩn danh"** + avatar chữ cái (§3.1) |
| Không phân biệt đã/chưa trả lời | thiếu trạng thái trực quan | **Viền trái màu + badge status** (§3.4) |
| Review xấu chìm nghỉm | không có nhấn mạnh | Card ≤2 sao có **dải cảnh báo đỏ nhạt** (§4.2) |

---

## 2. Cấu trúc (anatomy)

```
┌────────────────────────────────────────────────────────────────────┐
│▎ [AV]  Nguyễn Văn A            ⭐⭐⭐⭐☆  4,0     ● Chưa trả lời   [G]│  ← hàng 1: nhận diện
│▎       2 giờ trước · Google                                          │  ← hàng 2: metadata
│▎                                                                     │
│▎  "Quán ngon, phục vụ nhanh nhưng chỗ để xe hơi chật..."            │  ← thân review
│▎                                                                     │
│▎  ┌─ Bản trả lời (nếu có) ──────────────────────────────────────┐   │
│▎  │ 🤖 Nháp AI · chưa đăng                                        │   │  ← khối reply (tuỳ trạng thái)
│▎  │ "Cảm ơn anh A đã ghé quán..."                                │   │
│▎  └──────────────────────────────────────────────────────────────┘   │
│▎                                                                     │
│▎  [ ✨ Gợi ý trả lời bằng AI ]   [ Bỏ qua ]              5 giờ trôi qua│  ← hàng hành động
└────────────────────────────────────────────────────────────────────┘
 ↑ viền trái 3px = màu theo status
```

**Vùng chức năng (từ trên xuống):**
1. **Header** — avatar, tên tác giả, rating, badge status, logo kênh.
2. **Meta** — thời gian tương đối + tên kênh.
3. **Body** — nội dung review (clamp 3 dòng ở list, mở full khi click).
4. **Reply block** — chỉ hiện khi có `Reply`; đổi hình theo `reply.status`.
5. **Action bar** — nút chính theo trạng thái + nút phụ.

---

## 3. Đặc tả từng phần tử

### 3.1 Avatar + Tên tác giả
| Thuộc tính | Quy tắc |
|---|---|
| Avatar | Nếu có ảnh → dùng. Nếu không → **ô tròn 40px, chữ cái đầu tên**, màu nền sinh từ hash tên (ổn định). |
| Màu nền avatar fallback | 1 trong 6 màu pastel cố định (không random mỗi lần render). |
| Tên | `authorName` nếu có; **null → "Khách ẩn danh"** (chữ nghiêng, màu xám). |
| **Cấm** | Không bao giờ để lộ tên app/tên org vào chỗ tên khách. |

### 3.2 Rating (mấu chốt P0)
Đây là chỗ gây hiểu nhầm nhất hiện tại. Quy tắc **bắt buộc**:

| Trường hợp | Hiển thị |
|---|---|
| `rating` = 1..5 | **5 icon sao** (sao đầy/rỗng) + số `rating.toFixed(1)` bên phải, ví dụ `⭐⭐⭐⭐☆ 4,0`. Dùng dấu phẩy thập phân (VN). |
| `rating = null` (comment Facebook) | **KHÔNG hiện sao.** Hiện chip xám nhạt: **"💬 Bình luận"**. Tuyệt đối không hiện "No rating" / "0 sao" / "N/A". |
| rating ≤ 2 | Sao tô màu **đỏ/cam** thay vì vàng để phân biệt review xấu nhanh. |

> Lý do: sao null của Facebook là **hành vi cố ý** (`comment-as-review`), không phải thiếu dữ
> liệu. UI phải thể hiện đó là "bình luận" chứ không phải "đánh giá lỗi".

### 3.3 Kênh (channel badge)
- `google` → logo Google màu + chữ "Google".
- `facebook` → logo Facebook xanh + chữ "Facebook".
- Đặt góc phải header, kích thước nhỏ (icon 16px). Không để chiếm chú ý hơn rating.

### 3.4 Badge trạng thái (map đúng enum `Review.status`)
| `status` (BE) | Nhãn VN hiển thị | Màu | Viền trái card |
|---|---|---|---|
| `unanswered` | **Chưa trả lời** | Hổ phách (amber) | amber 3px |
| `answered` | **Đã trả lời** | Xanh lá (green) | green 3px |
| `ignored` | **Đã bỏ qua** | Xám (gray) | gray 3px |

- Badge dạng "chấm tròn + chữ" (● Chưa trả lời), không chỉ dùng màu (a11y).
- **Không** phát minh nhãn ngoài 3 enum này (BE chỉ có unanswered/answered/ignored, **không** phải pending/replied).

### 3.5 Body review
- Font 15px, line-height 1.6.
- Ở **list**: clamp 3 dòng, có nút "Xem thêm" nếu tràn.
- Ở **Dashboard**: clamp 2 dòng.
- Nội dung review là **dữ liệu không tin cậy** → luôn escape, không render HTML thô.

### 3.6 Khối Reply (map đúng enum `Reply.status`)
Chỉ hiện khi review có `Reply`. Hình dạng đổi theo `reply.status` + `reply.source`:

| `reply.status` | Header khối | Icon | Ý nghĩa cho chủ quán |
|---|---|---|---|
| `draft` | "Nháp — chưa đăng" | 📝 | Đang có bản nháp, cần bấm đăng |
| `posted` | "Đã đăng lên {kênh}" | ✅ | Xong xuôi |
| `copied` | "Đã sao chép — bạn tự dán giúp nhé" | 📋 | Nền tảng không cho đăng tự động (§4.3) |
| `failed` | "Đăng chưa được — thử lại" | ⚠️ | Có lỗi, cho nút thử lại |

- `reply.source = 'ai'` → thêm chip nhỏ **"🤖 AI"**; `manual` → **"✍️ Bạn viết"**.
- Nền khối reply khác nền card (xám rất nhạt) để tách thị giác.

---

## 4. Trạng thái & biến thể (states / variants)

### 4.1 Ma trận nút hành động theo trạng thái
Nút chính (primary) đổi theo tình huống — **chỉ một nút primary mỗi card**:

| Tình huống | Nút primary (nổi bật) | Nút phụ (ghost/text) |
|---|---|---|
| Chưa trả lời, chưa có nháp | **✨ Gợi ý trả lời bằng AI** | Trả lời tay · Bỏ qua |
| Có nháp AI (`draft`) | **Xem & đăng trả lời** | Sửa nháp · Bỏ qua |
| Đã đăng (`posted`) | *(không có primary)* | Xem trả lời (thu gọn) |
| `copied` | **Sao chép lại** | Đánh dấu đã đăng |
| `failed` | **Thử đăng lại** | Sửa nháp |
| `ignored` | **Khôi phục** | — |

> Nút "✨ Gợi ý trả lời bằng AI" là **hành động vàng** của sản phẩm → phải là nút đặc
> (filled) màu teal đậm, có icon ✨, KHÔNG dùng màu teal nhạt (đang bị nhầm là disabled — lỗi P1).

### 4.2 Biến thể "review xấu" (≤ 2 sao)
- Dải nền cảnh báo đỏ nhạt phía trên card + icon 🔴.
- Nếu `alertSent = true` → chip nhỏ "🔔 Đã gửi cảnh báo".
- Chỉ áp dụng khi `rating != null && rating <= 2` (Facebook rating null **không** tính — đúng logic F5).

### 4.3 Trạng thái loading / skeleton
- Khi đang gọi `POST /reviews/:id/draft`: nút primary chuyển spinner + chữ "Đang soạn…", disable cả card.
- Skeleton khi tải list: khối xám bo góc mô phỏng đúng layout (avatar tròn + 3 dòng).

### 4.4 Trạng thái rỗng liên quan (empty của list, không phải của card)
Card không tự lo empty state, nhưng list chứa nó phải có (khắc phục P0 "empty trần trụi"):
- Không có review nào: minh hoạ + "Chưa có đánh giá nào. Kết nối kênh để bắt đầu gom về." + CTA.
- Lọc ra rỗng: "Không có đánh giá khớp bộ lọc" + nút "Xoá lọc".

---

## 5. Kích thước, khoảng cách, responsive

| Token | Giá trị |
|---|---|
| Padding card | 16px (mobile) / 20px (desktop) |
| Bo góc | 12px |
| Khoảng cách giữa card | 12px |
| Viền trái status | 3px |
| Avatar | 40px |
| Icon sao | 18px |
| Icon kênh | 16px |
| Chiều rộng tối đa body | 640px (dễ đọc) |

**Responsive:**
- `< 640px`: rating xuống dòng dưới tên; action bar dàn ngang cuộn được; nút primary full-width.
- `≥ 640px`: layout như anatomy §2.

---

## 6. Accessibility (a11y)
- Card là `<article>` với `aria-label` = "Đánh giá của {tên}, {rating} sao, {status}".
- Trạng thái **không chỉ dựa vào màu** — luôn kèm chữ + icon.
- Nút có `aria-label` rõ ("Gợi ý trả lời bằng AI cho đánh giá của Nguyễn Văn A").
- Tương phản chữ/nền ≥ 4.5:1. Nút teal primary phải đủ đậm.
- Focus ring rõ khi tab bằng bàn phím.

---

## 7. Hợp đồng dữ liệu (props / TypeScript)

```ts
// Enum khớp 100% backend (02-database-spec.md)
type Channel = 'google' | 'facebook';
type ReviewStatus = 'unanswered' | 'answered' | 'ignored';
type ReplyStatus = 'draft' | 'posted' | 'failed' | 'copied';
type ReplySource = 'ai' | 'manual';

interface ReplyDTO {
  id: string;
  status: ReplyStatus;
  source: ReplySource;
  text: string;
}

interface ReviewDTO {
  id: string;
  channel: Channel;
  authorName: string | null;   // null → "Khách ẩn danh"
  rating: number | null;       // null → "Bình luận" (Facebook comment)
  content: string;             // dữ liệu KHÔNG tin cậy → escape
  status: ReviewStatus;
  reviewedAt: string;          // ISO → format "2 giờ trước"
  alertSent: boolean;
  reply?: ReplyDTO | null;
}

interface ReviewCardProps {
  review: ReviewDTO;
  variant?: 'list' | 'dashboard';   // dashboard = gọn hơn
  onDraft?: (id: string) => void;   // ✨ gợi ý AI
  onPost?: (id: string) => void;
  onIgnore?: (id: string) => void;
  onRestore?: (id: string) => void;
}
```

### Lớp format bắt buộc (helper thuần, dễ test)
```ts
// KHÔNG render field thô — luôn đi qua các hàm này
const displayName   = (r: ReviewDTO) => r.authorName ?? 'Khách ẩn danh';
const isComment     = (r: ReviewDTO) => r.rating == null;
const isBadReview   = (r: ReviewDTO) => r.rating != null && r.rating <= 2;
const ratingLabel   = (r: ReviewDTO) =>
  r.rating == null ? '💬 Bình luận' : r.rating.toFixed(1).replace('.', ',');

const STATUS_LABEL: Record<ReviewStatus, string> = {
  unanswered: 'Chưa trả lời',
  answered:   'Đã trả lời',
  ignored:    'Đã bỏ qua',
};
const REPLY_LABEL: Record<ReplyStatus, string> = {
  draft:  'Nháp — chưa đăng',
  posted: 'Đã đăng',
  failed: 'Đăng chưa được — thử lại',
  copied: 'Đã sao chép — bạn tự dán giúp nhé',
};
```

---

## 8. Danh sách kiểm tra khi implement (Definition of Done)

- [ ] Rating null hiển thị "💬 Bình luận", **không** "No rating".
- [ ] Tên null hiển thị "Khách ẩn danh", **không** dính tên app/org.
- [ ] Rating có sao vẽ đủ 5 icon + số thập phân dấu phẩy.
- [ ] Badge status chỉ dùng đúng 3 enum unanswered/answered/ignored.
- [ ] Khối reply đổi đúng theo 4 trạng thái draft/posted/failed/copied.
- [ ] Chỉ **một** nút primary mỗi card; nút AI màu teal đậm (không nhạt như disabled).
- [ ] Review ≤2 sao có dải cảnh báo; Facebook (null) không tính là xấu.
- [ ] Có skeleton + trạng thái "Đang soạn…" khi gọi draft.
- [ ] `<article>` + aria-label + tương phản ≥ 4.5:1.
- [ ] Dùng chung y hệt ở Hộp thư và Dashboard (chỉ khác `variant`).

---

## 9. Xem trực quan
Hai file mockup HTML đi kèm đã render card chuẩn này trong ngữ cảnh thật:
- `mockup-hop-thu.html` — Hộp thư (list + bộ lọc + panel trả lời).
- `mockup-dashboard.html` — Dashboard (thẻ số liệu + 10 review mới nhất dùng cùng card).

Mở bằng trình duyệt để xem tất cả biến thể card (có sao / null / xấu / đã trả lời / copied).
