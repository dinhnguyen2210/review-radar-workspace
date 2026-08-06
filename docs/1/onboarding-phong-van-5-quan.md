# Onboarding & Phỏng vấn 5 quán đầu tiên — ReviewRadar

> **Deliverable 4** (Hướng A — ra mắt thật). Cập nhật: 2026-08-05.
> Mục tiêu: đưa **5 quán F&B thật** vào dùng ReviewRadar trong Tuần 1–2, rút được
> insight đủ chắc để **chốt giá gói B6** và quyết định giữ/bỏ tính năng.
>
> Đối tượng: chủ quán **không rành công nghệ**. Toàn bộ kịch bản dưới đây viết để
> **bạn (người vận hành) làm cùng họ**, không phải để họ tự đọc.

---

## 0. Vì sao 5 quán, vì sao bây giờ

Nút thắt của dự án đã dịch từ **code** sang **ops + go-to-market** (xem
`OPS-tuan-1-go-live.md`). Code đã vượt MVP; thứ chưa có là **bằng chứng thị trường**:

- Chủ quán có **thật sự** trả lời review nhanh hơn nhờ AI không?
- Họ có tin tưởng đăng nháp AI mà **không sửa** không? (đo tỉ lệ sửa)
- Cảnh báo ≤2 sao có **đúng lúc, đúng người** không?
- Họ **sẵn lòng trả bao nhiêu** — và cho **kết quả nào**?

5 quán là con số vừa đủ: đủ để thấy pattern lặp lại, đủ nhỏ để bạn ngồi cùng
từng người. **Không tuyển >5 trước khi xong vòng phỏng vấn đầu** — sẽ loãng insight.

### Tiêu chí chọn 5 quán
Chọn để **đa dạng có kiểm soát**, không chọn toàn bạn bè dễ tính:

| # | Chân dung nên có | Vì sao |
|---|---|---|
| 1 | Quán **nhiều review Google** (≥50), chủ tự trả lời tay | Đo giá trị "tiết kiệm thời gian" rõ nhất |
| 2 | Quán **mạnh Facebook**, ít Google | Kiểm luồng comment FB (rating `null`) + webhook C5 |
| 3 | Quán **từng dính review 1 sao** gây khủng hoảng | Kiểm giá trị cảnh báo ≤2 sao (F5) |
| 4 | Chủ quán **lớn tuổi / rất ngại công nghệ** | Áp lực tối đa lên onboarding & UX |
| 5 | Quán **mới mở** (<6 tháng), ít review | Xem sản phẩm có "quá sớm" với họ không |

> ⚠️ Tránh: chuỗi lớn (khác hồ sơ người mua), quán không có ai đọc review (không có
> nhu cầu), người quen sẽ khen lấy lòng (nhiễu tín hiệu giá).

---

## 1. Trước buổi onboarding — checklist chuẩn bị

Làm **trước khi gặp**, để buổi onboarding không kẹt ở khâu kỹ thuật:

- [ ] Xác nhận 3 nút thắt ops đã thông (từ `OPS-tuan-1-go-live.md`):
      ① migration đã áp prod, ② webhook FB đã đăng ký Meta App Dashboard,
      ③ A5 kiểm live end-to-end đã chạy 1 lần thật.
- [ ] Tạo sẵn **org** cho quán (1 org = 1 quán) hoặc chắc chắn luồng tự đăng ký chạy.
- [ ] Hỏi trước: quán **có** trang Google Business Profile + Facebook Page **do chính
      chủ quản trị** không? (Nếu Page do "cháu nó lập" và mất quyền admin → xử lý trước.)
- [ ] Chuẩn bị **1 review xấu thật** của quán để demo luồng cảnh báo → trả lời (mạnh hơn mọi lời nói).
- [ ] Chuẩn bị kênh nhận cảnh báo: **Telegram** (cài sẵn app, tạo bot/chat id giúp họ) + email.
- [ ] Đặt lịch **30–45 phút**, gặp trực tiếp hoặc gọi video có chia sẻ màn hình.
- [ ] Mang theo bản in **1 trang** "ReviewRadar làm gì cho quán" (ngôn ngữ kết quả, không kỹ thuật).

---

## 2. Kịch bản onboarding (30–45 phút, làm CÙNG chủ quán)

> Nguyên tắc xuyên suốt: **bán sự an tâm, không bán AI**. Nói "để quán không bỏ sót
> và không mất khách vì review xấu", đừng nói "chúng tôi dùng LLM".

### Bước 1 — Khung 60 giây (đừng bỏ) · 2 phút
Nói đúng 3 câu:
> "Cái này giúp anh/chị **3 việc**: (1) gom hết review Google + bình luận Facebook về
> **một chỗ**, (2) **soạn sẵn câu trả lời** để anh/chị chỉ cần đọc rồi bấm đăng, (3)
> **báo ngay** khi có ai chấm 1–2 sao để mình xử lý kịp. Máy chỉ **soạn nháp** — đăng
> hay không **anh/chị quyết**."

Chốt kỳ vọng: *nháp AI luôn cần người duyệt* (human-in-the-loop). Đây cũng là điểm
tin cậy quan trọng nhất.

### Bước 2 — Kết nối kênh (F1) · 8–12 phút
Đây là khúc **dễ rớt người nhất**. Làm hộ, đừng bắt họ tự mò.
1. Kết nối **Google Business Profile** qua nút OAuth → chọn địa điểm.
2. Kết nối **Facebook** qua OAuth → chọn **Page** → chọn **bài viết** cần theo dõi.
3. Chỉ cho họ thấy hệ thống **tự đồng bộ ngay** (không chờ cron) → review hiện ra.

> 🔴 Điểm nghẽn hay gặp & cách xử lý tại chỗ:
> - Không phải admin Page → cần lấy lại quyền quản trị Page trước.
> - Dán link `pfbid...` (không có id số) → **không dùng được**; hướng dẫn lấy permalink có id số.
> - OAuth Google bắt chọn đúng tài khoản Google gắn với địa điểm.

### Bước 3 — Đi một vòng Hộp thư (F2) · 5 phút
- Chỉ **bộ lọc**: kênh / số sao / **chỉ đánh giá xấu** / theo bài Facebook.
- Giải thích **chip "Bình luận"**: comment Facebook **không có số sao** (`rating=null`),
  nên không phải "review xấu" — đây là **thiết kế cố ý**, không phải lỗi.
- Chỉ nút **"Làm mới"** để đồng bộ lại tất cả kênh.

### Bước 4 — Soạn & đăng trả lời (F3/F4) · 8 phút — *khoảnh khắc "wow"*
1. Mở **1 review thật**, bấm sinh nháp → AI viết câu trả lời **tiếng Việt đúng tông**.
2. **Cho họ tự sửa** một câu → nhấn mạnh "anh/chị luôn được sửa".
3. Bấm **Đăng** lên Google/Facebook. Nếu không đăng được → chỉ nút **"Copy để dán tay"**.
4. Giải thích **tông giọng của quán** cấu hình được (thân thiện / trang trọng…).

> Ghi lại ngay: họ **sửa nhiều hay ít**? Câu AY có bị "sai vị" không? (input cho chất lượng prompt)

### Bước 5 — Cảnh báo review xấu (F5) · 5 phút — *khoảnh khắc "an tâm"*
1. Cấu hình người nhận **Telegram + Email** theo org.
2. Bấm **"Bắn thử cảnh báo"** (`test-alert`) → họ thấy tin nhắn tới điện thoại **ngay**.
3. Nói rõ giới hạn: **chỉ ≤2 sao** mới cảnh báo; **comment Facebook không cảnh báo**
   (không có số sao) — cố ý.

### Bước 6 — Dashboard & việc cần làm (F6) · 3 phút
- Chỉ **số liệu tổng quan**, **xu hướng tuần**, **phân tích chủ đề** (món ăn / phục vụ /
  giá — C10 vừa xong) và khối **onboarding nhắc việc chưa làm**.

### Bước 7 — Chốt buổi · 2 phút
- Giao **1 việc nhỏ**: "Trong 3 ngày tới, mỗi khi có review mới, anh/chị vào trả lời
  bằng ReviewRadar thay vì làm tay nhé."
- Hẹn lịch **phỏng vấn lần 2** (sau 5–7 ngày dùng thật).
- Xin phép **theo dõi chỉ số** tài khoản của họ (đã có sẵn, chỉ cần họ đồng ý).

---

## 3. "Định nghĩa onboarding thành công"

Một quán tính là **onboard thành công** khi **trong buổi đầu**:
- [ ] Kết nối **≥1 kênh Google** và **≥1 bài Facebook** thành công.
- [ ] Tự tay **đăng ít nhất 1 câu trả lời** (không phải bạn đăng hộ).
- [ ] Nhận được **cảnh báo thử** trên điện thoại và **hiểu** nó là gì.
- [ ] Nói lại được bằng lời của họ: "cái này giúp tôi ______" (nghe được kỳ vọng thật).

Nếu **>2/5 quán** không đạt các mục trên → **dừng tuyển thêm**, sửa onboarding/UX trước.

---

## 4. Bộ câu hỏi phỏng vấn 5 quán

Hai vòng: **trước khi dùng** (hiểu bối cảnh & sẵn lòng trả tiền) và **sau 5–7 ngày dùng**
(đo giá trị thật + chốt giá). Nguyên tắc phỏng vấn kiểu *The Mom Test*: **hỏi về quá khứ
và hành vi cụ thể, KHÔNG hỏi giả định "anh có thích không / có mua không"** — câu trả lời
lịch sự vô giá trị.

### 4A. Vòng 1 — Trước khi dùng (10–15 phút)

**Về hiện trạng (đào nỗi đau thật, có số liệu):**
1. Tuần vừa rồi quán nhận khoảng **bao nhiêu** review Google / bình luận Facebook?
2. **Ai** là người đọc và trả lời? Mất **bao lâu** mỗi ngày?
3. Kể **lần gần nhất** anh/chị bỏ sót một review hoặc trả lời trễ — chuyện gì đã xảy ra?
4. Khi có review **1–2 sao**, anh/chị **biết bằng cách nào** và **sau bao lâu**?
5. Đã có review xấu nào **ảnh hưởng tới việc buôn bán** chưa? Kể lại.

**Về giải pháp hiện tại (tìm đối thủ thật = thói quen cũ):**
6. Bây giờ anh/chị đang làm việc này **thế nào**? (tay / giao nhân viên / phần mềm nào?)
7. Có **trả tiền** cho công cụ nào liên quan chưa? Bao nhiêu/tháng?
8. Điều gì ở cách làm hiện tại khiến anh/chị **bực nhất**?

**Thăm dò sẵn lòng trả tiền (chưa chốt giá):**
9. Nếu có người giúp anh/chị **không bao giờ bỏ sót review và soạn sẵn câu trả lời**,
   việc đó **đáng giá bao nhiêu** một tháng với quán mình?
10. Anh/chị từng trả tiền hằng tháng cho phần mềm quản lý quán nào chưa (POS, đặt bàn…)?
    Khoảng bao nhiêu? *(neo mức chi tiêu phần mềm thực tế của họ)*

### 4B. Vòng 2 — Sau 5–7 ngày dùng thật (15–20 phút)

**Về trải nghiệm thật:**
11. Trong tuần qua anh/chị **có mở** ReviewRadar không? **Mấy lần**? Khi nào?
12. Cho tôi xem **màn hình** — anh/chị thường bắt đầu từ đâu, làm gì đầu tiên?
13. Có review nào anh/chị **định trả lời mà bỏ cuộc giữa chừng** không? Vì sao?
14. Câu trả lời AI soạn — anh/chị **sửa nhiều hay đăng gần như nguyên**? Cho ví dụ.
15. Cảnh báo ≤2 sao có tới **đúng lúc** không? Có bị **làm phiền** vì báo quá nhiều không?
16. Có chỗ nào **rối / không hiểu / bấm nhầm** không?

**Về giá trị & giữ chân:**
17. Nếu **ngày mai tắt** ReviewRadar, anh/chị có **thấy thiếu** không? Thiếu **cái gì** nhất?
    *(câu hỏi Sean Ellis — tín hiệu product-market fit mạnh nhất)*
18. Anh/chị sẽ **giới thiệu** cho chủ quán khác không? Nói gì với họ?
19. Thiếu **một tính năng** nào thì anh/chị mới thật sự dùng đều?

**Chốt giá (bây giờ mới hỏi số cụ thể):**
20. Gói **Cơ bản** giá **[X]đ/tháng** (điền sau khi đo `AiUsage`, đảm bảo biên ≥30% theo B6),
    gồm [hạn mức + tính năng] — với anh/chị là **rẻ / hợp lý / đắt**? Vì sao?
21. Ở mức giá nào anh/chị thấy **"đắt nhưng vẫn đáng"**, và mức nào là **"quá đắt, thôi"**?
    *(Van Westendorp rút gọn — tìm trần giá)*
22. Anh/chị muốn trả **theo tháng** hay **theo năm** (rẻ hơn)? Trả bằng gì? (chuyển khoản / ví)

> 💡 Câu 20 chỉ hỏi được khi **đã có bảng giá khung** từ `SPEC-b6-thanh-toan.md` §2 và
> **đã đo đơn giá 1 câu AI thật từ `AiUsage` prod** (nguyên tắc B6: `pricing > cost`,
> biên ≥30%). Đừng ném ra một con số bịa.

---

## 5. Chỉ số cần đo (song song với phỏng vấn)

Phỏng vấn cho **vì sao**; số liệu cho **cái gì**. Cần cả hai. Lấy từ DB/analytics sẵn có.

### 5A. Chỉ số kích hoạt (Activation) — tuần 1
| Chỉ số | Cách đo | Ngưỡng "ổn" |
|---|---|---|
| Tỉ lệ kết nối thành công | # quán kết nối ≥1 kênh / 5 | ≥ 4/5 |
| Thời gian tới review đầu tiên hiện ra | timestamp connect → review sync | < 5 phút |
| # quán đăng ≥1 trả lời trong buổi onboard | đếm Reply `posted` | ≥ 4/5 |

### 5B. Chỉ số gắn kết (Engagement) — tuần 1–2
| Chỉ số | Cách đo | Ý nghĩa |
|---|---|---|
| Số ngày hoạt động / 7 | ngày có đăng nhập hoặc thao tác | <2 = có nguy cơ rơi |
| # review được trả lời / # review mới | Reply `posted`+`copied` ÷ review mới | giá trị cốt lõi |
| **Tỉ lệ sửa nháp AI** | so nội dung nháp gốc vs nội dung đăng | cao = prompt cần cải thiện |
| Tỉ lệ dùng "copy để dán tay" | Reply `copied` ÷ tổng | cao = luồng đăng tự động đang lỗi |
| Cảnh báo ≤2 sao đã bắn / được xử lý | F5 alert log ÷ review đó được trả lời | đo giá trị "an tâm" |

### 5C. Chỉ số kinh tế đơn vị (cho B6) — bắt buộc trước khi chốt giá
| Chỉ số | Nguồn | Dùng để |
|---|---|---|
| **Chi phí AI trung bình / câu trả lời** | `AiUsage` prod (tổng cost ÷ # câu) | tính giá sàn |
| Chi phí AI / org / tháng | `AiUsage` gộp theo org | định hạn mức gói |
| # câu AI/tháng theo phân vị (p50/p90) | `AiUsage` | chọn hạn mức free/basic/pro/business |

> 🔴 Đây là input trực tiếp cho `SPEC-b6-thanh-toan.md` §1–§2. **Không chốt giá khi
> chưa có 3 dòng này.** Hạn mức tham chiếu hiện tại: free=30, basic=300, pro=1500,
> business=5000 — cần đối chiếu p90 thực tế của 5 quán xem có hợp lý không.

---

## 6. Cách rút insight & ra quyết định

### 6A. Ghi chép chuẩn hoá
Mỗi buổi phỏng vấn ghi vào **một bảng chung** (một dòng / quán / vòng), cột tối thiểu:
`quán · vòng · nỗi đau lớn nhất (nguyên văn) · đã trả tiền gì trước đây · mức giá chấp
nhận · tính năng thiếu · tỉ lệ sửa nháp · số ngày hoạt động · trích dẫn đắt giá`.

> Ưu tiên **trích nguyên văn** lời chủ quán, đừng diễn giải sớm. Câu nói thật ("tôi sợ
> nhất là mất khách vì review 1 sao mà mình không biết") mạnh hơn mọi bảng số.

### 6B. Tìm pattern (không kết luận từ 1 quán)
- Một tín hiệu chỉ tin khi **lặp ở ≥3/5 quán**.
- Tách **"nói thích"** khỏi **"thật sự dùng"**: đối chiếu câu trả lời phỏng vấn với
  chỉ số 5B. Ai khen nhưng số ngày hoạt động = 0 → **bỏ qua lời khen**.
- Nỗi đau xuất hiện ở nhiều quán + họ **từng trả tiền** để giải quyết = **tín hiệu mua** thật.

### 6C. Ba quyết định phải ra sau vòng phỏng vấn
1. **Giá:** chốt con số cho từng gói dựa trên (a) trần giá từ câu 21, (b) mức chi phần
   mềm thực tế câu 10/7, (c) chi phí AI thật từ 5C — đảm bảo **biên ≥30%** (B6).
2. **Tính năng:** cái gì **≥3/5 quán** đòi mới dùng đều → cân nhắc; cái gì **không ai
   nhắc** → không làm (giữ nguyên tắc "một việc làm cực tốt", **không** mở Zalo/tìm kiếm
   toàn văn/trả lời hàng loạt nếu chưa có bằng chứng).
3. **Đi tiếp hay dừng:** nếu **≥40% (2/5)** trả lời "rất thất vọng nếu mất" ở câu 17 →
   tín hiệu PMF sơ khởi, **tuyển thêm 10–15 quán**. Nếu <2/5 → **chưa ra mắt rộng**,
   quay lại sửa giá trị cốt lõi.

### 6D. Nhịp thời gian gợi ý
| Ngày | Việc |
|---|---|
| D0 | Xong 3 nút thắt ops. Chốt danh sách 5 quán. |
| D1–D3 | Onboard 5 quán (mỗi ngày 1–2 quán) + phỏng vấn Vòng 1. |
| D3–D9 | Quán dùng thật. Bạn theo dõi chỉ số 5A/5B hằng ngày, nhắn hỗ trợ khi ai đó rơi. |
| D5–D9 | Song song: **đo `AiUsage` prod** → điền §2 bảng giá `SPEC-b6-thanh-toan.md`. |
| D9–D11 | Phỏng vấn Vòng 2 (đã có bảng giá để hỏi câu 20–22). |
| D12 | Tổng hợp bảng insight → ra **3 quyết định 6C**. |

---

## 7. Liên kết deliverable khác
- Nút thắt kỹ thuật để onboard được: **`OPS-tuan-1-go-live.md`**.
- Bảng giá & kinh tế đơn vị (input từ chỉ số 5C): **`SPEC-b6-thanh-toan.md`**.
- Ràng buộc sản phẩm phải giữ khi diễn giải insight: **`04-requirements-and-status.md`** §5
  (rating `null` = bình luận, chỉ ≤2 sao là "xấu", human-in-the-loop, một việc làm cực tốt).

> **Nguyên tắc cuối:** insight từ 5 quán là để **xác nhận hoặc bác bỏ** giả định, không
> phải để nhồi thêm tính năng. Mỗi lần định thêm gì, hỏi lại: *"điều này có giúp quán
> không bỏ sót & trả lời review nhanh hơn không?"* — nếu không, để lại backlog.
