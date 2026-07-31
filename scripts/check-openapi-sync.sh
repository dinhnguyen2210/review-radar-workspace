#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# check-openapi-sync.sh — chống "quên copy openapi.json" giữa BE và FE (P1-1)
#
# Bối cảnh: contract FE↔BE đồng bộ thủ công 4 bước (xem CLAUDE.md gốc + 01):
#   sửa CONTRACT-API.md → openapi:gen (BE) → COPY openapi.json sang FE → types:gen (FE)
# CI của mỗi repo chỉ tự kiểm artifact CỦA NÓ:
#   - BE `openapi-fresh`: openapi.json khớp code BE.
#   - FE `types-fresh`:   api.gen.ts khớp openapi.json ĐÃ COMMIT ở FE.
# ⇒ KHÔNG có ai bắt được bước COPY bị quên. Nếu quên copy, FE build bằng types cũ,
#    lệch BE, lỗi chỉ lộ ở runtime.
#
# Script này đóng đúng khoảng trống đó: so BYTE-FOR-BYTE openapi.json của hai submodule.
# Vì BE-CI đã bảo đảm BE openapi.json == code BE, và FE-CI đã bảo đảm FE api.gen.ts ==
# FE openapi.json, nên chỉ cần thêm ràng buộc BE openapi.json == FE openapi.json là đủ khép
# vòng. Chạy ở repo workspace (nơi có sẵn cả hai submodule).
#
# Dùng: bash scripts/check-openapi-sync.sh   (exit 0 = khớp, 1 = lệch/thiếu file)
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BE="$ROOT/review-radar-backend/openapi.json"
FE="$ROOT/review-radar-frontend/openapi.json"

fail() { echo "::error::$1"; echo "ERROR: $1" >&2; exit 1; }

[ -f "$BE" ] || fail "Không thấy $BE — submodule backend chưa được checkout?"
[ -f "$FE" ] || fail "Không thấy $FE — submodule frontend chưa được checkout?"

if cmp -s "$BE" "$FE"; then
  echo "OK: openapi.json của backend và frontend khớp nhau."
  exit 0
fi

echo "::error::openapi.json ở BE và FE ĐÃ LỆCH — nhiều khả năng quên bước copy sau khi đổi API."
echo "Khắc phục: trong review-radar-backend chạy 'npm run openapi:gen', commit; copy openapi.json"
echo "sang review-radar-frontend/, chạy 'npm run types:gen', commit cả openapi.json + api.gen.ts."
echo "----- diff tóm tắt (BE < , FE >) -----"
diff <(cat "$BE") <(cat "$FE") | head -40 || true
exit 1
