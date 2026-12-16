# Hướng dẫn Mốc 5 — Triển khai online lên VPS có tên miền thật & HTTPS

Tài liệu này phục vụ **Mốc 5 (tùy chọn)** và phần điểm cộng **Reverse Proxy / HTTPS** cho bài tập lớn **VIMARU News Portal**.

## Kiến trúc triển khai Production

Thay vì mở trực tiếp các cổng `3000`, `4000`, `5000` ra Internet, bản production (`docker-compose.prod.yml`) sử dụng **Caddy** làm Reverse Proxy đứng trước cả 3 microservice:

- Người dùng truy cập `https://<ten-mien>`:
  - `/` → `frontend` (port nội bộ `80`)
  - `/api/auth/*` → `auth-service` (port nội bộ `5000`)
  - `/api/*` → `backend` (port nội bộ `4000`)
- Caddy tự động xin và gia hạn chứng chỉ **SSL/TLS (Let's Encrypt)** qua cổng `80` và `443`, đồng thời chuyển hướng toàn bộ HTTP → HTTPS.
- Vì Frontend gọi API theo đường dẫn tương đối `/api` (`VITE_API_BASE_URL=/api`, `VITE_AUTH_BASE_URL=/api`), ứng dụng chạy cùng domain (same-origin), không lỗi CORS và không cần build lại khi đổi tên miền.

---

## Bước 1: Chuẩn bị VPS (Ubuntu 22.04 / 24.04 LTS)

Gợi ý các lựa chọn VPS miễn phí hoặc giá rẻ cho sinh viên:
- **Miễn phí:**
  - **Oracle Cloud Always Free** (Ubuntu VM, có IPv4 public miễn phí).
  - **GitHub Student Developer Pack** (credit miễn phí từ DigitalOcean, Azure, AWS Educate...).
- **Thuê giá rẻ theo tháng (~80k–150k/tháng):** Vultr, DigitalOcean, Linode, Vietnix, CloudFly, TinoHost (1 vCPU, 1–2 GB RAM là đủ chạy mượt).

Yêu cầu mở cổng trên **Firewall / Security Group** của nhà cung cấp VPS:
- `22/TCP` (SSH)
- `80/TCP` (HTTP — bắt buộc để Let's Encrypt xác thực tên miền và chuyển hướng HTTPS)
- `443/TCP` và `443/UDP` (HTTPS)

---

## Bước 2: Chuẩn bị tên miền và trỏ DNS về VPS

Gợi ý lấy tên miền:
- **Miễn phí hoàn toàn:**
  - [DuckDNS](https://www.duckdns.org/) — tạo subdomain miễn phí dạng `vimaru-news-nhomX.duckdns.org` và điền IPv4 của VPS.
  - **GitHub Student Pack** — nhận miễn phí tên miền `.me` (Namecheap), `.tech` hoặc `.live` (Name.com / Porkbun).
- **Mua giá rẻ:** tên miền `.xyz`, `.site`, `.click` năm đầu (~25k–50k).

Cấu hình bản ghi DNS tại trang quản lý tên miền:
- Loại bản ghi: `A`
- Host / Name: `@` (hoặc tên subdomain nếu dùng subdomain)
- Value / Target: `<IPv4-của-VPS>`
- TTL: `Auto` hoặc `300`

Kiểm tra DNS đã trỏ đúng từ máy cá nhân (PowerShell hoặc terminal):
```bash
nslookup <ten-mien-cua-ban>
```
Kết quả phải trả về đúng địa chỉ IPv4 của VPS trước khi bật HTTPS.

---

## Bước 3: Cài đặt Docker và triển khai trên VPS

SSH vào VPS:
```bash
ssh ubuntu@<IP-VPS>
```

Clone repository về VPS (nhớ merge nhánh Docker/Production vào `main` trước hoặc checkout đúng nhánh):
```bash
git clone https://github.com/vuminhquan069-lgtm/vimaru-news-portal.git
cd vimaru-news-portal
```

Cấp quyền thực thi cho các script và chạy cài đặt môi trường VPS:
```bash
chmod +x deploy/*.sh
./deploy/setup-vps.sh
```
*(Nếu vừa được thêm vào nhóm `docker`, hãy đăng xuất SSH rồi đăng nhập lại, hoặc chạy `newgrp docker`.)*

Tạo file `.env` từ mẫu production:
```bash
cp .env.prod.example .env
```

Tạo `JWT_SECRET` ngẫu nhiên mạnh:
```bash
openssl rand -hex 32
```

Chỉnh sửa file `.env` (`nano .env`) với nội dung:
```env
DOMAIN=<ten-mien-cua-ban>
JWT_SECRET=<chuoi-vua-tao>
ADMIN_PASSWORD=<mat-khau-quan-tri-cua-nhom>
JWT_EXPIRES_IN=2h
VITE_API_BASE_URL=/api
VITE_AUTH_BASE_URL=/api
```
> **Lưu ý:** Không thêm `https://` vào biến `DOMAIN` (ví dụ đúng: `DOMAIN=vimaru-news.duckdns.org`). Nếu muốn chạy thử tạm bằng IP trước khi có tên miền, đặt `DOMAIN=:80`.

Chạy script triển khai:
```bash
./deploy/deploy.sh
```

Kiểm tra log Reverse Proxy Caddy để chắc chắn đã cấp chứng chỉ HTTPS thành công:
```bash
docker compose -f docker-compose.prod.yml logs -f caddy
```

---

## Bước 4: Kiểm tra từ bên ngoài VPS (Minh chứng nộp báo cáo)

Từ **máy tính cá nhân** (bên ngoài VPS), chạy các bước kiểm tra sau và chụp ảnh cho báo cáo Mốc 5:

1. **Kiểm tra phân giải DNS & HTTPS:**
   - Trên máy Windows/Linux (nếu có bash/Git Bash):
     ```bash
     ./deploy/verify-domain.sh <ten-mien-cua-ban>
     ```
   - Hoặc trên PowerShell:
     ```powershell
     nslookup <ten-mien-cua-ban>
     curl.exe -i https://<ten-mien-cua-ban>/api/health
     curl.exe -i https://<ten-mien-cua-ban>/api/auth/health
     ```
2. **Kiểm tra trên trình duyệt:**
   - Mở `https://<ten-mien-cua-ban>` → xác nhận có biểu tượng **ổ khóa HTTPS hợp lệ**, hiển thị trang chủ và danh sách tin tức từ backend.
   - Vào trang quản trị (`/admin`), đăng nhập bằng `ADMIN_PASSWORD`, thử **thêm / sửa / xóa một tin tức** rồi tải lại trang để xác nhận dữ liệu được lưu vào `./backend/data/news.json` trên VPS.
3. **Danh sách ảnh minh chứng nên đưa vào Báo cáo:**
   - Ảnh trang quản lý VPS (thấy IP public & trạng thái Running).
   - Ảnh cấu hình bản ghi DNS `A` trỏ về IP của VPS và kết quả `nslookup` / `dig`.
   - Ảnh terminal trên VPS chạy `docker compose -f docker-compose.prod.yml ps` (tất cả container `healthy` / `Up`).
   - Ảnh trình duyệt truy cập `https://<ten-mien-cua-ban>` thấy rõ thanh địa chỉ tên miền thật + HTTPS và thao tác Admin thành công.

---

## Bước 5: Giữ VPS ổn định đến buổi bảo vệ

Các container trong `docker-compose.prod.yml` đều đã gắn `restart: unless-stopped`, nên nếu VPS khởi động lại, hệ thống tự chạy lại. Để đảm bảo ổn định trước khi bảo vệ:
- Không xóa volume `caddy_data` (nơi lưu chứng chỉ SSL) và thư mục `./backend/data`.
- Kiểm tra nhanh tình trạng container và dung lượng ổ đĩa trên VPS:
  ```bash
  docker compose -f docker-compose.prod.yml ps
  df -h
  ```
- Cập nhật code mới lên VPS chỉ cần chạy:
  ```bash
  ./deploy/deploy.sh
  ```
