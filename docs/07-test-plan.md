# 07 — Kế hoạch kiểm thử & bản đồ test-case

Tài liệu này để **dựa vào đó viết/mở rộng test case**. Nó gộp hai thứ:
1. **Bản đồ bề mặt cần test** (kiến trúc nhìn từ góc QA): màn hình + trạng thái, endpoint,
   máy trạng thái, các **bất biến** (invariants) — mỗi bất biến là một nguồn sinh test.
2. **Catalog test case** theo tính năng F1–F6, đánh dấu cái nào đã tự động hoá, cái nào manual.

> Nguồn sự thật chi tiết vẫn là: [01–06](README.md), `backend/docs/CONTRACT-API.md` (endpoint),
> `backend/docs/04-ARCHITECTURE.md`. Ở đây chỉ tóm tắt **đủ để sinh test** + liệt kê case.
> Code đổi mà doc chưa đổi ⇒ **code đúng**, sửa doc.

---

## 1. Hạ tầng test hiện có (chạy cái nào ở đâu)

| Loại | Vị trí | Chạy | Mock? |
|------|--------|------|-------|
| **Unit/integration BE** | `review-radar-backend/**/*.spec.ts` (Jest) | `npm test` | Mock `global.fetch` (provider), Prisma test DB |
| **E2E FE offline** | `review-radar-frontend/e2e/*.spec.ts` (Playwright) | `npm run test:e2e` | Mock TOÀN BỘ API qua `page.route()` (`e2e/helpers/api-mock.ts`) — không cần backend |
| **Smoke live** | `review-radar-frontend/e2e-live/*.live.spec.ts` | `npm run test:live` | KHÔNG mock — nhắm site đã deploy (xem `e2e-live/README.md`) |

**Nguyên tắc chọn tầng:** logic thuần / provider / service → **Jest BE**. Luồng UI + trạng thái
màn hình → **E2E offline** (mock, xác định, nhanh). Xác nhận deploy + wiring thật → **smoke live**.

---

## 2. Bản đồ bề mặt cần test

### 2.1 Màn hình + trạng thái (FE)

| Màn | Route | Trạng thái phải phủ |
|-----|-------|---------------------|
| Đăng nhập | `/login` | thành công → `/dashboard`; sai mật khẩu (401) hiện lỗi, ở lại; Google SSO |
| Đăng ký | `/register` | tạo org+owner; email trùng (409); validate mật khẩu |
| Dashboard | `/dashboard` | onboarding (chưa kết nối) vs có dữ liệu; KPI; xu hướng 12 tuần (ẩn khi <4 tuần & <sm) |
| Kết nối | `/connections` | rỗng; có kết nối (active/paused/error/revoked); Facebook OAuth 3 bước; "Nâng cao" dán tay; **xóa 1 bài**; **xóa cả Page** (>1 bài); "Đồng bộ lại" |
| Hộp thư | `/reviews` | list + chi tiết (master-detail); lọc status/rating/badOnly qua URL; phân trang; **nguồn Page/bài**; "Làm mới" = sync-all; mobile pane |
| Trả lời (trong Hộp thư) | — | sinh nháp AI; sửa nháp; đăng → posted; copy_fallback → copied; **comment đã xóa → failed**; hết quota (402) |
| Gói & hạn mức | `/billing` | usage; đổi gói |
| Cài đặt | `/settings` | tông giọng AI; email/telegram cảnh báo |

**Trạng thái xuyên suốt phải test ở mọi màn có tải dữ liệu:** loading (skeleton) · error (retry) ·
empty · refetch (spinner "đang cập nhật") · i18n vi/en.

### 2.2 Endpoint API (nguồn sinh test integration/E2E)

Auth: `POST /auth/register` · `POST /auth/login` · `GET|PATCH /auth/me` · `GET /auth/google[/callback]`
Connections (F1): `GET /connections` · `POST /connections` (dán tay) · `DELETE /connections/:id` ·
`PATCH /connections/:id/toggle` (enabled: chỉ active↔paused) · `POST /connections/:id/sync` (**202**, 6 lần/phút/IP) ·
FB OAuth: `oauth/url` → `oauth/callback` → `pages` → `pages/:id/posts` → `connect` · Google OAuth tương tự.
Reviews (F2): `GET /reviews` (lọc status/rating/badOnly/sort, phân trang) · `GET /reviews/:id` ·
`PATCH /reviews/:id/ignore` · Reply (F3/F4): `POST|PUT /reviews/:id/draft` · `POST /reviews/:id/reply`.
Dashboard (F6): `GET /dashboard/stats`. Billing: `GET /billing/usage` · `POST /billing/plan`.
Health: `GET /health` (`{status,commit,ts}`) · `GET /health/ready`.

**Mã lỗi cần có test (namespace `errors.*` ở FE):** `AUTH_EMAIL_TAKEN`, `AUTH_INVALID_CREDENTIALS`,
`REPLY_UNSUPPORTED_CHANNEL`, `REPLY_CHANNEL_NOT_ACTIVE`, `REPLY_EMPTY_CONTENT`, `REPLY_POST_FAILED`,
`REPLY_POST_REJECTED`, **`REPLY_TARGET_DELETED`**, `BILLING_AI_QUOTA_EXCEEDED`, `SYNC_ERROR_AUTH|TEMPORARY`.

### 2.3 Máy trạng thái (mỗi chuyển trạng thái = 1 case)

- **`Review.status`**: `unanswered` → `answered` (đăng/copy thành công) · `unanswered` → `ignored` (bỏ qua).
  KHÔNG có `pending/replied` (bẫy contract).
- **`Reply.status`**: `draft` → `posted` (đăng được) · `draft` → `copied` (copy_fallback: không đăng
  được, dán tay) · `draft` → `failed` (provider ok=false; **comment đã xóa = REPLY_TARGET_DELETED**).
- **`Connection.status`**: `active` ↔ `paused` (toggle) · `active` → `error` (lỗi token/quyền hoặc
  fail liên tiếp vượt ngưỡng) · `error/revoked` → cần OAuth lại (KHÔNG toggle được — trả 400).

### 2.4 Bất biến / luật nghiệp vụ (⇒ test)

1. Mọi truy vấn dữ liệu org kèm `orgId` từ JWT; **RLS** ở DB là lớp 2 (bảng có `orgId` ⇒ có RLS+FORCE, trừ `OrgMember`). Test: org A không đọc/ghi được dữ liệu org B.
2. Sync **idempotent** theo `@@unique([orgId, channel, externalId])` — re-sync KHÔNG nhân đôi review.
3. `orgId` trong khóa unique là load-bearing: 2 org theo dõi cùng 1 bài FB KHÔNG dùng chung row.
4. Facebook review luôn `rating = null` (comment-as-review) ⇒ **KHÔNG bao giờ cảnh báo** (F5 chỉ alert `rating != null && ≤2`).
5. `POST /connections/:id/sync` trả **202** (mới xếp hàng) — UI phải nói "đang đồng bộ", KHÔNG "xong".
6. Chỉ kết nối `active` mới sync/trả lời được; `paused/error/revoked` bị chặn (400).
7. Alert chỉ set `alertSent=true` khi **≥1 kênh** (Telegram/Email) gửi thành công.
8. Quota AI kiểm **trước** khi gọi LLM; vượt → 402 `BILLING_AI_QUOTA_EXCEEDED`.
9. `pfbid...` (share link FB) **không parse được** — phải báo lỗi, KHÔNG "sửa" để nhận.
10. Backfill post-meta FB chạy sau **mọi** vòng sync thành công (best-effort, nuốt lỗi).

### 2.5 Phụ thuộc ngoài + ranh giới mock

Facebook Graph, Google Business Profile, Anthropic (AI), Telegram, Resend (email), Redis/BullMQ,
Postgres. **E2E offline** chặn hết ở tầng HTTP (`page.route`). **Jest** mock `global.fetch` cho provider.
**Smoke live** không mock ⇒ chỉ phủ được phần KHÔNG phụ thuộc trạng thái ngoài thật.

---

## 3. Catalog test case theo tính năng

> Cột **Loại**: `BE`=Jest · `E2E`=Playwright offline · `LIVE`=smoke · `MAN`=manual.
> Cột **Có?**: ✅ đã có · ⬜ nên thêm.

### Auth
| ID | Tiền đề | Bước | Kỳ vọng | Loại | Có? |
|----|---------|------|---------|------|-----|
| AUTH-1 | — | đăng nhập đúng | vào `/dashboard`, toast thành công | E2E | ✅ |
| AUTH-2 | — | đăng nhập sai (401) | toast lỗi (role=alert) + ở lại `/login` | E2E | ✅ |
| AUTH-3 | — | đăng ký email mới | tạo User+Org+OrgMember(owner), trả token | BE | ✅ |
| AUTH-4 | email đã tồn tại | đăng ký lại | 409 `AUTH_EMAIL_TAKEN` | BE | ⬜ |
| AUTH-5 | token hết hạn/`tv` lệch | gọi API | 401, buộc login lại | BE | ⬜ |

### F1 — Kết nối
| ID | Tiền đề | Bước | Kỳ vọng | Loại | Có? |
|----|---------|------|---------|------|-----|
| CONN-1 | có kết nối các trạng thái | mở `/connections` | render đúng badge active/paused/error/revoked | E2E | ✅ |
| CONN-2 | chưa kết nối FB | luồng OAuth FB | url → quay về bước chọn Page | E2E | ✅ |
| CONN-3 | 1 kết nối | bấm nút thùng rác → xác nhận | gọi `DELETE`, biến mất | LIVE/E2E | ⬜ |
| CONN-4 | Page có ≥2 bài | bấm "Ngắt cả Page" → xác nhận | xóa song song hết bài của Page | E2E | ⬜ |
| CONN-5 | kết nối active | "Đồng bộ lại" | 202 → toast "Đang đồng bộ" + hàng "Đang đồng bộ…" | E2E | ✅ |
| CONN-6 | quá 6 lần/phút | sync lần 7 | 429, toast hiện message BE | E2E | ✅ |
| CONN-7 | dán `pfbid...` | connect | báo lỗi không parse được | BE | ⬜ |
| CONN-8 | connection paused/error | toggle/sync/reply | 400 (chặn đúng) | BE | ⬜ |

### F2 — Hộp thư đánh giá
| ID | Tiền đề | Bước | Kỳ vọng | Loại | Có? |
|----|---------|------|---------|------|-----|
| REV-1 | có review + kết nối | mở `/reviews` | list render; **nguồn Page·bài** hiện mỗi comment | E2E | ✅ |
| REV-2 | — | `/reviews?status=unanswered` | query `status` gửi lên server | E2E | ✅ |
| REV-3 | có kết nối active | bấm "Làm mới" | kích sync mọi kết nối + refetch | E2E/MAN | ⬜ |
| REV-4 | review bất kỳ | bấm "Bỏ qua" | `status=ignored`, rời danh sách "cần làm" | BE | ⬜ |
| REV-5 | mobile | chọn review | mở pane chi tiết, trả focus khi đóng | E2E | ⬜ |
| REV-6 | comment FB (rating null) | mở `/reviews` + lọc kênh FB | chip **"Bình luận"** thay sao (không render sao); nguồn Page·bài; `?channel=facebook` gửi lên server | E2E | ✅ |

### F3/F4 — Soạn & đăng trả lời
| ID | Tiền đề | Bước | Kỳ vọng | Loại | Có? |
|----|---------|------|---------|------|-----|
| RPL-1 | review chưa trả lời | sinh nháp AI → sửa → đăng | Reply=posted, Review=answered | E2E | ✅ |
| RPL-2 | provider không đăng được (thiếu quyền) | đăng | Reply=copied + text để dán tay | BE | ⬜ |
| RPL-3 | **comment đã xóa trên FB** | đăng | Reply=**failed** + "Bình luận này đã bị xóa…" (`REPLY_TARGET_DELETED`) | BE·E2E | ✅ |
| RPL-4 | Graph subcode≠33 (permission) | đăng | KHÔNG nhận nhầm là đã xóa → copy_fallback | BE | ✅ |
| RPL-5 | hết quota AI | sinh nháp | 402 `BILLING_AI_QUOTA_EXCEEDED` | BE/E2E | ⬜ |
| RPL-6 | reply lỗi trước đó | mở lại review | hiện trạng thái `failed` + errorMsg cố định | E2E | ⬜ |

### F5 — Cảnh báo
| ID | Tiền đề | Bước | Kỳ vọng | Loại | Có? |
|----|---------|------|---------|------|-----|
| ALT-1 | review mới rating ≤2 (Google) | sync | enqueue `bad-review`, gửi TG/email | BE | ⬜ |
| ALT-2 | review FB (rating null) | sync | **KHÔNG** cảnh báo | BE | ✅ |
| ALT-3 | tất cả kênh gửi fail | worker | ném lỗi để BullMQ retry, `alertSent` vẫn false | BE | ⬜ |
| ALT-4 | comment FB tiêu cực + org bật `alertOnComments` (P2-4) | phân loại nền | enqueue `bad-review`; opt-out / đã `alertSent` / `rating≠null` → **KHÔNG** | BE | ✅ |

### F6 — Dashboard
| ID | Tiền đề | Bước | Kỳ vọng | Loại | Có? |
|----|---------|------|---------|------|-----|
| DSH-1 | có dữ liệu | mở `/dashboard` | KPI + xu hướng 12 tuần render | E2E | ✅ |
| DSH-2 | <4 tuần dữ liệu / <sm | mở dashboard | ẩn chart xu hướng | E2E | ⬜ |
| DSH-3 | so tuần | tính xu hướng | so `n-2` vs `n-3` (tránh "giảm giả" thứ Ba) | BE | ⬜ |

### Cross-cutting
| ID | Nội dung | Loại | Có? |
|----|----------|------|-----|
| SEC-1 | Org A không đọc/ghi được dữ liệu Org B (RLS 5–6 bảng) | BE (`verify:rls`) | ✅ |
| SEC-2 | Không trust `orgId` client gửi (lấy từ JWT) | BE | ⬜ |
| I18N-1 | Mọi key có đủ vi + en (parity) | script | ✅ |
| I18N-2 | Đổi ngôn ngữ → mọi text đổi, không sót key | E2E | ⬜ |
| A11Y-1 | Dialog/menu/drawer bẫy focus + Esc + trả focus | E2E/MAN | ⬜ |

---

## 4. Thêm test case mới — quy ước

- **BE (Jest):** file `*.spec.ts` cạnh source; mock `global.fetch` cho provider (xem
  `facebook.provider.spec.ts`); AAA (Arrange-Act-Assert); tên `should_<hành vi>_when_<điều kiện>`.
- **E2E offline:** `e2e/*.spec.ts`; khai rule mock trong `installApiMock` (shape body PHẢI khớp
  `openapi.json`); query theo role/label (đồng thời ép a11y); lọc route announcer của Next bằng
  `getByRole('alert').filter({ hasText })`.
- **Smoke live:** `e2e-live/*.live.spec.ts`; **non-destructive**; đặt test mới ở CUỐI describe;
  nếu có tạo/xóa dữ liệu phải tự dọn (`afterEach/afterAll`). Xem `e2e-live/README.md` mục Isolation.
- Sau khi thêm: chạy `npm run typecheck` + `npm run lint` (FE) hoặc `npm test` (BE); đừng để đỏ CI.
