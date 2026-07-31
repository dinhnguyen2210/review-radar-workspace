# Review kiến trúc ReviewRadar — Fix & Improve

> Phạm vi: review 7 tài liệu kiến trúc (README + 01–06) + ảnh sidebar.
> Ngày review: 2026-06-26. Mục tiêu: chỉ ra chỗ cần sửa, đề xuất cải thiện,
> xếp ưu tiên P0/P1/P2.
>
> **Lưu ý quan trọng:** đây là review *tài liệu*, không phải review code. Nhiều
> điểm dưới đây có thể đã đúng trong code — nếu vậy thì vấn đề là **tài liệu
> chưa nói rõ** (bản thân nó cũng là một loại nợ). Mỗi mục ghi rõ "cần xác minh
> trong code" khi cần.

---

## 0. Đánh giá tổng quan

Bộ tài liệu thuộc nhóm **hiếm và chất lượng cao**: giải thích "vì sao" chứ không
chỉ "cái gì", ghi lại các bẫy đã trả giá để biết (recharts + Fragment, filter=stream
tự-reply, orgId trong unique key, BYPASSRLS...), và cột trạng thái phản ánh code
thật thay vì kế hoạch. Kiến trúc đa-tenant với RLS fail-closed, token mã hoá
AES-256-GCM, provider adapter, kiểm quota AI trước khi gọi LLM — đều là quyết định
đúng và trưởng thành.

Vì nền tảng đã tốt, review này tập trung vào **ba nhóm rủi ro còn lại**:

1. **Rủi ro vận hành do "worker chung process API"** — điểm yếu kiến trúc lớn nhất.
2. **Khoảng trống bảo mật đã tự nhận nhưng chưa có mốc** (OAuth state/CSRF, secret đã lộ).
3. **Quy trình thủ công dễ lệch âm thầm** (contract FE↔BE, migration production).

Điểm số theo khía cạnh (1–5):

| Khía cạnh | Điểm | Ghi chú |
|---|---|---|
| Thiết kế DB & đa-tenant | 5 | RLS + FORCE + fail-closed, unique key có orgId, index đúng mục đích |
| Mô hình bảo mật (dữ liệu) | 4 | Token mã hoá, SSO qua fragment, CSP tốt. Trừ điểm: OAuth CSRF, secret đã lộ |
| Kiến trúc process/scale | 2.5 | Worker chung process API là nợ kiến trúc nghiêm trọng nhất |
| Tính nhất quán tài liệu | 4 | Rất nhất quán; vài chỗ lệch nhỏ (xem §5) |
| Kiểm thử & CI | 3 | BE mạnh (>300 test), FE không unit test, RLS chưa auto-test, CI không chặn |
| Vận hành / deploy | 3.5 | Quy trình rõ nhưng nhiều bước thủ công dễ quên (contract copy, migration) |

---

## P0 — Cần xử lý sớm (rủi ro cao / có thể gây mất dữ liệu hoặc lỗ bảo mật)

### P0-1. Worker chạy chung process với API — rủi ro vận hành nền tảng
**Loại: Fix (kiến trúc).**

Cron producer + SyncWorker + AlertsWorker chạy **chung một process** `node dist/main`
(01 §Kiến trúc process; 05 §1). Đây là quyết định gọn cho MVP nhưng kéo theo chuỗi hệ quả:

- **Không scale độc lập.** Khi sync nặng (nhiều connection, nhiều comment Facebook), CPU/event-loop
  của worker sẽ **làm chậm hoặc chặn request API** cho người dùng đang thao tác. Với Node
  single-thread, một vòng sync xử lý JSON lớn / vòng lặp upsert đủ để tăng p99 latency của API.
- **Restart/deploy làm gián đoạn cả hai.** Mỗi lần deploy API là cả cron + worker cùng chết
  và khởi động lại — đúng lúc này là nguồn gốc của "cron 00:00 bị miss" mà tài liệu đã phải
  vá bằng *lazy reset* (02 §Org; 03 §5). Lazy reset là workaround tốt, nhưng nó là **triệu chứng**
  của mô hình process này.
- **Nhiều instance = cron chạy trùng.** Nếu Railway scale API lên 2 instance (dù chỉ để HA),
  cron `@nestjs/schedule` sẽ **bắn trên mọi instance** ⇒ mỗi vòng `sync-all` enqueue trùng.
  BullMQ `jobId` theo connection chặn được job trùng ở tầng queue, nhưng **producer vẫn chạy N lần**.
  → **Cần xác minh:** hiện có đang cố định 1 instance không? Nếu có, hãy ghi rõ ràng buộc "API
  KHÔNG được scale >1 instance khi worker còn chung process" vào 05 (đây là footgun vận hành).

**Đề xuất (theo mức độ):**
- *Ngắn hạn (ghi tài liệu, ~0 công):* Thêm mục cảnh báo vào 05 §1: "API bị khoá ở 1 instance vì
  cron/worker chung process. Muốn HA phải tách worker trước." Đây là P0 vì nếu ai đó vô tình
  bật autoscale, hậu quả là job trùng + double alert.
- *Trung hạn (công M):* Tách một entry `dist/worker.js` (import chỉ SyncModule + AlertsModule + schedule),
  còn `dist/main.js` bỏ schedule. Procfile/Railway thêm một service worker riêng. Tài liệu 01 nói
  "Procfile/docker-compose cố ý không có worker entry" — đây chính là chỗ nên đảo lại khi có
  tải thật. Chi phí Railway tăng 1 service, đổi lại API và sync không giành CPU của nhau.
- *Chống cron-trùng ngay cả khi 1 process:* dùng BullMQ **repeatable job** (queue tự lên lịch)
  thay cho `@nestjs/schedule` in-process. Repeatable job dedupe theo `repeat.key` ⇒ dù nhiều
  instance cũng chỉ một lịch. Đây là cách chuẩn để cron an toàn với >1 instance.

### P0-2. Secret DB đã lộ trong lịch sử chat — cần xác nhận đã rotate
**Loại: Fix (bảo mật).**

05 §7 ghi: *"Mật khẩu DB đã từng lộ trong lịch sử chat phiên 2026-07-09. Nếu chưa rotate thì
nên rotate."* Chữ "nếu chưa" cho thấy **chưa chắc đã rotate**. Đây là P0 tuyệt đối:

- Mật khẩu lộ + repo có git history chứa nó ⇒ bất kỳ ai có bản clone cũ đều có credential.
- **Hành động:** (1) rotate password DB ngay trên Neon; (2) cập nhật `DATABASE_URL` (Railway)
  và mọi nơi dùng `DIRECT_URL`; (3) ghi ngày rotate vào 05 §7 thay cho câu điều kiện "nếu chưa";
  (4) xác nhận `neondb_owner` (BYPASSRLS) **không** được dùng ở runtime — chỉ `app_user`.
- Tài liệu cũng nên bổ sung: kiểm tra **các secret khác** có thể đã lộ chung phiên đó
  (`ENCRYPTION_KEY`, `JWT_SECRET`). ⚠️ Đặc biệt `ENCRYPTION_KEY`: nếu lộ, người có DB dump
  giải mã được toàn bộ token OAuth. Nhưng rotate `ENCRYPTION_KEY` là thao tác **không hoàn tác**
  (05 §7) làm chết mọi kết nối — cần cân nhắc, không rotate mù.

### P0-3. Luồng OAuth thiếu tham số `state` — CSRF / authorization-code injection
**Loại: Fix (bảo mật).**

05 §8 và B7 liệt kê "OAuth `state`/chống CSRF" là **cố ý hoãn vì cần session store**. Với một
sản phẩm đã đăng review thật lên Google/Facebook thay mặt chủ quán, đây **không nên** ở diện hoãn:

- Không có `state`, luồng `GET /connections/{google,facebook}/oauth/callback` dễ bị **login CSRF /
  code injection**: kẻ tấn công ép victim hoàn tất callback với `code` của *tài khoản kẻ tấn công*,
  hoặc ngược lại gắn kết nối của victim vào org kẻ tấn công.
- Lý do hoãn ("cần session store") **không còn đúng**: hệ thống đã có Redis (Upstash) và bảng
  `FacebookAuthSession`/`GoogleAuthSession` với `expiresAt`. `state` chỉ cần một giá trị ngẫu nhiên
  ký/lưu 30 phút — chính là vòng đời phiên OAuth đang có. Chi phí thấp, có sẵn hạ tầng.
- **Đề xuất:** sinh `state = random`, lưu kèm phiên OAuth (hoặc Redis key TTL 10 phút, gắn userId+orgId),
  verify ở callback, dùng một lần. Nâng từ B7 lên P0. Kèm PKCE cho Google là một cộng thêm nhỏ.

### P0-4. Không có audit log cho thao tác thay mặt người dùng
**Loại: Improve → nâng mức (bảo mật/vận hành).** *(P0 khi có khách thật; hiện P1.)*

B5/04 §3 ghi audit log "cố ý hoãn". Với MVP không khách thì chấp nhận được, nhưng hệ thống này
**đăng nội dung công khai thay mặt chủ quán** (reply lên Google/Facebook) và **giữ token nền tảng**.
Khi có khách thật, thiếu audit log nghĩa là không trả lời được "ai/khi nào đã đăng câu này",
"kết nối bị ngắt lúc nào, do ai". Đề xuất: ngay từ giờ ghi log tối thiểu (append-only) cho 4 sự kiện
nhạy cảm: connect, disconnect, post reply, đổi org settings. Rẻ nếu làm sớm, đắt nếu làm sau.

---

## P1 — Nên xử lý (rủi ro trung bình / chất lượng / lệch âm thầm)

### P1-1. Contract FE↔BE thủ công 4 bước — CI không bắt được bước copy bị quên
**Loại: Fix (quy trình / an toàn kiểu).**

01 mô tả quy trình đồng bộ contract 4 bước: sửa `CONTRACT-API.md` → `openapi:gen` (BE) →
**copy `openapi.json` sang FE** → `types:gen` (FE). Rủi ro cốt lõi: **bước copy là thủ công và
CI không phát hiện nếu quên** ⇒ FE build bằng types cũ, lệch với BE, lỗi chỉ lộ ở runtime.

E4 (06 §E4) cho thấy đây **không phải rủi ro lý thuyết**: chính typecheck FE đã bắt được fixture
thiếu field mới — nhưng đó là vì lần đó có copy. Lần quên copy sẽ không có gì bắt.

**Đề xuất:**
- *Rẻ nhất:* thêm một CI check ở FE (hoặc root) tự chạy `openapi:gen` từ BE rồi `diff` với
  `openapi.json` đang commit ở FE. Khác nhau ⇒ CI đỏ. Không cần quyền Pro (chỉ là job, không phải
  required-check), phù hợp mô hình "CI-as-signal" đang dùng (05 §5).
- *Tốt hơn:* để FE `types:gen` đọc thẳng openapi.json từ submodule/đường dẫn tương đối tới BE thay
  vì bản copy — loại bỏ hẳn bước copy. Vì là mono-workspace 3 repo, submodule đã có sẵn con trỏ.
- Ghi rõ trong CONTRACT-API.md: "openapi.json ở FE là **sinh ra**, không sửa tay; nguồn sự thật là BE".

### P1-2. `ChannelInterest` có orgId nhưng chưa bật RLS — lệch chuẩn tự-nhận
**Loại: Fix (bảo mật/nhất quán).**

B1/02 §5 thừa nhận `ChannelInterest` có `orgId` mà **chưa** bật RLS, gọi là "lệch chuẩn, độ nhạy
thấp". Vấn đề không phải độ nhạy dữ liệu (đúng là thấp — chỉ là phiếu "quan tâm kênh"), mà là
**phá vỡ bất biến kiến trúc**: chuẩn của hệ thống là "mọi bảng có orgId đều RLS+FORCE fail-closed".
Một ngoại lệ chưa-có-lý-do làm cho quy tắc "có orgId ⇒ có RLS" không còn dùng để tự kiểm được nữa.

**Đề xuất:** bật RLS+FORCE cho `ChannelInterest` cho đồng bộ (một policy `orgId = current_setting`,
y hệt 5 bảng kia). Công gần như bằng 0, xoá được một dòng nợ. Nếu **cố ý** không bật (ví dụ query
tổng hợp toàn hệ thống ở C13 cần đọc chéo org), thì phải ghi lý do đó ra 02 §5 thay vì để "lệch chuẩn".
→ C13 dùng `forSystem()` được, nên lý do "cần đọc chéo" không đứng vững ⇒ nghiêng về **bật RLS**.

### P1-3. Access token JWT 15 phút không thể thu hồi giữa chừng
**Loại: Improve (bảo mật).**

05 §8 ghi "refresh + thu hồi JWT access token" hoãn ⇒ nếu access token bị lộ (XSS lấy từ
localStorage), nó **hợp lệ tới 15 phút** dù đã đổi mật khẩu / ngắt phiên. Kết hợp với việc token
để ở **localStorage** (bề mặt XSS lớn hơn cookie httpOnly), cửa sổ 15 phút là rủi ro thật.

**Đề xuất (không cần đảo kiến trúc):**
- Thêm `tokenVersion` (int) trên `User`; nhúng vào JWT; middleware so version. Đổi mật khẩu /
  "đăng xuất mọi thiết bị" ⇒ tăng version ⇒ mọi access token cũ chết ngay. Rẻ, không cần
  denylist Redis.
- Giữ 15 phút nhưng cân nhắc rút xuống 5–10 phút cho hành động nhạy cảm.
- Ghi rõ đây là đánh đổi có ý thức: localStorage chọn vì FE/BE khác domain (03) — hợp lý, nhưng
  nên nêu **kế hoạch về cùng domain cha** để sau này chuyển được sang cookie httpOnly (đã ghi ở 05 §8,
  tốt — chỉ cần một mốc thời gian).

### P1-4. Frontend không có unit test + không Prettier
**Loại: Improve (chất lượng).**

B3/04 §3: FE chỉ có lint + typecheck + Playwright E2E, **không unit test**; 01 ghi **không Prettier**
(format tay). Logic FE giờ **không tầm thường**: sắp xếp null-xuống-cuối, ghim `?open=` chống StrictMode
double-effect, delta tuần so `n-2` với `n-3`, mẫu số tỉ lệ phản hồi khác nhau (06 §E). Những logic
này **rất dễ hồi quy** và E2E không cover hết được các nhánh.

**Đề xuất:**
- Thêm Vitest cho các hàm thuần: `lib/weekly-trend.ts` (`compareLastCompleteWeek`), logic sort/filter
  client-side ở dashboard tabs, mapping mã lỗi i18n. Đây là chỗ ROI cao nhất — hàm thuần, dễ test,
  hay đổi.
- Thêm Prettier (+ `format:check` trong CI-as-signal). Format tay trên 3 repo là nguồn diff nhiễu
  và bất đồng phong cách. Chi phí một lần (`prettier --write .`), lợi ích lâu dài. Đây là thứ rẻ
  nhất trong toàn bộ danh sách mà giá trị nhất quán cao.

### P1-5. RLS chưa có test tự động — chỉ `verify:rls` thủ công
**Loại: Improve (bảo mật/kiểm thử).**

B2/02: RLS kiểm bằng `npm run verify:rls` chạy tay, PASS 5/5 ở staging 2026-07-26. RLS là **lá chắn
cách ly tenant** — thứ tuyệt đối không được hồi quy âm thầm. Kiểm tay nghĩa là mỗi migration mới
thêm bảng có orgId, người ta phải nhớ chạy lại; quên là RLS có thể thiếu mà không ai biết.

**Đề xuất:** đưa `verify:rls` (hoặc bản Jest tương đương dùng transaction rollback trên DB test)
vào bộ Jest >300 test đang có, chạy trong CI. Thêm một test *âm*: nối bằng role không set
`app.current_org` ⇒ phải thấy 0 row (fail-closed). Và một test bất biến: "mọi bảng có cột `orgId`
đều có `rowsecurity=true và relforcerowsecurity=true`" — test này sẽ **tự động** bắt trường hợp
P1-2 (ChannelInterest) và mọi bảng orgId tương lai bị quên bật RLS. Đây là cách biến quy tắc thành
bảo đảm.

### P1-6. `filter=stream` (C2b) — vòng lặp AI tự trả lời chính mình
**Loại: Fix (nghiệp vụ, phòng ngừa) — ghi để không quên khi làm C2b.**

06 §C2b đã nêu bẫy rất chuẩn: bật `filter=stream` để lấy reply lồng nhau sẽ kéo về **chính câu
reply mà ReviewRadar vừa đăng** ⇒ AI soạn trả lời cho câu trả lời của chính nó ⇒ vòng lặp tự sinh.
Tài liệu đã ghi cách chặn (`from.id === pageId` ⇒ bỏ qua). Bổ sung phòng thủ nhiều lớp:

- Không chỉ dựa vào lọc `pageId` ở tầng fetch. Thêm **bất biến ở tầng ghi**: khi tạo `Reply` với
  `mode='posted'`, lưu `externalId` của comment vừa đăng; bước sync **bỏ qua mọi externalId đã tồn
  tại như một Reply đã đăng**. Hai lớp (from.id + externalId-đã-đăng) an toàn hơn một.
- Bắt buộc test hồi quy đúng tình huống này *trước khi* bật `filter=stream` production (đã ghi — giữ nguyên).

### P1-7. Độ trễ đồng bộ 15 phút — trải nghiệm cảnh báo review xấu
**Loại: Improve (nghiệp vụ).**

Giá trị cốt lõi của sản phẩm là **cảnh báo review xấu nhanh** để chủ quán xử lý khủng hoảng. Nhưng
với polling cron `*/15`, một review 1-sao có thể **chờ tới 15 phút** mới được cảnh báo (04 §4.3).
Với F&B, 15 phút có thể là lúc khách đã đăng thêm/lan truyền. Webhook (C5) không chỉ là "nice to have"
mà **chạm thẳng vào lời hứa giá trị**.

**Đề xuất:** nâng C5 (webhook Facebook) trong thứ tự ưu tiên — hiện xếp "đầu tư lớn hơn" (06 §D).
Xét từ góc "sản phẩm cảnh báo nhanh", nó nên đứng trước vài feature tiện ích. Google Business Profile
không có webhook review tương đương ⇒ vẫn phải polling cho Google, nhưng có thể **rút `SYNC_CRON`
xuống `*/5`** cho riêng nhóm connection Google (đánh đổi quota API Google — cần đo). Ghi rõ trade-off
này vào 06.

---

## P2 — Cải thiện dài hạn / nâng chất (rủi ro thấp)

### P2-1. Migration production thủ công + không rollback — bổ sung lưới an toàn
**Loại: Improve (vận hành).**

02 §4 và 05 §4/§7: migration production chạy **thủ công từ máy dev/CI, truyền `DIRECT_URL` inline**,
bắt buộc expand/contract, **không rollback**. Kỷ luật đã tốt, nhưng phụ thuộc con người nhớ đúng thứ tự
(migrate trước, deploy code sau) — 05 tự thừa nhận "luôn có khoảng schema-mới + code-cũ".

**Đề xuất:**
- Bật **Neon branching / PITR** trước mỗi migration production như snapshot phục hồi (05 §5 đã ghi
  "PITR khi có khách thật" — đưa lên thành thói quen sớm, gần như free trên Neon).
- Viết `prisma:deploy` thành script có **guard xác nhận host** (in ra host DB đang nhắm + hỏi Y/N) để
  chống đúng cái footgun A9 đã ghi: "rất dễ kết luận sai staging/production vì chuỗi giống nhau".
- Về lâu dài chuyển migration vào một **release job của CI** (không phải start command — 05 đã cảnh báo
  đúng là start command sẽ treo) để loại bỏ "chạy từ máy dev".

### P2-2. Hai enum `plan` khác nhau (`OrgPlan` vs `BillingPlan`) — bẫy trùng tên
**Loại: Improve (nhất quán, phòng lỗi).**

README + 04 §4.4 cố ý giữ hai enum khác nhau (`free/basic/pro` vs `free/pro/business`). Quyết định
có thể hợp lý (một cái là quyền tính năng runtime, một cái là gói bán), nhưng **cùng tên `plan` +
cùng có `free`/`pro`** là bẫy trộn lẫn kinh điển. Tài liệu bảo "đừng gộp" nhưng chưa nói **map giữa
chúng** ra sao (một Org `OrgPlan=basic` tương ứng `BillingPlan` nào?).

**Đề xuất:** thêm một **bảng ánh xạ tường minh** vào 02/04 (OrgPlan ⇄ BillingPlan ⇄ quota) và một
hàm chuyển đổi duy nhất trong code (single source), tránh việc so sánh chuỗi `plan` rải rác. Cân nhắc
đổi tên để không trùng: ví dụ `FeatureTier` vs `BillingPlan` — tên khác nhau tự nó chống nhầm.

### P2-3. `ALERT_FROM_EMAIL` dùng `onboarding@resend.dev` — deliverability
**Loại: Improve (vận hành/nghiệp vụ).**

05 §2: gửi cảnh báo từ `onboarding@resend.dev` vì domain `reviewradar.vn` chưa verify (chưa mua tính
tới 2026-07-13). Hệ quả: email cảnh báo review xấu **dễ vào spam** (from-domain không khớp, không có
SPF/DKIM của domain riêng) — lại đúng kênh giá trị cốt lõi. Với gói free chỉ Telegram + Email, nếu
email vào spam thì cảnh báo coi như mất một nửa.

**Đề xuất:** ưu tiên mua + verify domain gửi (SPF/DKIM/DMARC) trước khi có khách thật. Đây là "chi phí
vài đô + nửa ngày" đổi lấy deliverability của tính năng bán được tiền. Ghi thành một mục có thời hạn.

### P2-4. Facebook comment-as-review không bao giờ được cảnh báo — giới hạn giá trị
**Loại: Improve (nghiệp vụ, dài hạn).**

Thiết kế cố ý: FB comment `rating=null` ⇒ không đủ điều kiện "≤2 sao" ⇒ **không bao giờ cảnh báo**
(README, 03 §5, 04 §4.1). Hợp lý về mặt kỹ thuật, nhưng nghĩa là: một bình luận Facebook chửi quán
gay gắt **không kích hoạt cảnh báo nào** — trong khi với F&B, "bão comment" Facebook thường nguy hiểm
hơn một review 2-sao lặng lẽ trên Google.

**Đề xuất (khi có C10 phân loại AI):** dùng phân loại cảm xúc (negative sentiment) làm điều kiện cảnh
báo cho comment không-sao, thay vì bỏ hẳn. Không cần ngay, nhưng nên ghi vào backlog như "mở rộng
cảnh báo dựa trên sentiment" thay vì để trạng thái "cố ý không bao giờ" — vì nó bỏ sót đúng rủi ro
lớn nhất của kênh Facebook.

### P2-5. `pfbid...` không parse được — trải nghiệm onboarding
**Loại: Improve (UX).**

03 §F1 + 04 §4.2: link `pfbid...` không có id số ⇒ không dùng được, người dùng phải tự lấy permalink
có id số. Với chủ quán không rành kỹ thuật (đúng chân dung người dùng ở 04 §1), đây là **rào cản
onboarding thật**. Giải pháp "chọn post từ danh sách thay vì dán URL" (03 §F1) đã có — tốt. Đề xuất:
**làm cách chọn-post thành đường mặc định/duy nhất**, ẩn hẳn ô dán URL (hoặc chỉ hiện như fallback nâng
cao), để người dùng không bao giờ chạm vào vấn đề `pfbid`. Tài liệu nên nêu rõ chọn-post là luồng chính.

### P2-6. `syncFailCount` ngưỡng 5 lần — có thể trễ với lỗi token
**Loại: Improve (nghiệp vụ) — xác minh logic.**

03 §Sync: lỗi tạm thời phải **5 lần liên tiếp** mới chuyển `error`; lỗi quyền/token thì `error` ngay.
Chỉ cần xác nhận phân loại đủ chính xác: một số lỗi Facebook (token hết hạn) trả về dạng dễ bị nhầm
là "tạm thời" ⇒ phải chờ 5 vòng (tới ~75 phút với cron 15') mới báo cho chủ quán "cần kết nối lại".
**Đề xuất:** rà danh sách mã lỗi Graph API phân loại vào nhóm auth vs temporary, và bổ sung test bảng
mã lỗi (đảm bảo `OAuthException` code 190/467... vào nhóm auth, `error ngay`). Ghi bảng phân loại này
vào 03.

### P2-7. Tài liệu hoá ràng buộc "1 instance" và các footgun vận hành thành checklist
**Loại: Improve (tài liệu).**

Rải rác trong 05/06 có nhiều footgun quý (2 biến `NEXT_PUBLIC_API_URL`/`_BASE` dễ nhầm; start command
phải trần; `.env` giống production dễ nhầm; thứ tự push submodule; ENCRYPTION_KEY không hoàn tác).
Chúng đang nằm rải. **Đề xuất:** gom thành một **"Runbook / Pre-deploy checklist"** một trang ở đầu 05,
để người vận hành (kể cả chính chủ dự án 3 tháng sau) không phải nhớ. Đây là nơi nhét ràng buộc P0-1
("API 1 instance").

---

## 5. Đối chiếu tính nhất quán giữa các tài liệu

Nhìn chung **rất nhất quán**. Các điểm cần đồng bộ nhỏ:

| # | Chỗ lệch / mơ hồ | Ở đâu | Đề xuất |
|---|---|---|---|
| N1 | F1 "Ngắt kết nối: **xoá khỏi DB**, giữ lịch sử review" | 04 §F1 | Mâu thuẫn diễn đạt với 02/03: thực tế **KHÔNG xoá row Connection** (onDelete Restrict từ Review), chỉ set `status='revoked'`. Sửa câu ở 04 cho khớp: "thu hồi token + giữ row ở trạng thái revoked". |
| N2 | `lastErrorMsg` hiện ra UI: 04 §F1 ghi ⛔ "chưa trả ra API" | 04 vs 06 §C3 | C3 (06) đã **XONG 2026-07-25**: expose `lastErrorCode` (không phải `lastErrorMsg`) ra UI. Bảng 04 §F1 còn ghi ⛔ — cập nhật thành ✅ và nói rõ expose *code* chứ không phải *msg*. |
| N3 | Ngày "cập nhật" các file lệch nhau (04: 2026-07-24; 02/03: ẩn; 05/06: 2026-07-26) | header các file | Sau khi C3 xong, 04 cần bump ngày + trạng thái để không mâu thuẫn với 06. |
| N4 | Số test: 04 ghi "> 300 test" BE | 04 §3 | Chỉ cần cập nhật định kỳ; không sai, nhưng nên nói rõ có gồm RLS test không (hiện chưa — xem P1-5). |
| N5 | "1 org = 1 quán, 1 owner" (04 §1) vs `OrgMember.role` có `manager` + C11 mời thành viên | 04 vs 06 §C11 | Giả định "1 owner" và tính năng multi-member (đã có role, chưa có UI) nên nêu rõ: schema **đã sẵn sàng đa thành viên**, chỉ UI chưa làm — tránh hiểu nhầm là ràng buộc cứng. |
| N6 | CSP "khoá `connect-src` vào đúng origin API" (05 §6) nhưng token qua **URL fragment** SSO | 03 vs 05 | Không mâu thuẫn, nhưng nên ghi 1 dòng: fragment `#token=` được `history.replaceState` dọn ngay (đã có ở 05) ⇒ không vào lịch sử/định tuyến. Xác nhận không log fragment ở đâu (analytics FE). |

---

## 6. Điểm làm tốt (giữ nguyên, đừng "sửa")

Ghi lại để tránh review sau vô tình đề xuất đảo ngược quyết định đúng:

- **`orgId` đứng đầu `@@unique([orgId, channel, externalId])`** và **lấy orgId từ JWT** — nền tảng
  đa-tenant đúng chuẩn.
- **RLS + FORCE + fail-closed** với helper `forOrg/txForOrg/forSystem`, ý thức về **BYPASSRLS** của
  role owner — mức trưởng thành hiếm thấy ở MVP.
- **Kiểm quota AI TRƯỚC khi gọi LLM** + ghi `AiUsage` + chống race bằng `updateMany` + lazy reset.
- **`mode==='posted'` mới coi là đã đăng** (ok=true chưa đủ) — bắt đúng cạm bẫy Graph API.
- **Lỗi HTTP shape thống nhất** (`code/params/fields`) + i18n theo code, `lastErrorMsg` giữ nội bộ.
- **null rating/authorName luôn xuống cuối** + tie-breaker `id` cho phân trang ổn định.
- **Token AES-256-GCM**, `lastErrorMsg` đã làm sạch (không raw error), `syncFailCount` không expose.
- **DÙNG String thay PG enum** có chủ đích (migration enum trên PG rất đau) — quyết định thực dụng đúng.
- **Kim tự tháp hành động** ở redesign E, và kỷ luật "một thông tin xuất hiện đúng một chỗ".

---

## 7. Tóm tắt hành động theo thứ tự đề xuất

```
NGAY (P0):
  1. Xác nhận & rotate secret DB đã lộ (P0-2) + kiểm ENCRYPTION_KEY/JWT_SECRET
  2. Ghi ràng buộc "API = 1 instance" vào 05 (P0-1 ngắn hạn) — chặn autoscale vô tình
  3. Thêm OAuth `state` (dùng Redis/AuthSession đã có) (P0-3)

TUẦN NÀY (P1 rẻ, giá trị cao):
  4. Thêm Prettier + format toàn repo (P1-4)
  5. CI diff openapi.json BE↔FE (P1-1)
  6. Bật RLS cho ChannelInterest + test bất biến "orgId ⇒ RLS" (P1-2, P1-5)
  7. tokenVersion để revoke access token (P1-3)

TIẾP THEO (P1 công vừa):
  8. Vitest cho hàm thuần FE (weekly-trend, sort/filter) (P1-4)
  9. verify:rls vào CI (P1-5)
  10. Cập nhật N1/N2/N3 cho nhất quán tài liệu (§5)

TRUNG HẠN:
  11. Tách worker khỏi process API + repeatable job (P0-1 trung hạn)
  12. Webhook Facebook — nâng ưu tiên vì chạm giá trị cốt lõi (P1-7 / C5)
  13. Verify domain email Resend (P2-3)
  14. Audit log tối thiểu trước khi có khách thật (P0-4)

KHI CÓ KHÁCH THẬT:
  15. Neon PITR thói quen, branch protection, cookie httpOnly (về cùng domain), subscription/payment
```

---

*Review bởi DeerFlow. Các mục "cần xác minh trong code" nên được đối chiếu với source
thật trước khi kết luận là bug — nhiều khả năng là tài liệu chưa phản ánh kịp code.*
