# Báo cáo sự cố và Nhật ký sử dụng AI (Pha 2 - Tầng Junior)

## 1. Báo cáo sự cố (Mục 4.3.1 & 4.3.2)

### Sự cố 1: Hệ thống `junior/` lỗi khởi động và kết nối proxy – app – db
- **Hiện tượng:** Chạy `docker compose -f junior/docker-compose.yml up -d --build` thì container `app` thoát/khởi động lại; gọi cổng `8080` báo lỗi kết nối hoặc `502 Bad Gateway` (xem qua `docker compose -f junior/docker-compose.yml ps` và `logs`).
- **Nguyên nhân:** Sai đường dẫn `build` của `app` và cấu hình `proxy_pass` trong `junior/nginx/default.conf`; lệch biến môi trường DB; thiếu `healthcheck` nên `app` chạy trước khi `db` sẵn sàng trên volume trống; `db` và `app` mở cổng dư thừa và thiếu giới hạn RAM.
- **Cách sửa:** Sửa `proxy_pass http://app:8080;` trong `junior/nginx/default.conf`; trỏ `build: ../app` và đồng bộ biến môi trường `DB_*`; thêm `healthcheck` (`pg_isready` cho `db`, `/actuator/health` cho `app`) với `condition: service_healthy`; chỉ mở cổng `8080:80` ở `proxy`, đặt `restart: unless-stopped` cho 3 dịch vụ và giới hạn `memory: 512M` cho `app`.
- **Lệnh kiểm chứng:** `docker compose -f junior/docker-compose.yml ps`, `curl -i http://localhost:8080/api/products`, `curl -i http://localhost:8080/actuator/health`.

### Sự cố 2: Pipeline `.github/workflows/release.yml` lỗi phát hành image lên GHCR
- **Hiện tượng:** Khi push tag `release-*`, workflow trên tab **Actions** không kích hoạt hoặc lỗi đăng nhập/tên image không hợp lệ trên `ghcr.io`.
- **Nguyên nhân:** Thiếu trigger `push.tags: ['release-*']` hoặc quyền `packages: write`; chưa chuyển tên chủ repo về chữ thường; sai tên image `shoplite-km` hoặc `context: ./app`; chưa chạy test trước khi push và chưa truyền `APP_VERSION`.
- **Cách sửa:** Khai báo `on.push.tags: ['release-*']` và `permissions: contents: read, packages: write`; thêm job `test` làm điều kiện `needs: test`; chuẩn hóa `github.repository_owner` sang chữ thường; build từ `./app` với `APP_VERSION=${{ github.ref_name }}` và gắn 2 tag `ghcr.io/<owner>/shoplite-km:${{ github.ref_name }}` và `latest`.
- **Lệnh kiểm chứng:** `git tag -a release-1 -m "Release 1" && git push origin release-1`, chạy `docker run -e SPRING_PROFILES_ACTIVE=local -p 8080:8080 ghcr.io/khanhh89/shoplite-km:release-1` và gọi `curl -i http://localhost:8080/api/version`.

## 2. Nhật ký sử dụng AI (Pha 2 - Mức AI-2)

### Lượt 1: Chẩn đoán và sửa `junior/docker-compose.yml` & `junior/nginx/default.conf`
- **Đã hỏi AI:** Cách cấu hình Docker Compose cho cụm `proxy` -> `app` -> `db` trong `junior/` để `app` chờ `db` sẵn sàng thật trên volume trống, chỉ `proxy` mở cổng `8080` và giới hạn RAM cho `app`.
- **AI gợi ý:** Cấu hình `proxy_pass http://app:8080;`, thêm `healthcheck` (`pg_isready` cho `db`, `wget` kiểm tra `/actuator/health` cho `app`), dùng `depends_on: condition: service_healthy`, chỉ mở `8080:80` ở `proxy`, đặt `restart: unless-stopped` và `deploy.resources.limits.memory: 512M`.
- **Giữ – Sửa – Loại bỏ và lý do:** **Giữ** cấu trúc `healthcheck` và giới hạn cổng/RAM vì giúp `RestartCount` của `app` bằng `0` và đạt tiêu chí nâng cao; **Sửa** lại tên khóa biến môi trường để khớp chính xác với `junior/.env.example`.

### Lượt 2: Hoàn thiện workflow `.github/workflows/release.yml`
- **Đã hỏi AI:** Cách sửa GitHub Actions workflow để chạy test trước khi đẩy image lên GHCR với tên `shoplite-km:<tag>` kèm `latest`, và cập nhật `/api/version` đúng tên tag.
- **AI gợi ý:** Tách 2 job `test` và `release` (`needs: test`), cấp `packages: write`, dùng `tr '[:upper:]' '[:lower:]'` đưa owner về chữ thường, truyền `APP_VERSION=${{ github.ref_name }}` qua `build-args`.
- **Giữ – Sửa – Loại bỏ và lý do:** **Giữ** toàn bộ cấu hình vì khớp `ARG APP_VERSION` trong `app/Dockerfile`, đảm bảo `/api/version` trả đúng tên tag phát hành và chặn đẩy image khi test thất bại.
