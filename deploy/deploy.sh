#!/usr/bin/env bash
set -euo pipefail

# Triển khai VIMARU News Portal bản production (Reverse Proxy Caddy + HTTPS).

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

COMPOSE_FILE="docker-compose.prod.yml"
NO_PULL=false

for arg in "$@"; do
  case "$arg" in
    --no-pull) NO_PULL=true ;;
    *)
      echo "Tham số không hợp lệ: $arg" >&2
      echo "Cách dùng: ./deploy/deploy.sh [--no-pull]" >&2
      exit 1
      ;;
  esac
done

if [ ! -f ".env" ]; then
  echo "Lỗi: Chưa có file .env. Hãy chạy:" >&2
  echo "  cp .env.prod.example .env && nano .env" >&2
  exit 1
fi

set -a
# shellcheck disable=SC1091
source ./.env
set +a

if [ -z "${JWT_SECRET:-}" ] || [ -z "${ADMIN_PASSWORD:-}" ]; then
  echo "Lỗi: JWT_SECRET và ADMIN_PASSWORD trong .env không được để trống." >&2
  exit 1
fi

if [ "$NO_PULL" = false ] && [ -d ".git" ]; then
  echo "==> [1/3] Cập nhật mã nguồn mới nhất..."
  if git diff --quiet && git diff --cached --quiet; then
    git pull --ff-only
  else
    echo "Cảnh báo: Working tree đang có thay đổi cục bộ, bỏ qua git pull."
  fi
else
  echo "==> [1/3] Bỏ qua git pull."
fi

echo "==> [2/3] Build và khởi động các container production..."
docker compose -f "$COMPOSE_FILE" up -d --build --remove-orphans

echo "==> [3/3] Trạng thái các service:"
docker compose -f "$COMPOSE_FILE" ps

echo ""
if [ -n "${DOMAIN:-}" ] && [ "${DOMAIN}" != ":80" ]; then
  echo "Đã triển khai xong! Kiểm tra truy cập tại: https://${DOMAIN}"
else
  echo "Đã triển khai xong ở chế độ HTTP (:80). Kiểm tra qua IP của VPS."
fi
