# SPEC B6 — Thanh toán & Subscription (ReviewRadar)

> **Trạng thái:** BACKLOG — chỉ khởi động khi **Tuần 2 có tín hiệu trả tiền thật** (quán hỏi giá, hỏi hoá đơn, hỏi khi nào phải trả). Không build trước khi có tín hiệu.
>
> **Phạm vi MVP kiếm tiền:** subscription theo tháng cho 1 org = 1 quán. Chưa làm usage-based, chưa multi-quán/1 hoá đơn, chưa proration phức tạp.
>
> **Nguyên tắc số 1:** `pricing > cost` (`04` §5). Mỗi gói bán ra phải cao hơn chi phí biến đổi thực (AI + hạ tầng phân bổ) một biên đủ dày để không lỗ khi khách dùng chạm trần quota.

---

## 1. Vì sao nguyên tắc `pricing > cost` là ràng buộc cứng

Chi phí biến đổi lớn nhất mỗi org là **quota AI** (mỗi câu trả lời AI = 1 lần gọi LLM). Nếu định giá dưới chi phí khi khách dùng hết quota, càng nhiều khách càng lỗ.

**Công thức trần chi phí AI mỗi gói/tháng:**

```
cost_ai(gói) = hạn_mức_AI(gói) × đơn_giá_1_câu_AI
pricing(gói) ≥ cost_ai(gói) + cost_hạ_tầng_phân_bổ + biên_an_toàn
```

Trong đó `hạn_mức_AI` lấy từ **nguồn duy nhất** `src/billing/plans.ts` (`PLANS`), khớp bảng ánh xạ ở `02` §gói-&-hạn-mức:

| Gói (BillingPlan) | Hạn mức AI/tháng | Ghi chú |
|---|---|---|
| `free` | 30 | Gói dùng thử, không thu tiền |
| `pro` | 1.500 | Gói bán chính |
| `business` | 5.000 | Gói quán nhiều bài/nhiều chi nhánh nhỏ |

> ⚠️ **Đơn giá 1 câu AI** phụ thuộc model (`AI_MODEL`) và độ dài prompt/response thực tế — **phải đo lại** từ `AiUsage` production trước khi chốt giá, không đoán. Đây là input bắt buộc trước khi ký số vào bảng giá §2.

**Quy tắc an toàn khi thiết kế giá:**
- Tính chi phí ở **kịch bản khách dùng CHẠM TRẦN quota**, không phải mức trung bình. Khách trả tiền có xu hướng dùng nhiều hơn free.
- Cộng thêm chi phí hạ tầng cố định phân bổ (Railway + Neon + Upstash + Resend) chia cho số org trả tiền dự kiến.
- Cộng biên an toàn ≥ 30% để chịu biến động tỷ giá (Anthropic tính USD) và tăng giá nền tảng.

---

## 2. Bảng giá đề xuất (khung — điền số sau khi đo `AiUsage`)

> Đây là **khung** để điền, không phải giá chốt. Chốt sau khi có `đơn_giá_1_câu_AI` thực đo + tín hiệu sẵn-lòng-trả từ 5 quán onboard.

| Gói | Giá/tháng (VND) | Hạn mức AI | Đối tượng | Ràng buộc `pricing>cost` |
|---|---|---|---|---|
| **Free** | 0 | 30 câu | Quán thử, quán siêu nhỏ | Chấp nhận lỗ có kiểm soát (trần 30 câu → chi phí chặn trên) |
| **Pro** | `___` | 1.500 câu | Quán 1 cơ sở dùng đều | Giá ≥ 1.500 × đơn_giá + hạ_tầng + 30% |
| **Business** | `___` | 5.000 câu | Quán nhiều bài/khuyến mãi liên tục | Giá ≥ 5.000 × đơn_giá + hạ_tầng + 30% |

**Gợi ý neo giá (tham khảo thị trường SaaS F&B VN, cần xác thực):**
- Pro rơi khoảng vài trăm nghìn/tháng — đủ rẻ để chủ quán không-tech quyết nhanh, đủ cao để phủ chi phí + biên.
- Business gấp ~2.5–3× Pro (khớp tỷ lệ quota 5.000/1.500 ≈ 3.3×), giảm nhẹ để tạo động lực nâng gói.

---

## 3. Enum gói — giữ `OrgPlan` vs `BillingPlan` TÁCH (P2-2, cố ý)

> ⚠️ Đây là bẫy dễ "sửa nhầm cho gọn". **Không hợp nhất hai enum.** Sự tách là cố ý (`02` §gói-&-hạn-mức, `04` §4).

| `Org.plan` (key) | Thuộc enum | Rank | AI/tháng |
|---|---|---|---|
| `free` | OrgPlan **và** BillingPlan | 0 | 30 |
| `basic` | **chỉ** OrgPlan (gói cũ/seed) | 1 | 300 |
| `pro` | OrgPlan **và** BillingPlan (trùng tên) | 2 | 1.500 |
| `business` | **chỉ** BillingPlan | 3 | 5.000 |

**Luật vàng khi code B6:**
- `ChangePlanDto` (billing) **chỉ nhận** `BillingPlan` = `free` \| `pro` \| `business`. **Không** cho chọn `basic` — `basic` là di sản OrgPlan, không bán qua billing.
- Đổi gói qua billing ghi thẳng `BillingPlan` vào `Org.plan` (cột giữ hợp của cả hai tập tên).
- Gói lạ trong `Org.plan` → `aiQuotaFor`/`planRank` **fail-closed về `free`** (không phát quota cao ngoài ý muốn).
- Mọi so sánh gói đi qua `plans.ts` (`aiQuotaFor` / `planRank` / `isKnownPlan`) — **cấm** rải `plan === 'pro'` khắp code.
- **Ánh xạ `OrgPlan ⇄ BillingPlan` chính là hạng mục P2-2** (`02` §L67) — làm một hàm map tập trung, có test, đừng ánh xạ ad-hoc từng chỗ.

---

## 4. Schema đề xuất (expand-only, backward-compatible)

> ⚠️ Theo luật đổi schema production (`02` §luật + `05` §7): **chỉ expand**. Thêm bảng mới + cột nullable. **Không** đổi tên / **không** thêm NOT NULL lên bảng có data trong 1 lần deploy. `Org.plan` giữ nguyên, không đụng.

### 4.1 Bảng `Subscription` (mới)

| Cột | Kiểu | Ràng buộc | Ghi chú |
|---|---|---|---|
| `id` | uuid | PK | |
| `orgId` | uuid | FK → Org, **unique** | 1 org = tối đa 1 subscription active |
| `plan` | text | | Giá trị `BillingPlan` (`pro`/`business`); `free` không cần row |
| `status` | enum | | `active` \| `past_due` \| `canceled` \| `pending` |
| `currentPeriodStart` | timestamptz | nullable | |
| `currentPeriodEnd` | timestamptz | nullable | mốc hết hạn chu kỳ → hạ về free nếu không gia hạn |
| `provider` | text | | `vnpay` \| `momo` \| `payos` |
| `cancelAtPeriodEnd` | boolean | default false | huỷ nhưng dùng hết chu kỳ |
| `createdAt`/`updatedAt` | timestamptz | | |

> **Không dùng `onDelete: Cascade` xoá lịch sử.** Tương tự triết lý Connection (`Review.connectionId onDelete: Restrict`), giữ lịch sử để đối soát — huỷ = đổi `status`, không xoá row.

### 4.2 Bảng `Payment` (mới — nhật ký giao dịch, append-only)

| Cột | Kiểu | Ràng buộc | Ghi chú |
|---|---|---|---|
| `id` | uuid | PK | |
| `orgId` | uuid | FK → Org | |
| `subscriptionId` | uuid | FK → Subscription, nullable | null nếu thanh toán lẻ |
| `provider` | text | | `vnpay`/`momo`/`payos` |
| `providerTxnId` | text | **unique** (nullable) | mã giao dịch phía cổng — **chống ghi trùng khi webhook bắn lại** |
| `amount` | integer | | VND, số nguyên (không float tiền tệ) |
| `currency` | text | default `VND` | |
| `status` | enum | | `pending` \| `succeeded` \| `failed` \| `refunded` |
| `planApplied` | text | nullable | gói được kích hoạt sau khi trả |
| `rawPayload` | jsonb | nullable | lưu payload gốc để đối soát/tranh chấp |
| `paidAt` | timestamptz | nullable | |
| `createdAt` | timestamptz | | |

**Chỉ số quan trọng:** `providerTxnId` unique → **idempotent** khi cổng gọi callback/IPN nhiều lần. Đây là điểm chống double-charge / double-upgrade sống còn.

### 4.3 Không đụng `Org`
`Org.plan`, `Org.aiQuotaUsed`, `Org.aiQuotaResetAt` giữ nguyên. Lazy reset quota (đọc quota mà mốc cũ hơn 00:00 ngày 1 giờ VN → reset trước) vẫn là cơ chế hiện hữu — B6 chỉ **đổi giá trị `Org.plan`** khi thanh toán thành công, phần quota tự chảy theo `plans.ts`.

---

## 5. Luồng thanh toán (subscription tháng, cổng nội địa)

```
1. Chủ quán ở FE bấm "Nâng gói Pro"
     └─ ALLOW_SELF_UPGRADE mặc định CHẶN. Bật cờ này (hoặc admin duyệt) mới cho tự nâng.
2. BE tạo Payment(status=pending) + gọi cổng tạo link/QR thanh toán
     └─ trả về redirect URL (VNPay/MoMo) hoặc QR (PayOS)
3. Khách thanh toán trên cổng (app ngân hàng / ví)
4. Cổng gọi IPN/webhook về BE  ──► endpoint public, verify CHỮ KÝ theo chuẩn từng cổng
     └─ tra Payment theo providerTxnId (idempotent), cập nhật status=succeeded
     └─ tạo/gia hạn Subscription(status=active, currentPeriodEnd = +1 tháng)
     └─ set Org.plan = planApplied (BillingPlan) — đi qua map P2-2
5. Khách được redirect về returnUrl → FE hiển thị "Đã nâng cấp"
6. Cron kiểm hạn: Subscription.currentPeriodEnd < now & chưa gia hạn → hạ Org.plan về free
```

**⚠️ Chốt kiến trúc quan trọng — cron chạy trên 1 instance duy nhất:**
Việc "kiểm hạn & hạ gói" ở bước 6 chạy trong cùng process `node dist/main`. **KHÔNG bật autoscale Railway** (`05` §0) — nhiều instance sẽ chạy cron trùng → hạ/gia hạn trùng. Ràng buộc này đã đúng với SyncWorker/AlertsWorker, B6 không được phá.

**Nguồn tin cậy = IPN/webhook, KHÔNG phải returnUrl.** Khách có thể đóng trình duyệt trước redirect. Kích hoạt gói **chỉ dựa trên IPN đã verify chữ ký**, returnUrl chỉ để hiển thị UX.

---

## 6. So sánh cổng thanh toán nội địa: VNPay vs MoMo vs PayOS

> Ưu tiên cổng **nội địa** hơn Stripe: khách F&B VN quen QR ngân hàng/ví, Stripe không hỗ trợ tốt thẻ nội địa & thu VND, phí ngoại tệ + pháp lý phức tạp.

| Tiêu chí | **VNPay** | **MoMo** | **PayOS** |
|---|---|---|---|
| Phương thức | QR + thẻ ATM nội địa + Internet Banking + thẻ quốc tế | Ví MoMo + QR + thẻ liên kết | QR chuyển khoản ngân hàng (VietQR) |
| Độ phủ người dùng | Rất rộng (mọi ngân hàng) | Rộng (tệp ví trẻ) | Rộng (ai có app ngân hàng) |
| Tích hợp kỹ thuật | Truyền thống, tài liệu hơi nặng, cần hợp đồng doanh nghiệp | SDK/API khá rõ, cần đăng ký merchant | **API hiện đại, tài liệu dev-friendly, onboard nhanh** |
| Hợp đồng/pháp lý | Cần pháp nhân + hợp đồng | Cần pháp nhân + hợp đồng | Nhẹ nhàng hơn, hợp startup nhỏ |
| Webhook/IPN | Có (verify checksum) | Có (verify signature) | Có (verify signature) |
| Phù hợp giai đoạn này | Khi đã có nhiều khách, cần độ phủ tối đa | Khi tệp khách trẻ, thanh toán ví | **MVP kiếm tiền đầu tiên — tích hợp nhanh nhất** |

**Khuyến nghị:** khởi đầu **PayOS** (tích hợp nhanh, phù hợp startup 1 người, QR ngân hàng phổ cập), thiết kế lớp `PaymentProvider` **trừu tượng hoá** để thêm VNPay/MoMo sau bằng 1 adapter mà không đụng luồng lõi.

> **Cần xác thực trước khi chốt:** phí giao dịch %, thời gian đối soát, yêu cầu pháp nhân, hạn mức của từng cổng ở thời điểm 2026 — số liệu thị trường thay đổi, phải kiểm trực tiếp trên trang cổng + hợp đồng.

---

## 7. Bảo mật & vận hành (bắt buộc)

- [ ] Verify **chữ ký/checksum** mọi IPN theo đúng chuẩn cổng — không tin payload trần.
- [ ] `providerTxnId` **unique** → idempotent, chống double-apply khi cổng bắn lại.
- [ ] Số tiền lưu **integer VND**, không float.
- [ ] Secret cổng để trong env (như `FB_APP_SECRET`), không commit; xoay được mà không phá dữ liệu cũ.
- [ ] Endpoint IPN public nhưng chỉ nhận từ cổng đã verify — không mở logic nâng gói cho request thường.
- [ ] Migration `Subscription`/`Payment` là **expand-only**, deploy theo đúng runbook (`OPS-tuan-1-go-live.md` mục 1): `DIRECT_URL` inline từ dev/CI.
- [ ] Giữ `ALLOW_SELF_UPGRADE` mặc định chặn cho tới khi luồng thanh toán được kiểm live đầy đủ.

---

## 8. Định nghĩa "xong" cho B6

1. Chủ quán nâng Pro/Business qua PayOS thật, tiền vào, `Org.plan` đổi đúng, quota nhảy theo `plans.ts`.
2. IPN idempotent (bắn lại 3 lần chỉ apply 1 lần).
3. Hết chu kỳ không gia hạn → tự hạ về free (cron 1-instance).
4. `OrgPlan ⇄ BillingPlan` map tập trung, có test (P2-2).
5. Không hợp nhất 2 enum; không rải `plan === 'pro'`; gói lạ fail-closed về free.

---

*Đây là spec để build KHI có tín hiệu trả tiền (Tuần 3). Trước đó: đo `đơn_giá_1_câu_AI` thực từ `AiUsage` và điền số vào §2.*
