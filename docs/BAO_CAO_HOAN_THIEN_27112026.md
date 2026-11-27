# Báo cáo cập nhật VFC Hành Chính — 27/11/2026

## Kết quả tại máy

Bản cập nhật đã chạy trên http://localhost:3000 với dữ liệu tại máy. Có bản sao lưu trước khi nâng cấp. Đối chiếu sau nâng cấp: đủ **180 vật tư**, số lượng kho chính, kho phụ và tổng hai kho không thay đổi.

### Cơ cấu tổ chức và danh mục

- Đổi tên tab Phòng ban thành **Cơ cấu tổ chức**.
- Thêm **Khối chức năng** dưới Nông dược, gom NSHC, TCKT, QTRR và Cung ứng. Có thể sửa tên khối.
- Mặc định mở hai cấp. Dùng dấu cộng bên phải để xem cấp sâu hơn; có tìm theo tên hoặc mã.
- Có thêm, sửa trực thuộc và xóa nhanh. Xóa là ngừng sử dụng cả nhánh để giữ lịch sử; nếu còn nhân sự đang làm việc phải chọn đơn vị tiếp nhận.
- Thêm/sửa danh mục, cập nhật công việc và cỡ, nhập danh mục hàng loạt đều phải xem ảnh hưởng và nhập đúng **Tôi đồng ý**. Kiểm tra được thực hiện tại máy chủ, không chỉ ở giao diện.
- Khi dữ liệu liên quan vừa thay đổi, xác nhận cũ bị từ chối. Gợi ý và bộ lọc ở các màn hình lấy danh mục mới. Chứng từ đã ghi nhận và danh sách chốt cấp phát giữ thông tin lịch sử.

### Bỏ tải tệp

- Gỡ giao diện đính kèm tại Thư gửi, Nước uống và các đợt cấp phát.
- Thư gửi nhập **số hóa đơn trực tiếp**, có thể bổ sung sau; giữ liên kết hóa đơn cũ để đối chiếu.
- Chặn nhận tệp mới ở HTTP, lệnh cơ sở dữ liệu và chính sách ghi Storage. Không tự xóa tài liệu cũ.
- Chức năng nhập bảng dữ liệu tại Cài đặt vẫn được giữ. Tệp chỉ được đọc để lấy dữ liệu, không lưu thành tệp đính kèm.

### Backend

- Khóa xuất báo cáo có chủ sở hữu trong cơ sở dữ liệu, dùng chung giữa các tiến trình và tự hết hạn. Yêu cầu bị từ chối không mở khóa của yêu cầu khác.
- Có kiểm tra kết nối dữ liệu sau đăng nhập; vẫn giữ kiểm tra tiến trình riêng.
- Yêu cầu JSON/biểu mẫu sai định dạng trả 400; giới hạn xuất trả 429; chức năng tải tệp đã bỏ trả 410.
- Có hướng dẫn và công cụ khôi phục tài khoản cho chủ dự án. Không đổi mật khẩu tài khoản thật trong lần kiểm thử này.
- Chuẩn bị kiểm tra nguồn tự động trên GitHub khi đẩy nhánh hoặc tạo yêu cầu hợp nhất.
- Chuẩn bị sao lưu cloud mã hóa hằng ngày, giữ artifact riêng tư 7 ngày, giới hạn 20 MiB/bản; có kiểm tra mở bản mã hóa và phục hồi dữ liệu ứng dụng sang cơ sở dữ liệu riêng. Không tạo R2 hoặc nâng gói trả phí.

## Kiểm tra đã hoàn tất

- **245 kiểm thử đạt trên 19 tệp**, tổng hợp theo lần chạy mới nhất của từng tệp. Lần chạy toàn bộ ban đầu có ba ca cần cập nhật sau khi bỏ tải tệp/sửa dữ liệu mẫu; các tệp liên quan đã được sửa và chạy lại đạt. Không coi kết quả ban đầu là đạt toàn bộ.
- TypeScript và bản dựng sản xuất đạt.
- Kiểm tra giao diện tại 1440×900, 1280×720 và 1024×768: không tràn ngang trang; cây cơ cấu, danh sách chọn và xác nhận hoạt động.
- Kiểm tra HTTP trên dữ liệu mẫu riêng: JSON sai trả 400; tải tệp mới trả 410; ba yêu cầu xuất đồng thời trả 200, 429, 429.
- Luồng số hóa đơn trực tiếp đạt tại danh sách thư, chi tiết, báo cáo, xuất bảng và kiểm tra nhập dữ liệu. Số hóa đơn mới không bắt buộc tạo trước trong sổ hóa đơn.
- Sao lưu/khôi phục tại máy, kiểm tra mã hóa và đối chiếu dữ liệu ứng dụng phục hồi đạt trên dữ liệu thử.
- Không nạp dữ liệu mẫu hoặc ghi thử nghiệp vụ vào Supabase chính thức.

Bằng chứng tại máy: `.local/backend-release/` và `test-results/directory-backend/`. Đây là các thư mục không đưa lên Git.

## Phần cloud còn chờ kích hoạt

**Chưa phát hành bản cập nhật này lên web chính thức.** Phiên điều khiển trình duyệt bị dừng vì không xác định được URL trên Windows; CLI hiện không có quyền quản trị SQL Supabase. Khóa dịch vụ đang có không thay thế quyền chạy thay đổi cấu trúc.

Đã chuẩn bị bốn bản nâng cấp 032–035 và tệp giao dịch `.local/backend-release/install.sql`. Cần áp dụng trên dự án Seoul, sau đó mới cập nhật Vercel và đưa lịch sao lưu vào nhánh mặc định. Ba GitHub Secrets phục vụ sao lưu đã được cấu hình, nhưng **chưa có lần sao lưu cloud định kỳ mới được kích hoạt thành công**.

Không gộp mã mới vào nhánh chính khi SQL chưa được áp dụng. Việc khôi phục đầy đủ Supabase Auth và kiểm thử ghi có đăng nhập trên cloud vẫn cần thực hiện sau bước này. Bản web chính thức hiện tại được giữ nguyên.

Chi tiết triển khai: [Hướng dẫn cập nhật backend](TRIEN_KHAI_BACKEND_27112026.md). Khôi phục tài khoản: [Quy trình quản trị](KHOI_PHUC_TAI_KHOAN.md).
