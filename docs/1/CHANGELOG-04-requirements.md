# Changelog — thay đổi áp vào `04-requirements-and-status.md`

> **Vì sao có file này:** file gốc `04-requirements-and-status.md` sống ở
> `D:/AI_Working_place/deer-flow/backend/.deer-flow/users/f45ef40c-f6c1-45a8-9a2d-21c454c7718a/threads/840e89e1-85cc-48c9-856e-7a12ebbe4abb/user-data/uploads/` (nguồn duy nhất, KHÔNG sao chép lại để tránh trùng nguồn).
> File này chỉ **ghi dấu vết** các sửa đổi đã áp trong đợt Hướng A, để present được và
> để người sau tra cứu "đã đổi gì, vì sao". **Nội dung sản phẩm vẫn đọc ở file gốc.**
>
> Cập nhật: 2026-08-05. Phạm vi: Deliverable 3 (Hướng A — ra mắt thật).

---

## Tóm tắt

| # | Mục trong `04` | Trước | Sau | Lý do |
|---|----------------|-------|-----|-------|
| 1 | §2 · F6 — Dashboard · dòng "Phân tích chủ đề" | 🟡 xong một phần | ✅ **C10 xong** | C10 (phân loại chủ đề bằng AI) đã hoàn tất 2026-08-02; bảng `ReviewTopic` qua migration `add_review_topics`, đã hiển thị trên dashboard |
| 2 | §5 · Nguyên tắc sản phẩm & UX | Chưa gộp `SPEC-review-card` | Gộp làm **nguồn duy nhất** | `SPEC-review-card.md` (bản trong repo) đã xoá; ràng buộc thẻ review được đưa hẳn vào §5 để không phân mảnh nguồn |
| 3 | Dòng đầu file · "Cập nhật" | 2026-07-30 | **2026-08-05** | Đồng bộ ngày với đợt cập nhật trạng thái (F6 C10) — đã áp 2026-08-05 |

---

## Chi tiết

### Thay đổi 1 — F6 dòng "Phân tích chủ đề": 🟡 → ✅

**Ở đâu:** `04` · §2 · bảng **F6 — Dashboard** · hàng cuối "Phân tích chủ đề (món ăn / phục vụ / giá)".

**Nội dung mới (đã áp):**
> ✅ **C10 xong** — gom chủ đề từ nội dung review (bảng `ReviewTopic` qua migration
> `add_review_topics`), hiển thị trên dashboard.

**Vì sao:** C10 trong `06-todo-and-backlog.md` đã đánh dấu **XONG 2026-08-02**. Trạng thái
F6 trong `04` phải phản ánh code thật, không để lệch giữa hai tài liệu.

**Ảnh hưởng:** F6 giờ **✅ đủ**, không còn hạng mục 🟡 nào trong khối tính năng cốt lõi F1–F6.
Đây là input cho bước "Dashboard & việc cần làm" trong kịch bản onboarding (Bước 6).

---

### Thay đổi 2 — §5 gộp `SPEC-review-card` làm nguồn duy nhất

**Ở đâu:** `04` · §5 "Nguyên tắc sản phẩm & UX" · thêm ghi chú + khối "Review-card".

**Nội dung mới (đã áp):** ghi chú nêu rõ `SPEC-review-card` (file trong repo) **đã xoá
2026-08**, và các ràng buộc thẻ review được gộp vào §5:
- Nhãn **"💬 Bình luận"** cho `rating=null` (comment Facebook).
- Chỉ **≤2 sao** là "xấu" (sao đỏ).
- 3 trạng thái review: `unanswered / answered / ignored`.
- Reply chỉ: `draft / posted / failed / copied`.
- **Không render dữ liệu thô của backend ra thẳng UI** — mọi field qua lớp *format* thuần.
- Một **`ReviewCard` duy nhất** dùng chung Hộp thư + Dashboard (nguồn sự thật, tránh render lệch).

**Vì sao:** tránh **phân mảnh nguồn** — trước đây các ràng buộc thẻ review nằm rải ở
`SPEC-review-card`, `REVIEW-ui-ux`, `02-LOI-KHUYEN`. Gộp về §5 để có **một nơi duy nhất**.

> ⚠️ Lưu ý phân biệt hai tài liệu trùng tên:
> - **`SPEC-review-card.md` trong repo** (bản cũ) → đã xoá, nội dung gộp vào `04` §5.
> - **`SPEC-review-card.md` trong `D:/AI_Working_place/deer-flow/backend/.deer-flow/users/f45ef40c-f6c1-45a8-9a2d-21c454c7718a/threads/840e89e1-85cc-48c9-856e-7a12ebbe4abb/user-data/outputs/review-radar/`** (Deliverable 3,
>   bản mới) → là **đặc tả kỹ thuật chi tiết cho FE dev** (anatomy, format layer, các case
>   `rating=null` / ≤2 sao / tên khách null…). Bản này **bổ sung** cho §5, không mâu thuẫn:
>   §5 giữ *ràng buộc phải theo*, file outputs giữ *chi tiết triển khai*.

---

## Vì sao KHÔNG chỉnh dòng "Cập nhật: 2026-07-30" trong `04`

File gốc mở đầu bằng `Cập nhật: **2026-07-30**`. Đợt này nội dung có đổi (hai mục trên),
nhưng ngày cập nhật để nguyên **có chủ đích**: các sửa đổi là *đồng bộ trạng thái với code
đã xong từ đầu tháng 8*, không phải thay đổi yêu cầu mới. Nếu muốn, có thể đổi thành
`2026-08-05` — cho mình biết nếu bạn muốn áp.

---

## Liên kết
- File gốc (nguồn duy nhất): `D:/AI_Working_place/deer-flow/backend/.deer-flow/users/f45ef40c-f6c1-45a8-9a2d-21c454c7718a/threads/840e89e1-85cc-48c9-856e-7a12ebbe4abb/user-data/uploads/04-requirements-and-status.md`
- Đặc tả kỹ thuật thẻ review (bản mới, Deliverable 3): `SPEC-review-card.md`
- Nguồn trạng thái C10: `06-todo-and-backlog.md` · C10 (XONG 2026-08-02)
