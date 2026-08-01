# Tài liệu kiến trúc ReviewRadar

Bộ tài liệu này mô tả **toàn hệ thống** (backend + frontend + hạ tầng). Nó nằm ở repo
workspace vì mỗi tài liệu đều nói chuyện xuyên hai repo con — thứ mà `CLAUDE.md` của
từng repo cố tình không ôm.

> Quy ước: **tên file/thư mục tiếng Anh, nội dung tiếng Việt** (giống quy ước code của
> dự án). Mọi con số/tên cột/tên route trong đây được đối chiếu với code thật tại thời
> điểm viết — nếu code đổi mà tài liệu chưa đổi thì **code là đúng**, hãy sửa tài liệu.

## Đọc theo thứ tự nào

| # | File | Trả lời câu hỏi |
|---|------|-----------------|
| 1 | [01-architecture-overview.md](01-architecture-overview.md) | Hệ thống gồm những gì, chạy ở đâu, dữ liệu đi đường nào |
| 2 | [02-database-spec.md](02-database-spec.md) | Có những bảng nào, quan hệ, index, RLS, luật đổi schema |
| 3 | [03-business-flows.md](03-business-flows.md) | Từng luồng nghiệp vụ chạy ra sao (đăng nhập, kết nối, đồng bộ, AI, cảnh báo) |
| 4 | [04-requirements-and-status.md](04-requirements-and-status.md) | Yêu cầu sản phẩm F1–F6, cái nào xong, cái nào chưa |
| 5 | [05-operations-and-security.md](05-operations-and-security.md) | Deploy, biến môi trường, bảo mật, những thứ **không hoàn tác được** |
| 6 | [06-todo-and-backlog.md](06-todo-and-backlog.md) | Việc đang làm dở, việc phải làm, việc **cố ý hoãn** |
| 7 | [07-test-plan.md](07-test-plan.md) | Bản đồ bề mặt cần test (màn hình/endpoint/máy trạng thái/bất biến) + **catalog test case** F1–F6 để dựa vào đó viết test |

## Review & spec thiết kế (phụ lục, không nằm trong luồng đọc 01–06)

| File | Là gì |
|------|-------|
| [REVIEW-tai-lieu-kien-truc.md](../REVIEW-tai-lieu-kien-truc.md) | Review kiến trúc (7 tài liệu), xếp P0/P1/P2 — nằm ở gốc workspace. Trạng thái xử lý ở [06 §B](06-todo-and-backlog.md) |
| [REVIEW-UI-UX.md](REVIEW-UI-UX.md) | Review UI/UX 9 màn hình, 18 mục ưu tiên + lộ trình A–D. Trạng thái xử lý ở [06 §F](06-todo-and-backlog.md) |
| [SPEC-review-card.md](SPEC-review-card.md) | Đặc tả component "review card" dùng chung (Hộp thư + Dashboard), kèm mockup HTML |

## Tài liệu gốc trong repo con (không lặp lại ở đây)

- `review-radar-backend/docs/CONTRACT-API.md` — **nguồn sự thật** của ranh giới FE↔BE.
- `review-radar-backend/docs/04-ARCHITECTURE.md` — kiến trúc chi tiết phía backend.
- `review-radar-backend/DEPLOY.md` — các bước deploy thật.
- `review-radar-backend/CLAUDE.md`, `review-radar-frontend/CLAUDE.md` — hướng dẫn làm việc trong từng repo.

## Cảnh báo khi sửa tài liệu này

- **Không commit domain production thật, chuỗi kết nối DB, hay bất kỳ token nào** vào đây.
  Repo dùng placeholder (`<domain-api>.up.railway.app`) là có chủ đích.
- Tài liệu mô tả hệ thống, **không** thay thế `CONTRACT-API.md`. Đổi shape API thì sửa
  contract trong repo backend trước, tài liệu này chỉ nhắc lại nguyên tắc.
