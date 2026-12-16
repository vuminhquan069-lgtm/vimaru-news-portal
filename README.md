# VIMARU News Portal

Ứng dụng web tin tức Trường Đại học Hàng hải Việt Nam theo kiến trúc microservice (`frontend`, `backend`, `auth-service`).

## Triển khai nhanh

- **Local (Docker Compose — Mốc 2, 3, 4):**
  ```bash
  cp .env.example .env
  docker compose up -d --build
  ```
  Truy cập: Frontend `http://localhost:3000`, Backend `http://localhost:4000/api/health`, Auth `http://localhost:5000/api/health`.

- **Production trên VPS với Tên miền thật & Reverse Proxy HTTPS (Mốc 5):**
  Xem hướng dẫn chi tiết tại [docs/moc-5-vps-domain.md](docs/moc-5-vps-domain.md), sử dụng `docker-compose.prod.yml`, `Caddyfile`, `.env.prod.example` và các script trong `deploy/`.
