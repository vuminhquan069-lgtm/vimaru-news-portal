#!/usr/bin/env bash
set -euo pipefail

# Cài đặt Docker Engine, Docker Compose plugin và mở firewall (22, 80, 443) trên Ubuntu/Debian VPS.

if [ "${EUID}" -ne 0 ]; then
  SUDO="sudo"
else
  SUDO=""
fi

echo "==> [1/3] Kiểm tra và cài đặt Docker..."
if ! command -v docker >/dev/null 2>&1; then
  $SUDO apt-get update -y
  $SUDO apt-get install -y ca-certificates curl gnupg lsb-release
  $SUDO install -m 0755 -d /etc/apt/keyrings
  . /etc/os-release
  curl -fsSL "https://download.docker.com/linux/${ID}/gpg" | $SUDO gpg --dearmor -o /etc/apt/keyrings/docker.gpg
  $SUDO chmod a+r /etc/apt/keyrings/docker.gpg
  echo \
    "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/${ID} \
    ${VERSION_CODENAME} stable" | $SUDO tee /etc/apt/sources.list.d/docker.list >/dev/null
  $SUDO apt-get update -y
  $SUDO apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
  $SUDO systemctl enable --now docker
else
  echo "Docker đã được cài đặt: $(docker --version)"
fi

if [ -n "${SUDO_USER:-}" ]; then
  $SUDO usermod -aG docker "${SUDO_USER}" || true
elif [ "${USER:-root}" != "root" ]; then
  $SUDO usermod -aG docker "${USER}" || true
fi

echo "==> [2/3] Kiểm tra Docker Compose..."
docker compose version

echo "==> [3/3] Cấu hình tường lửa UFW (nếu có)..."
if command -v ufw >/dev/null 2>&1; then
  $SUDO ufw allow OpenSSH >/dev/null 2>&1 || $SUDO ufw allow 22/tcp
  $SUDO ufw allow 80/tcp
  $SUDO ufw allow 443/tcp
  $SUDO ufw allow 443/udp
  if $SUDO ufw status | grep -q "Status: inactive"; then
    echo "Lưu ý: UFW đang tắt. Nếu muốn bật, chạy: sudo ufw --force enable"
  else
    $SUDO ufw status
  fi
else
  echo "Không tìm thấy ufw; hãy đảm bảo Firewall/Security Group của VPS đã mở cổng 22, 80, 443."
fi

echo ""
echo "Hoàn tất chuẩn bị VPS!"
echo "Bước tiếp theo:"
echo "  1. cp .env.prod.example .env"
echo "  2. Điền DOMAIN, JWT_SECRET, ADMIN_PASSWORD trong .env"
echo "  3. Chạy: ./deploy/deploy.sh"
