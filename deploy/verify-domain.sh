#!/usr/bin/env bash
set -euo pipefail

# Kiểm tra DNS, HTTPS/SSL và toàn bộ endpoint qua tên miền thật cho minh chứng Mốc 5.

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

if [ -f ".env" ]; then
  set -a
  # shellcheck disable=SC1091
  source ./.env
  set +a
fi

TARGET_DOMAIN="${1:-${DOMAIN:-}}"

if [ -z "$TARGET_DOMAIN" ] || [ "$TARGET_DOMAIN" = ":80" ]; then
  echo "Cách dùng: ./deploy/verify-domain.sh <ten-mien-cua-ban>" >&2
  echo "Hoặc cấu hình DOMAIN=<ten-mien-cua-ban> trong .env" >&2
  exit 1
fi

echo "=========================================="
echo "KIỂM TRA TRIỂN KHAI MỐC 5: ${TARGET_DOMAIN}"
echo "=========================================="

echo ""
echo "[1/5] Kiểm tra phân giải DNS (A record):"
if command -v dig >/dev/null 2>&1; then
  dig +short "$TARGET_DOMAIN" A
else
  getent hosts "$TARGET_DOMAIN" || nslookup "$TARGET_DOMAIN"
fi

echo ""
echo "[2/5] Kiểm tra chứng chỉ SSL (HTTPS):"
if command -v openssl >/dev/null 2>&1; then
  echo | openssl s_client -servername "$TARGET_DOMAIN" -connect "${TARGET_DOMAIN}:443" 2>/dev/null \
    | openssl x509 -noout -subject -issuer -dates || echo "Chưa đọc được chứng chỉ SSL trên cổng 443."
else
  echo "Không có openssl để kiểm tra chứng chỉ."
fi

echo ""
echo "[3/5] Kiểm tra Frontend (HTTP status):"
curl -sS -o /dev/null -w "GET https://${TARGET_DOMAIN}/ -> HTTP %{http_code}\n" "https://${TARGET_DOMAIN}/"

echo ""
echo "[4/5] Kiểm tra Backend API (/api/health và /api/news):"
curl -fsS "https://${TARGET_DOMAIN}/api/health"
echo ""
curl -fsS "https://${TARGET_DOMAIN}/api/news" | head -c 300
echo ""

echo ""
echo "[5/5] Kiểm tra Auth Service (/api/auth/health):"
curl -fsS "https://${TARGET_DOMAIN}/api/auth/health"
echo ""

echo ""
echo "Tất cả kiểm tra cơ bản qua HTTPS đã hoàn tất!"
