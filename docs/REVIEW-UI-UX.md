# REVIEW UI/UX — ReviewRadar

> **Phạm vi:** Đánh giá 9 màn hình từ ảnh chụp: Đăng nhập, Tổng quan (Dashboard), Hộp thư đánh giá, Kênh kết nối, Gói & hạn mức, Cài đặt, Hướng dẫn, FAQ, Sidebar.
> **Mục tiêu:** Cải thiện UX theo 4 tiêu chí — **Tiện lợi · Thẩm mỹ · Tính hệ thống (consistency) · Khả năng thu hút user**.
> **Đối tượng người dùng:** Chủ quán F&B Việt Nam, **không rành công nghệ** — đây là kim chỉ nam cho mọi đề xuất bên dưới.
> **Cách đọc:** Mỗi vấn đề được gắn nhãn ưu tiên **P0** (chặn/gây khó chịu nặng, sửa ngay) · **P1** (tác động rõ tới trải nghiệm) · **P2** (tinh chỉnh, nâng chất lượng).

---

## 1. Tổng quan ấn tượng đầu tiên

**Điểm mạnh nền tảng (giữ nguyên, phát huy):**
- Bảng màu xanh teal/emerald + nền trắng-kem **sạch, dịu mắt, đáng tin** — hợp với sản phẩm B2B SMB. Đây là tài sản thương hiệu tốt, không nên thay.
- Ngôn ngữ **rất "người thật"**, viết cho người không rành công nghệ: *"bạn không thể làm hỏng gì cả"*, *"đọc cái này là đỡ lo 80%"*. Đây là **điểm khác biệt hiếm** so với SaaS Việt thông thường — cực kỳ quý, cần nhân rộng sang các màn khác.
- Layout 2 cột (danh sách + chi tiết) ở Hộp thư, thẻ pricing 3 cột, sidebar rõ ràng — cấu trúc thông tin đúng chuẩn.

**Vấn đề xuyên suốt (chi tiết ở từng mục):**
1. **Thiếu nhất quán "vỏ ngoài" (app shell):** trang Hướng dẫn/FAQ dùng **top-nav**, còn trong app dùng **sidebar** → cảm giác như 2 sản phẩm khác nhau. **(P1)**
2. **Trạng thái rỗng (empty state) vô hồn:** "No rating", dấu "—", "0%" hiện trần trụi không giải thích → người mới hoang mang. **(P0–P1)**
3. **Dữ liệu review hiển thị khó hiểu:** dòng "3 4", "2 3", "12" không rõ là gì (tên người? nội dung?). **(P0)**
4. **Hệ ththống thị giác chưa chuẩn hoá:** nút, khoảng cách, trạng thái disabled, độ đậm chữ còn dao động giữa các màn. **(P1–P2)**

---

## 2. Review theo từng màn hình

### 2.1. Màn Đăng nhập (`122008.png`)

Đây là màn **quyết định ấn tượng đầu** và đang làm **khá tốt**.

**Đang tốt:**
- Split-screen: trái là "value proposition" (*"Một hộp thư duy nhất cho mọi đánh giá"* + 3 gạch đầu dòng lợi ích), phải là form. Bố cục kinh điển, hiệu quả.
- Có cả "Tiếp tục với Google" lẫn email/mật khẩu — giảm ma sát đăng nhập.
- Có link Chính sách quyền riêng tư / Điều khoản / Hướng dẫn xoá dữ liệu → tạo tin cậy (và cần cho OAuth review của Google/Facebook).

**Cần cải thiện:**
- **(P1) Nút "Đăng nhập" và "Tiếp tục với Google" cùng tông đậm** dễ gây phân vân "bấm cái nào". Đề xuất: Google là nút chính (viền/nền trắng có logo), "Đăng nhập email" là hành động phụ — hoặc ngược lại, nhưng **chỉ 1 nút nổi bật nhất**.
- **(P2) Panel trái tĩnh:** thêm 1 ảnh chụp mini giao diện Hộp thư (mockup) hoặc con số tin cậy ("Đang giúp X quán trả lời nhanh hơn") để tăng thuyết phục.
- **(P2) 3 dòng lợi ích** hiện là text nhỏ; icon đang mờ. Tăng tương phản icon + gom thành khối có nền nhẹ để "đọc lướt" trong 2 giây.
- **(P2)** Trên mobile split-screen thường vỡ — cần xác nhận panel trái ẩn/gọn gọn gàng ở màn nhỏ.

---

### 2.2. Màn Tổng quan / Dashboard (`db.png`) — 🟡 chưa xong

Đây là màn có **tiềm năng thu hút cao nhất** nhưng cũng **nhiều lỗ hổng UX nhất**.

**Đang tốt:**
- Có **banner onboarding** *"Còn 1 bước nữa để hoàn tất thiết lập"* + nút "Hoàn tất cài đặt" → dẫn dắt người mới rất đúng.
- Banner cam *"6 đánh giá đang chờ bạn trả lời"* + "Mở hộp thư" → **call-to-action theo ngữ cảnh**, tốt.
- 4 thẻ KPI (Chưa trả lời / Tổng đánh giá / Tỉ lệ phản hồi / Điểm trung bình) + "Đánh giá gần đây" + "Sức khoẻ kênh" + "Phân bố đánh giá" → khung dashboard đầy đủ.

**Cần cải thiện:**

- **(P0) Thẻ "Điểm trung bình" hiện dấu "—" trần trụi.** Người dùng không biết là lỗi hay chưa có dữ liệu. → Thay bằng: số + subtext *"Chưa đủ dữ liệu — cần ít nhất 1 đánh giá có sao"*, hoặc ẩn/mờ thẻ với nhãn "Sắp có".

- **(P0) "Tỉ lệ phản hồi 0%" đứng cạnh "0/6 đã trả lời"** đọc như một lời trách. Với người mới, con số 0 màu trung tính + 1 câu khích lệ *"Trả lời đánh giá đầu tiên để bắt đầu"* sẽ tạo động lực thay vì cảm giác thất bại.

- **(P0) Hai banner (xanh "hoàn tất cài đặt" + cam "6 đánh giá chờ") xếp chồng** chiếm gần nửa màn hình trên. Nên gộp thành **1 khối "Việc cần làm" (checklist)** có 2 mục, hoặc để banner onboarding co lại thành thanh mảnh sau khi user đã xem 1 lần.

- **(P1) Chỉ số "Tuần trước: 6" với mũi tên** không rõ nghĩa (tăng hay giảm? so với gì?). Chuẩn hoá: mũi tên màu (xanh tăng / đỏ giảm) + "so với tuần trước" rõ ràng, và **ẩn khi chưa đủ 2 tuần dữ liệu** (tránh so sánh vô nghĩa).

- **(P1) "Đánh giá gần đây" lặp lại y hệt Hộp thư** nhưng thiếu nội dung review (chỉ "3 4", "2 3"). Dashboard nên **tóm tắt** (trích 1 dòng nội dung + sao) chứ không lặp danh sách trống.

- **(P1) Biểu đồ "Phân bố đánh giá" toàn số 0.** Empty state cần minh hoạ: *"Chưa có đánh giá có xếp sao. Biểu đồ sẽ hiện khi khách để lại sao."*

- **(P2)** 4 thẻ KPI nên **bấm được** (click "Chưa trả lời" → nhảy vào Hộp thư đã lọc "Chưa trả lời"). Biến số liệu thành lối tắt hành động.

---

### 2.3. Màn Hộp thư đánh giá (`121848.png`) — trái tim sản phẩm

Đây là màn user dùng **hằng ngày**, nên đầu tư UX ở đây có ROI cao nhất.

**Đang tốt:**
- Layout inbox 2 cột chuẩn (danh sách trái + chi tiết + ô soạn phản hồi phải).
- Bộ lọc phong phú: Mọi kênh / Mọi sao / Mọi bài viết / Sắp xếp + chip nhanh (Tất cả / Chưa trả lời / Đã trả lời / Bỏ qua / Chỉ đánh giá xấu ≤2★).
- Ô soạn phản hồi có đủ: **Gợi ý bằng AI · Lưu nháp · Sao chép · Đăng phản hồi** — đúng luồng F3/F4.
- Có "Bỏ qua đánh giá này" — thao tác dọn hộp thư hợp lý.

**Cần cải thiện:**

- **(P0) Nội dung mỗi review khó hiểu:** hàng "No rating" rồi "3 4" / "2 3" / "12" / "1". Không rõ đâu là **tên khách**, đâu là **nội dung review**. Đây là **lỗi UX nghiêm trọng nhất** vì làm hỏng công dụng cốt lõi. → Mỗi item cần rõ: **Avatar/tên khách · số sao (hoặc "Không có sao") · trích nội dung 1–2 dòng · kênh · thời gian**. Nếu "3 4" là nội dung thật của khách thì cần label *"Nội dung:"* để phân biệt.

- **(P0) Tất cả item đều tên "ReviewRadar" + "No rating"** → nhìn như dữ liệu test/lỗi. Hiển thị **tên người đánh giá thật** từ Google/FB; nếu ẩn danh thì ghi "Khách ẩn danh".

- **(P1) "No rating" lặp lại dày đặc** gây nhiễu. Với review Facebook (comment không có sao) nên hiển thị icon 💬 "Bình luận" thay vì "No rating" — đúng bản chất, đỡ tiêu cực.

- **(P1) Ô soạn phản hồi trống + nút "Gợi ý bằng AI" ngang hàng "Lưu nháp/Sao chép".** Vì AI là tính năng bán hàng chính, nên **làm nút "Gợi ý bằng AI" nổi bật hơn** (primary, có icon ✨) và đặt ở vị trí đầu tiên, tách khỏi nhóm phụ trợ.

- **(P1) Placeholder "Viết phản hồi hoặc để AI gợi ý giúp bạn…"** tốt, nhưng khi chưa chọn review nào thì cột phải nên có empty state *"Chọn một đánh giá bên trái để bắt đầu trả lời"* thay vì hiện form trống dễ gây bấm nhầm.

- **(P2) Chip "Chỉ đánh giá xấu (≤2★)"** rất giá trị (đúng nỗi đau chủ quán) → cân nhắc tô màu cảnh báo nhẹ (đỏ/cam) để nổi lên như một "chế độ cứu hoả".

- **(P2)** Badge số "6" ở menu "Đánh giá" tốt; nên đồng bộ nó = số review "Chưa trả lời" (không phải tổng), để con số mang tính "việc cần làm".

---

### 2.4. Màn Kênh kết nối (`121903.png`) — F1 ✅

**Đang tốt:**
- Dòng trấn an bảo mật *"Kết nối qua cổng chính thức của Google/Facebook. Chúng tôi không thấy và không giữ mật khẩu của bạn."* → **xuất sắc**, đánh trúng nỗi sợ lớn nhất khi kết nối OAuth.
- 3 thẻ KPI (Tổng số kênh / Đang hoạt động / Cần xử lý) tóm tắt nhanh.
- Thẻ Google & Facebook đặt cạnh nhau, mỗi kênh có mô tả 1 dòng rõ chức năng.
- Item Facebook page có: badge "Đã kết nối", số bình luận đã đồng bộ, "Đồng bộ 4 phút trước", toggle bật/tắt, "Xem bài viết", nút "Thêm bài viết" / "Kết nối Page khác" → **rất đầy đủ và trực quan**.

**Cần cải thiện:**

- **(P1) Bất đối xứng trạng thái:** cột Google chưa kết nối (chỉ có nút "Đăng nhập với Google") trong khi Facebook đã kết nối đầy. Khi 1 kênh trống, thẻ Google trông "hụt". → Thêm illustration/empty state nhỏ + gạch đầu dòng "Kết nối để: đồng bộ review Maps · trả lời ngay tại đây".

- **(P1) Icon Google Business là ô vuông xanh đặc** (thiếu logo) → trông như placeholder lỗi. Dùng logo Google Business chuẩn.

- **(P2) Toggle bật/tắt kênh không có nhãn** → người không rành công nghệ không chắc bật là gì. Thêm micro-label "Tự động đồng bộ" cạnh toggle.

- **(P2) Menu "..." (3 chấm)** ẩn hành động → với đối tượng non-tech, cân nhắc hiện thẳng "Ngắt kết nối" hoặc tooltip.

- **(P2) Khu "SẮP RA MẮT"** ở cuối tốt cho kỳ vọng, nhưng đảm bảo các thẻ đó **mờ/disabled rõ ràng** để không ai bấm nhầm.

---

### 2.5. Màn Gói & hạn mức (`121913.png`) — pricing

**Đang tốt:**
- Thẻ tóm tắt trên cùng: Gói hiện tại (Free) + "Lượt AI đã dùng 0/30" + thanh tiến trình → theo dõi hạn mức trực quan.
- 3 thẻ Free/Pro/Business, Pro có badge **"Phổ biến"** + viền nổi → dẫn hướng lựa chọn tốt.
- Danh sách tính năng có dấu ✓ rõ ràng, giá format tiền Việt chuẩn (299.000₫).
- Dòng *"Đây là môi trường demo — đổi gói không phát sinh thanh toán thật"* → minh bạch, tốt.

**Cần cải thiện:**

- **(P0 — mâu thuẫn dữ liệu) Thẻ trên ghi hạn mức "0/30"** nhưng thẻ gói Free ghi **"50 lượt AI/tháng"** và "50 gợi ý AI/tháng". **Số 30 vs 50 không khớp** → gây mất tin cậy. Cần thống nhất con số (đây là lỗi cần fix trước cả khi bàn thẩm mỹ).

- **(P1) Nút "Nâng cấp" ở Pro (nền đậm) và Business (nền nhạt/outline)** khác nhau nhưng lý do không rõ. Nếu muốn đẩy Pro thì đúng, nhưng nên nhất quán: 1 nút primary (Pro), các nút khác secondary — hiện Business trông như bị "disabled".

- **(P1) Không có so sánh nhanh** giữa 3 gói khi tính năng chồng nhau. Cân nhắc thêm dòng khác biệt then chốt ("Từ Pro: có Cảnh báo review xấu") để người dùng thấy **lý do trả tiền**.

- **(P2)** Thanh tiến trình "Đã dùng 0%" khi rỗng nên có màu nhạt + text khích lệ *"Bạn còn nguyên hạn mức tháng này"*.

- **(P2)** Thêm toggle "Thanh toán tháng/năm (tiết kiệm X%)" — tăng chuyển đổi (khi triển khai thật).

---

### 2.6. Màn Cài đặt (`121926.png`) — F5 + hồ sơ

**Đang tốt:**
- Chia section rõ: **Hồ sơ · Tông giọng trả lời AI · Cảnh báo review xấu** — gom nhóm hợp lý.
- Tông giọng AI dạng 2 thẻ chọn (Thân thiện / Chuyên nghiệp) có mô tả + tick chọn → trực quan, đúng nhu cầu cá nhân hoá thương hiệu.
- Có ghi chú *"Email đăng nhập không tự đổi được — liên hệ quản trị viên nếu cần thay đổi"* → giải thích giới hạn rõ ràng.

**Cần cải thiện:**

- **(P1) Nút "Lưu tên hiển thị" và "Lưu tông giọng" đang màu nhạt/xám** trông như **disabled** dù có thể bấm được. → Khi có thay đổi chưa lưu, nút phải **primary (đậm)**; khi chưa đổi gì thì disabled thật. Trạng thái nút hiện gây mơ hồ nghiêm trọng.

- **(P1) Field Email ghi mờ giá trị gmail** trông như placeholder → dễ tưởng chưa nhập. Field bị khoá nên style **disabled rõ** (nền xám + icon khoá 🔒) + giữ chữ đậm hơn.

- **(P2) 2 thẻ tông giọng chỉ có 2 lựa chọn** — cân nhắc thêm ô "Tuỳ chỉnh" (nhập vài từ khoá thương hiệu) để tăng cá nhân hoá, hoặc 1 preview *"Xem thử AI trả lời"* ngay tại đây.

- **(P2) Section "Cảnh báo review xấu"** (Email + Chat id Telegram) — với non-tech, "Chat id Telegram" là rào cản. Thêm link *"Cách lấy Chat id (30 giây)"* hoặc nút hướng dẫn có ảnh.

- **(P2) Avatar chữ "n"** (chữ cái email) hơi lạnh — cho phép upload logo quán để tăng cảm giác sở hữu.

---

### 2.7. Màn Hướng dẫn (`121936.png`) & FAQ (`121946.png`)

Đây là **điểm sáng nội dung** của sản phẩm.

**Đang tốt:**
- Giọng văn đồng cảm, đúng đối tượng: *"viết cho người không rành công nghệ… bạn không thể làm hỏng gì cả"*.
- Mục lục 2 cột chia "Thiết lập lần đầu" / "Dùng hằng ngày & khi cần" — cấu trúc học tập tốt.
- FAQ mở đầu bằng khối *"Ba điều cần biết trước tiên"* (không đăng gì khi chưa duyệt · không giữ mật khẩu · không hợp đồng trói buộc) → **giải toả 3 nỗi sợ lớn nhất ngay lập tức**. Rất xuất sắc.

**Cần cải thiện:**

- **(P1 — tính hệ thống) Hai trang này dùng TOP-NAV** (logo trái, "Hướng dẫn / FAQ" giữa, user phải) **trong khi toàn bộ app dùng SIDEBAR.** → Khi bấm "Hướng dẫn" từ sidebar, user rơi vào layout khác → tưởng đã rời khỏi app. **Cần thống nhất:** hoặc nhúng Hướng dẫn/FAQ vào trong app shell (giữ sidebar), hoặc mở tab mới rõ ràng. Đây là lỗi nhất quán rõ nhất trong toàn bộ sản phẩm.

- **(P2) Mục lục chưa neo (anchor link)?** Đảm bảo bấm mục lục là nhảy tới đúng phần + có nút "về đầu trang".

- **(P2) Thiếu hình minh hoạ/ảnh chụp thao tác.** Đối tượng non-tech học bằng hình nhanh hơn chữ. Chèn screenshot có khoanh vùng cho mỗi bước quan trọng (nhất là "Thêm kênh Google/Facebook").

- **(P2)** Thêm ô tìm kiếm trong Hướng dẫn/FAQ + thanh "Bài viết này có hữu ích không? 👍👎".

---

### 2.8. Sidebar / Điều hướng (`image.png`)

**Đang tốt:**
- Logo + tên thương hiệu rõ; 5 mục chính (Tổng quan · Đánh giá · Kết nối · Gói & hạn mức · Cài đặt) + nhóm "Trợ giúp" (Hướng dẫn · FAQ) tách biệt hợp lý.
- Mục active có nền pill xanh nhạt + chấm chỉ báo → trạng thái rõ.
- Icon nhất quán phong cách line.

**Cần cải thiện:**

- **(P1) Chấm chỉ báo (dot) xuất hiện ở nhiều mục** (Kết nối, Gói & hạn mức, Cài đặt trong các ảnh) nhưng ý nghĩa không rõ — là "có việc cần làm" hay chỉ là trạng thái active? Cần quy ước: **dot = có việc cần chú ý**, và chỉ hiện khi thực sự có. Badge số "6" ở Đánh giá thì rõ nghĩa hơn nhiều — nên dùng badge số thay cho dot ở đâu đo đếm được.

- **(P2)** Sidebar chưa thấy footer user/menu đăng xuất trong ảnh sidebar (nằm ở top-right). Với non-tech, đặt "Đăng xuất / Tài khoản" ở cuối sidebar dễ tìm hơn.

- **(P2)** Cân nhắc thêm nút "Trợ giúp nhanh / Chat hỗ trợ" cố định — phù hợp lời hứa *"tụi mình chỉ tận nơi"*.

---

## 3. Vấn đề xuyên suốt hệ thống thiết kế (Design System)

Đây là các lỗi lặp lại nhiều màn — sửa 1 lần ở tầng component sẽ nâng chất lượng toàn app.

### 3.1. Trạng thái nút (Button states) — **P1, ưu tiên cao**
- Hiện nhiều nút primary bị tô **màu xanh nhạt trông như disabled** ("Lưu tên hiển thị", "Lưu tông giọng", "Đăng phản hồi", "Nâng cấp" của Business). Người dùng không phân biệt được "bấm được / không bấm được".
- **Chuẩn hoá 3 cấp:**
  - **Primary** (hành động chính): nền teal đậm, chữ trắng, đủ tương phản.
  - **Secondary** (phụ): viền teal, nền trắng.
  - **Disabled**: xám nhạt + con trỏ `not-allowed` + (nếu cần) tooltip lý do.
- Quy tắc: **mỗi khối chỉ có 1 nút primary**.

### 3.2. Empty states / trạng thái chưa có dữ liệu — **P0–P1**
- Các biểu hiện xấu hiện tại: "—", "0%", "No rating", biểu đồ toàn 0, "0/30".
- **Chuẩn hoá mẫu empty state:** icon minh hoạ nhẹ + 1 câu giải thích thân thiện + (nếu có) 1 CTA. Ví dụ điểm trung bình: *"Chưa có sao nào — điểm sẽ hiện khi khách để lại đánh giá có sao."*

### 3.3. Hiển thị dữ liệu review — **P0**
- Định nghĩa rõ 1 "review card" chuẩn dùng chung ở Dashboard + Hộp thư: **Tên khách · Sao (hoặc nhãn "Bình luận") · Nội dung trích · Kênh (icon Google/FB) · Thời gian · Trạng thái**.
- Bỏ "No rating" thô; comment FB → nhãn 💬 "Bình luận".

### 3.4. Nhất quán app shell (sidebar vs top-nav) — **P1**
- Thống nhất 1 khung điều hướng duy nhất cho toàn bộ trải nghiệm đăng nhập (kể cả Hướng dẫn/FAQ).

### 3.5. Ngôn ngữ tích cực / phi-đổ-lỗi — **P1**
- Tránh để các số 0 đứng trần ("0%", "0/6") tạo cảm giác thất bại. Kèm câu khích lệ hoặc CTA để biến "trống" thành "bước tiếp theo".

### 3.6. Chỉ báo & badge — **P2**
- Quy ước dứt khoát: **dot = có việc cần chú ý** (chỉ hiện khi có); **badge số = số việc tồn**; **active = nền pill**. Không lẫn lộn.

### 3.7. Typography & khoảng cách — **P2**
- Chuẩn hoá thang cỡ chữ (H1/H2/body/caption) và spacing (dùng thang 4/8px). Một số màn tiêu đề section đậm-nhạt chưa đồng đều; caption xám đôi chỗ tương phản hơi thấp (kiểm tra đạt WCAG AA ≥ 4.5:1).

### 3.8. Khả năng bấm của số liệu — **P2**
- KPI ở Dashboard/Kết nối nên là lối tắt: bấm số → tới danh sách đã lọc tương ứng.

---

## 4. Bảng tổng hợp ưu tiên

| # | Vấn đề | Màn | Ưu tiên | Tác động |
|---|--------|-----|:------:|----------|
| 1 | Nội dung review khó hiểu ("3 4", "No rating", tên = "ReviewRadar") | Hộp thư, Dashboard | **P0** | Hỏng công dụng cốt lõi, mất tin cậy |
| 2 | Mâu thuẫn hạn mức Free: 30 vs 50 lượt AI | Gói & hạn mức | **P0** | Sai lệch dữ liệu, mất tin cậy |
| 3 | Empty states trần trụi ("—", "0%", biểu đồ 0) | Dashboard | **P0** | Người mới hoang mang |
| 4 | Nút primary trông như disabled | Cài đặt, Hộp thư, Pricing | **P1** | Không rõ bấm được không |
| 5 | Sidebar (app) vs top-nav (Hướng dẫn/FAQ) không nhất quán | Hướng dẫn, FAQ | **P1** | Tưởng rời khỏi app |
| 6 | 2 banner onboarding chiếm nửa màn | Dashboard | **P1** | Rối, đẩy nội dung chính xuống |
| 7 | Chỉ số "Tuần trước / mũi tên" mơ hồ | Dashboard | **P1** | Hiểu sai xu hướng |
| 8 | Nút "Gợi ý bằng AI" chưa nổi bật | Hộp thư | **P1** | Chưa đẩy được tính năng bán hàng chính |
| 9 | 2 nút đăng nhập cùng độ đậm | Đăng nhập | **P1** | Phân vân lựa chọn |
| 10 | Google Business thiếu logo / thẻ trống bất đối xứng | Kết nối | **P1** | Trông như lỗi/placeholder |
| 11 | Field email khoá trông như placeholder | Cài đặt | **P1** | Tưởng chưa nhập |
| 12 | Ý nghĩa dot ở sidebar không rõ | Sidebar | **P1** | Nhiễu tín hiệu |
| 13 | Nút đăng nhập / value panel tĩnh, thiếu proof | Đăng nhập | **P2** | Giảm thuyết phục |
| 14 | Thiếu so sánh gói / toggle tháng-năm | Pricing | **P2** | Giảm chuyển đổi |
| 15 | Thiếu hình minh hoạ trong Hướng dẫn/FAQ | Hướng dẫn, FAQ | **P2** | Non-tech học chậm hơn |
| 16 | "Chat id Telegram" thiếu hướng dẫn lấy | Cài đặt | **P2** | Rào cản thiết lập cảnh báo |
| 17 | Tông giọng AI chỉ 2 lựa chọn, không preview | Cài đặt | **P2** | Cá nhân hoá hạn chế |
| 18 | KPI chưa bấm được thành lối tắt | Dashboard, Kết nối | **P2** | Bỏ lỡ điều hướng nhanh |

---

## 5. Lộ trình đề xuất (theo đợt)

**Đợt A — "Sửa niềm tin" (1–2 ngày, làm ngay):** #1, #2, #3
→ Đây là các lỗi khiến sản phẩm **trông như bản demo lỗi**. Sửa xong, cảm nhận "đáng tin" tăng ngay lập tức.

**Đợt B — "Chuẩn hoá hệ thống" (2–4 ngày):** #4, #5, #6, #7, #12 + mục 3.1/3.2/3.4/3.6
→ Thống nhất button, empty state, app shell, chỉ báo. Sửa ở tầng component → lan toả toàn app.

**Đợt C — "Đẩy giá trị & chuyển đổi" (2–3 ngày):** #8, #9, #10, #11, #14, #18
→ Làm nổi AI, tối ưu đăng nhập & pricing, biến KPI thành lối tắt.

**Đợt D — "Chăm sóc & giữ chân" (linh hoạt):** #13, #15, #16, #17 + mục 3.7
→ Proof đăng nhập, minh hoạ hướng dẫn, cá nhân hoá, tinh chỉnh typography/a11y.

---

## 6. Điểm số nhanh (tham khảo, thang 5)

| Tiêu chí | Điểm | Ghi chú ngắn |
|----------|:----:|-------------|
| **Tiện lợi (usability)** | 3.5/5 | Luồng đúng, nhưng dữ liệu review khó hiểu & empty state kéo điểm xuống |
| **Thẩm mỹ (visual)** | 4/5 | Bảng màu & bố cục sạch đẹp; vướng ở trạng thái nút & thẻ trống |
| **Tính hệ thống (consistency)** | 3/5 | Lỗi lớn: sidebar vs top-nav; button state; ý nghĩa dot dao động |
| **Thu hút user (engagement)** | 4/5 | Nội dung/giọng văn **rất mạnh**; cần đẩy AI & proof để bứt lên |

**Nhận định tổng:** ReviewRadar có **nền tảng UX tốt và một "linh hồn" nội dung hiếm có** (đồng cảm với chủ quán non-tech). Rào cản lớn nhất hiện nay **không phải thẩm mỹ mà là niềm tin vào dữ liệu** — các con số/nhãn trống và mâu thuẫn khiến sản phẩm trông như bản thử. Xử lý gọn Đợt A + B là có thể nâng cảm nhận từ "demo" lên "sản phẩm thật đáng dùng".

---

*Review thực hiện dựa trên 9 ảnh chụp giao diện. Các đề xuất tập trung thuần UX/UI, không đụng tới các ràng buộc kiến trúc/bảo mật đã chốt của dự án.*
