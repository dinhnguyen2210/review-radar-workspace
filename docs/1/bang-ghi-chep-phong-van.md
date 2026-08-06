# Bảng ghi chép phỏng vấn 5 quán — ReviewRadar

> **Phụ lục của** `onboarding-phong-van-5-quan.md` (Deliverable 4). Template để **điền
> trực tiếp trong lúc phỏng vấn** — một dòng cho một quán ở một vòng.
> Cập nhật: 2026-08-05.
>
> Cách dùng: sao chép bảng ở §1 vào công cụ bạn quen (Google Sheets / Notion / giấy in),
> mỗi lần phỏng vấn điền **một dòng**. Ưu tiên **trích nguyên văn** lời chủ quán, đừng
> diễn giải sớm (theo `onboarding` §6A). Cuối đợt, dùng §3 để tổng hợp ra 3 quyết định.

---

## 0. Bảng định danh 5 quán (điền một lần, đầu đợt)

| Mã | Tên quán | Chân dung (theo tiêu chí §0) | Kênh chính | Người phỏng vấn | Đã onboard? |
|----|----------|------------------------------|-----------|-----------------|-------------|
| Q1 |          | Nhiều review Google, tự trả lời tay |            |                 | ☐ |
| Q2 |          | Mạnh Facebook, ít Google           |            |                 | ☐ |
| Q3 |          | Từng dính review 1 sao khủng hoảng |            |                 | ☐ |
| Q4 |          | Chủ lớn tuổi / rất ngại công nghệ  |            |                 | ☐ |
| Q5 |          | Quán mới mở (<6 tháng), ít review  |            |                 | ☐ |

---

## 1. Bảng phỏng vấn — MỘT DÒNG / QUÁN / VÒNG

> Điền `Vòng` = **V1** (trước khi dùng) hoặc **V2** (sau 5–7 ngày dùng thật).
> Cột nào chưa hỏi tới ở vòng đó thì để trống — không sao.

| Quán | Vòng | Ngày | Nỗi đau lớn nhất (NGUYÊN VĂN) | Đang làm thế nào / đã trả tiền gì trước đây (Q6–Q7) | Mức giá "hợp lý" (Q9/Q20) | Trần giá "quá đắt" (Q21) | Tính năng thiếu mới dùng đều (Q19) | Q17: mất đi thấy thiếu? (rất / hơi / không) | Tỉ lệ sửa nháp AI (5B) | Số ngày hoạt động /7 (5B) | Onboard thành công? (§3 checklist) | Trích dẫn đắt giá |
|------|------|------|-------------------------------|------------------------------------------------------|---------------------------|--------------------------|-------------------------------------|----------------------------------------------|------------------------|---------------------------|-------------------------------------|-------------------|
| Q1 | V1 |  |  |  |  | — | — | — |  | — |  |  |
| Q1 | V2 |  |  |  |  |  |  |  |  |  |  |  |
| Q2 | V1 |  |  |  |  | — | — | — |  | — |  |  |
| Q2 | V2 |  |  |  |  |  |  |  |  |  |  |  |
| Q3 | V1 |  |  |  |  | — | — | — |  | — |  |  |
| Q3 | V2 |  |  |  |  |  |  |  |  |  |  |  |
| Q4 | V1 |  |  |  |  | — | — | — |  | — |  |  |
| Q4 | V2 |  |  |  |  |  |  |  |  |  |  |  |
| Q5 | V1 |  |  |  |  | — | — | — |  | — |  |  |
| Q5 | V2 |  |  |  |  |  |  |  |  |  |  |  |

**Giải thích cột (để điền không lệch ý):**
- **Nỗi đau lớn nhất** — trích *nguyên văn*, không tóm tắt. Đây là cột quan trọng nhất.
- **Đã trả tiền gì trước đây** — POS/đặt bàn/công cụ nào, bao nhiêu/tháng → neo mức chi thực tế (Q7/Q10).
- **Mức giá "hợp lý" / Trần giá** — chỉ điền số ở V2 sau khi đã có bảng giá khung (câu 20–21). V1 chỉ ghi ước lượng định tính (Q9).
- **Q17** — ghi một trong ba mức: **rất thất vọng / hơi thất vọng / không sao**. Đây là tín hiệu PMF (Sean Ellis).
- **Tỉ lệ sửa nháp AI / Số ngày hoạt động** — lấy từ số liệu 5B, KHÔNG hỏi miệng. Dùng để đối chiếu với lời khen (§3B).
- **Onboard thành công?** — ✅/❌ theo checklist `onboarding` §3 (kết nối ≥1 Google + ≥1 FB, tự đăng ≥1 trả lời, nhận cảnh báo thử, nói được "cái này giúp tôi ___").

---

## 2. Chỉ số kinh tế đơn vị (5C) — điền MỘT LẦN cuối đợt, cho B6

> Không hỏi chủ quán. Lấy từ `AiUsage` prod (theo `onboarding` §5C). **Bắt buộc có 3 dòng
> này trước khi chốt giá** trong `SPEC-b6-thanh-toan.md`.

| Chỉ số | Nguồn | Giá trị đo được | Dùng để |
|--------|-------|-----------------|---------|
| Chi phí AI TB / câu trả lời |  `AiUsage`: tổng cost ÷ # câu |  | Tính giá sàn |
| Chi phí AI / org / tháng | `AiUsage` gộp theo org |  | Định hạn mức gói |
| # câu AI/tháng — p50 | `AiUsage` phân vị |  | Đối chiếu hạn mức free/basic |
| # câu AI/tháng — p90 | `AiUsage` phân vị |  | Đối chiếu hạn mức pro/business |

> Hạn mức tham chiếu hiện tại: free=30, basic=300, pro=1500, business=5000 — đối chiếu p90
> thực tế xem có hợp lý không. Biên phải **≥30%** (nguyên tắc B6: `pricing > cost`).

---

## 3. Ô tổng hợp cuối đợt (D12) — ra 3 quyết định

> Điền sau khi có đủ 10 dòng V1+V2 ở §1 và 5C ở §2. Theo `onboarding` §6B–§6C:
> một tín hiệu chỉ tin khi **lặp ở ≥3/5 quán**.

**A. Đếm nhanh tín hiệu**
- Số quán **onboard thành công**: ___/5  *(nếu >2/5 thất bại → dừng tuyển, sửa onboarding trước)*
- Số quán trả lời **"rất thất vọng nếu mất"** (Q17): ___/5  *(≥2/5 = tín hiệu PMF sơ khởi)*
- Nỗi đau lặp ở ≥3/5 quán (ghi ngắn): ______________________________
- Tính năng được ≥3/5 quán đòi mới dùng đều: ______________________________

**B. Đối chiếu "nói thích" vs "thật sự dùng"** *(loại bỏ lời khen ảo)*
- Quán khen nhiều nhưng **số ngày hoạt động thấp / = 0**: ______________
- Quán ít nói nhưng **dùng đều + tỉ lệ sửa nháp thấp**: ______________

**C. Ba quyết định (theo §6C)**
1. **Giá:** chốt con số từng gói dựa trên (a) trần giá Q21, (b) mức chi phần mềm thực tế
   Q7/Q10, (c) chi phí AI thật §2 — đảm bảo biên ≥30%.
   → Quyết định: ______________________________
2. **Tính năng:** cái gì ≥3/5 quán đòi → cân nhắc; không ai nhắc → **không làm** (giữ
   "một việc làm cực tốt", không mở Zalo / tìm kiếm toàn văn / trả lời hàng loạt nếu chưa
   có bằng chứng).
   → Quyết định: ______________________________
3. **Đi tiếp hay dừng:** ≥2/5 "rất thất vọng" → tuyển thêm 10–15 quán; <2/5 → chưa ra mắt
   rộng, quay lại sửa giá trị cốt lõi.
   → Quyết định: ______________________________

---

## 4. Liên kết
- Kịch bản & bộ câu hỏi đầy đủ: **`onboarding-phong-van-5-quan.md`** (§2 kịch bản, §4 câu hỏi, §5 chỉ số, §6 rút insight).
- Bảng giá & kinh tế đơn vị (nhận input từ §2 file này): **`SPEC-b6-thanh-toan.md`**.
- Ràng buộc sản phẩm khi diễn giải insight: **`04-requirements-and-status.md`** §5.
