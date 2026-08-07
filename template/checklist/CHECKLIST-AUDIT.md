# ✅ CHECKLIST RÀ LỖI — ReviewRadar (chỉ mục)

> Danh sách kiểm tra lỗi & rủi ro cho toàn dự án. Nội dung chi tiết đã tách theo phạm vi:
>
> | File | Phạm vi | Các mục |
> |------|---------|---------|
> | [`backend/CHECKLIST-BACKEND.md`](backend/CHECKLIST-BACKEND.md) | repo `review-radar-backend/` | 1 (NestJS), 3.1–3.3 (Security), 4.1 (Perf backend), 5 (Database & Prisma), 10 (Logging) |
> | [`frontend/CHECKLIST-FRONTEND.md`](frontend/CHECKLIST-FRONTEND.md) | repo `review-radar-frontend/` | 2 (Next.js), 4.2 (Perf frontend), 11-i18n/a11y, 12 (UI/GUI) |
> | [`other/CHECKLIST-OTHER.md`](other/CHECKLIST-OTHER.md) | xuyên suốt 2 repo | 3.4 (Dữ liệu & Bí mật), 6 (Convention), 7 (API Contract & type-drift), 8 (Testing), 9 (CI/CD), 11-Deploy & Env |
>
> Số mục (1–12) giữ nguyên từ bản gốc để tham chiếu chéo ("mục 3.3", "mục 12.4"…) không đổi.
> Dùng khi **code review PR**, **trước khi merge**, và **trước khi deploy production**.
>
> **Stack thật:** Frontend Next.js (App Router) · Backend NestJS + Prisma · JWT + Google OAuth · 2 repo riêng, giao tiếp REST.

## Cách dùng
- Mỗi mục đánh dấu: `[ ]` chưa kiểm / `[x]` đạt / `[!]` có lỗi cần sửa / `[~]` ✋ **CHỐT: KHÔNG SỬA** (sai lệch được chấp nhận có chủ đích).
- Mức độ: 🔴 **Chặn merge** (blocker) · 🟠 **Nên sửa** · 🟡 **Tốt nếu có**.
- Cột "Xem ở đâu" chỉ ra file/thư mục cần soi trong repo.
- **Sai lệch được chấp nhận:** mục là quyết định có chủ đích (không phải nợ cần vá) thì ghi vào doc dự án (vd `docs/05 §10`) rồi trong bản HTML clone thêm vào `REVIEW_WAIVED` (trỏ về doc). Render badge `✋ CHỐT: KHÔNG SỬA`, đếm là đã giải quyết ⇒ lần review sau khỏi cân nhắc lại.

---

## 🎯 TOP RỦI RO CAO NHẤT (làm trước tiên)

| # | Rủi ro | Nhóm | Vì sao |
|---|--------|------|--------|
| 1 | Token OAuth kênh có mã hoá khi lưu DB không? | 🔒 Security 3.2 (backend) | Có sẵn `crypto.util.ts` — phải xác nhận `connections.service` thực sự dùng |
| 2 | `OwnerGuard` chống IDOR (lọc theo `userId`) | 🔒 Security 3.3 (backend) | Truy cập chéo dữ liệu người khác = lỗ hổng nghiêm trọng |
| 3 | `ValidationPipe` global `whitelist:true` | 🖥️ Backend 1.2 | Thiếu → mass-assignment, field lạ lọt vào |
| 4 | N+1 query + phân trang list review | ⚡ Perf 4.1 (backend) | Bảng review lớn dần, dễ sập/chậm |
| 5 | Type-drift FE/BE khớp `CONTRACT-API.md` | 🔗 Contract 7 (other) | Nguồn bug runtime phổ biến nhất của kiến trúc 2 repo |
| 6 | Độ phủ test quá mỏng (1 spec) | 🧪 Testing 8 (other) | Không có lưới an toàn khi refactor/merge |
| 7 | Sync worker idempotent + refresh token | 🖥️ Backend 1.7 | Sai → review trùng hoặc worker chết ngầm |

---

> **Quy trình đề xuất:** chạy checklist theo thứ tự **Security → Backend → Contract → Frontend → Performance → còn lại**.
> Ưu tiên xử lý hết mục 🔴 trước khi merge; mục 🟠 lên ticket; mục 🟡 đưa vào backlog cải thiện.
