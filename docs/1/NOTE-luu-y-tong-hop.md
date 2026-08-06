# NOTE — Lưu ý tổng hợp ReviewRadar

> File gom tất cả lưu ý quan trọng đã trao đổi, để tra cứu nhanh khi làm tiếp.
> Cập nhật: **2026-08-05**

---

## 1. Ràng buộc sản phẩm — PHẢI GIỮ (đừng để review/ý mới đè lên)

- **Rating `null` = comment Facebook** → hiển thị chip **"💬 Bình luận"**, KHÔNG phải review sao.
- Chỉ review **≤ 2 sao** mới tính là **"xấu"**.
- **i18n**: giữ song ngữ **vi + en**.
- **C2b** 🚫 **KHÔNG LÀM** (đã chốt hoãn).
- **F5 KHÔNG cảnh báo** với comment Facebook (chỉ cảnh báo review sao ≤ 2).
- **3 trạng thái review**: `unanswered` / `answered` / `ignored`.
- **4 trạng thái reply**: `draft` / `posted` / `failed` / `copied`.
- **1 org = 1 quán** (Org là aggregate root của mọi dữ liệu nghiệp vụ).

## 2. Định vị & nguyên tắc bán hàng

- Bán **"sự an tâm"**, **KHÔNG** bán **"AI"**.
- **Human-in-the-loop bắt buộc** — chủ quán luôn duyệt trước khi đăng.
- Phải đo **`AiUsage` thật trên production** TRƯỚC khi chốt giá.
  - Điều kiện chốt giá: **biên ≥ 30%** và **pricing > cost**.

## 3. Hai enum gói — đừng nhầm lẫn

| Enum | Giá trị |
|---|---|
| `OrgPlan` | `free` \| `basic` \| `pro` |
| `BillingPlan` | `free` \| `pro` \| `business` |

**Quota số câu AI / tháng:** free = 30 · basic = 300 · pro = 1500 · business = 5000.

---

## 4. ⚠️ MẠCH PHỤ THUỘC KHI CHỐT GIÁ (quan trọng nhất)

> **Không được đoán con số giá trước.** Trình tự bắt buộc:

1. **Đo `AiUsage` prod** → điền cột "Giá trị đo được" ở §2 (4 dòng: chi phí AI/câu, /org/tháng, p50, p90).
2. Đối chiếu **trần giá Q21** (§1) mà 5 quán trả lời trong phỏng vấn.
3. Chỉ khi (1) + (2) khớp → mới chốt bảng giá trong **`SPEC-b6-thanh-toan.md` §2**.
4. Kiểm tra ràng buộc cuối: **biên ≥ 30%** và **pricing > cost**.

→ Cột "Giá trị đo được" của §2 **để trống** cho tới khi có dữ liệu prod thật.

---

## 5. Bộ template phỏng vấn — 3 file CSV + bản Markdown

| File | Nội dung | Cấu trúc |
|---|---|---|
| `bang-phong-van-§0-dinh-danh.csv` | Định danh 5 quán | 6 cột × 5 dòng (Q1–Q5), cột "Chân dung" prefill sẵn tiêu chí |
| `bang-phong-van-§1.csv` | Bảng phỏng vấn chính | 13 cột × 10 dòng (Q1–Q5 × V1/V2) |
| `bang-phong-van-§2-kinh-te-don-vi.csv` | Kinh tế đơn vị 5C | 4 cột × 4 dòng chỉ số |

**Cách import Google Sheets:** *File → Import → Upload → Chèn sheet mới*, delimiter dấu phẩy. Import từng file thành **3 tab riêng** trong cùng 1 spreadsheet.

**Lưu ý CSV:**
- Header viết **không dấu** để tránh lỗi encoding khi import — sửa lại tên có dấu tùy ý sau khi import.
- §1: các ô V1 không áp dụng (giá hợp lý / trần giá / tính năng / tỉ lệ sửa nháp) đã prefill dấu `—` để tránh điền nhầm (chỉ điền ở dòng V2).
- CSV chỉ chứa các bảng dạng lưới; phần diễn giải/§3 tổng hợp D12 vẫn nằm ở file Markdown gốc.

---

## 6. Danh sách artifact hiện có (trong `outputs/review-radar/`)

- `OPS-tuan-1-go-live.md` — checklist ops Tuần 1 (migrate + webhook FB + A5)
- `SPEC-b6-thanh-toan.md` — mô hình giá + spec B6 (chờ số liệu §2 để chốt)
- `SPEC-review-card.md` — spec review card
- `onboarding-phong-van-5-quan.md` — kịch bản onboarding + phỏng vấn
- `bang-ghi-chep-phong-van.md` — bảng ghi chép phỏng vấn (Markdown)
- `CHANGELOG-04-requirements.md` — nhật ký sửa đổi (dòng #3: đổi ngày 07-30 → 08-05)
- `bang-phong-van-§0-dinh-danh.csv`
- `bang-phong-van-§1.csv`
- `bang-phong-van-§2-kinh-te-don-vi.csv`
- `NOTE-luu-y-tong-hop.md` — (file này)

**File gốc:** `D:/AI_Working_place/deer-flow/backend/.deer-flow/users/f45ef40c-f6c1-45a8-9a2d-21c454c7718a/threads/840e89e1-85cc-48c9-856e-7a12ebbe4abb/user-data/uploads/04-requirements-and-status.md` — dòng ngày đã đổi thành `Cập nhật: **2026-08-05**`.
