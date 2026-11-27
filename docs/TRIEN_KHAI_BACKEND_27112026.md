# Cập nhật cơ cấu tổ chức và backend ngày 27/11/2026

## Nội dung

- Danh mục Phòng ban đổi tên thành Cơ cấu tổ chức. Khối chức năng thuộc Nông dược, gồm NSHC, TCKT, QTRR và Cung ứng. Tên khối có thể sửa lại.
- Cây và danh sách chọn mặc định mở hai cấp. Các cấp sâu hơn mở bằng nút cộng; tìm kiếm theo tên hoặc mã sẽ hiện đường dẫn liên quan.
- Thêm, sửa và ngừng sử dụng danh mục phải xem ảnh hưởng và nhập đúng **Tôi đồng ý**. Máy chủ kiểm tra lại dấu xác nhận; nếu dữ liệu liên quan thay đổi, phải xem lại và xác nhận mới.
- Xóa nhanh cơ cấu là ngừng sử dụng cả nhánh, không xóa lịch sử. Khi còn nhân sự đang làm việc, phải chọn đơn vị tiếp nhận. Các cấp cơ cấu chính vẫn được giữ để tránh làm đứt toàn hệ thống.
- Danh mục mới cập nhật lựa chọn, tra cứu và bộ lọc ở các màn hình. Chứng từ đã ghi nhận giữ thông tin tại thời điểm lập; đổi tên hoặc chuyển cơ cấu không viết lại chứng từ cũ.
- Thư gửi nhập số hóa đơn trực tiếp. Vẫn giữ liên kết hóa đơn trước đây để đối chiếu.
- Không nhận tệp đính kèm mới ở bất kỳ nghiệp vụ nào. Chặn cả API, lệnh dữ liệu và chính sách ghi Storage. Tệp cũ không tự xóa. Chức năng đọc bảng dữ liệu tại Cài đặt vẫn hoạt động; tệp nhập không được lưu làm tệp đính kèm.
- Xuất báo cáo dùng khóa có chủ sở hữu trong cơ sở dữ liệu, tự hết hạn sau 5 phút. Yêu cầu bị từ chối không thể mở khóa của yêu cầu đang chạy; lỗi giới hạn trả 429.
- `/api/health` kiểm tra tiến trình; `/api/health?check=ready` kiểm tra dữ liệu sau khi đăng nhập. Kiểm tra dữ liệu có thời gian chờ tối đa 4 giây và không công khai thông tin nội bộ.
- JSON hoặc biểu mẫu bị hỏng trả 400. API tải tệp đã bỏ trả 410 cho người đã đăng nhập.
- Khôi phục tài khoản theo [quy trình riêng](KHOI_PHUC_TAI_KHOAN.md), không tự đổi mật khẩu người dùng trong kiểm thử.

## Sao lưu cloud

GitHub Actions chuẩn bị chạy hằng ngày khoảng 02:23 giờ Việt Nam; dịch vụ có thể chạy trễ. Mỗi bản được nén và mã hóa AES-256-GCM trước khi chuyển lên artifact riêng tư, giữ 7 ngày. Giới hạn 20 MiB/bản để giữ dung lượng nhỏ. Lưu cả thông tin khôi phục tài khoản và các tệp riêng tư cũ còn được tham chiếu; không mở lại chức năng tải tệp mới.

Mỗi lần chạy phải mở lại bản mã hóa và phục hồi dữ liệu ứng dụng sang PostgreSQL nhúng riêng: đối chiếu từng dòng, liên kết và mã băm tệp trước khi xuất artifact. Việc này không thay thế thử đăng nhập Supabase Auth trên một dự án phục hồi riêng.

Khóa giải mã nằm ở GitHub Secret và bản vận hành tại `.local/cloud-backup-recovery-key`. Chủ dự án cần cất thêm một bản ở nơi được bảo vệ ngoài máy này. Không đưa khóa lên Git hoặc gửi qua chat. Khóa dịch vụ chỉ dành cho công việc vận hành, không thêm vào môi trường Vercel hoặc mã trình duyệt.

Ba GitHub Secrets đã được chuẩn bị: `BACKUP_SUPABASE_URL`, `BACKUP_SUPABASE_SERVICE_KEY`, `CLOUD_BACKUP_KEY`. Có secret không có nghĩa đã có bản sao lưu: chỉ coi lịch hoạt động sau khi job chạy thành công và artifact tải/mở được.

Workflow đặt giới hạn 10 phút/lần, giữ artifact 7 ngày, không tạo R2 và không đổi gói trả phí. Cần theo dõi tổng hạn mức GitHub của tài khoản, bao gồm các dự án khác; không thể bảo đảm chi phí bằng cấu hình của riêng repository.

## Thứ tự phát hành

1. Xác nhận bản sao lưu trước cập nhật đã hoàn tất. Đối chiếu đủ 180 vật tư và số lượng hai kho.
2. Chạy `node scripts/prepare-backend-release.mjs`. Tệp `.local/backend-release/install.sql` chỉ chứa bốn bản nâng cấp 032–035 trong một giao dịch. Áp dụng trên dự án Seoul `ppikjuiwstvrkmevsbpq`, không chạy lại toàn bộ cấu trúc và không áp dụng lên dự án khác.
3. Nếu bất kỳ bước SQL nào lỗi, giao dịch phải được rollback toàn bộ. Không triển khai mã mới khi SQL chưa hoàn tất. Không chạy lại nếu lịch sử đã có phiên bản tương ứng.
4. Chạy `typecheck`, bộ kiểm thử và `build`; cập nhật GitHub/Vercel sau khi đã xác minh cơ sở dữ liệu mới. Không đưa dữ liệu mẫu lên Supabase.
5. Đưa workflow vào nhánh mặc định rồi chạy thử `Encrypted daily database backup`. Kiểm tra quyền truy cập artifact riêng tư, tải một bản, mở bằng khóa và kiểm tra phục hồi. Khi lỗi, xem log đã che dữ liệu; không in snapshot, mật khẩu hoặc khóa.
6. Kiểm tra lại hai tài khoản, cơ cấu tổ chức, xác nhận danh mục, nhập số hóa đơn, xuất báo cáo, trạng thái dữ liệu và số lượng kho trên web thật.

Phiên cập nhật này không có kết nối quản trị SQL Supabase bằng CLI. Công cụ điều khiển trình duyệt đã dừng vì không xác định được URL trên Windows. Nếu chưa áp dụng SQL bằng phiên quản trị hợp lệ, giữ nguyên bản web chính thức và ghi rõ bước kích hoạt còn chờ; không gọi đây là phát hành cloud hoàn tất.

Tham khảo: [Sao lưu Supabase](https://supabase.com/docs/guides/platform/backups), [GitHub mã hóa secret tại máy](https://cli.github.com/manual/gh_secret_set).
