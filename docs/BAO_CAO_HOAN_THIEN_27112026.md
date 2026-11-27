# Báo cáo cập nhật VFC Hành Chính — 27/11/2026

## Đã phát hành chính thức

Bản cập nhật đã chạy tại **https://vfc-hanh-chinh.vercel.app**, kết nối Supabase Seoul. Bốn bản nâng cấp 032–035 đã được áp dụng trong một giao dịch; cơ sở dữ liệu hiện ở phiên bản `202611270035`. Mã ứng dụng đã được đưa lên nhánh `main`, Vercel báo `READY` và địa chỉ chính thức đã trỏ vào bản mới. Thao tác ghi dữ liệu đã mở lại lúc 15:57 ngày 27/11/2026, giờ Việt Nam.

Đối chiếu trước và sau nâng cấp: **53 bảng nghiệp vụ giữ nguyên**, gồm **180 vật tư, 5 thư gửi** và toàn bộ số lượng của hai kho. Phần thay đổi có chủ đích là cơ cấu tổ chức, thiết lập vận hành và cấu trúc dữ liệu. Không nạp dữ liệu mẫu lên cloud.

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
- Kiểm tra nguồn tự động trên GitHub đã hoạt động khi đẩy nhánh hoặc tạo yêu cầu hợp nhất; lần chạy trên `main` đã đạt.
- Sao lưu cloud mã hóa hằng ngày đã hoạt động, giữ artifact riêng tư 7 ngày, giới hạn 20 MiB/bản; có kiểm tra mở bản mã hóa và phục hồi dữ liệu ứng dụng sang cơ sở dữ liệu riêng. Không tạo R2 hoặc nâng gói trả phí.

## Kiểm tra đã hoàn tất

- **245 kiểm thử đạt trên 19 tệp**, tổng hợp theo lần chạy mới nhất của từng tệp. Lần chạy toàn bộ ban đầu có ba ca cần cập nhật sau khi bỏ tải tệp/sửa dữ liệu mẫu; các tệp liên quan đã được sửa và chạy lại đạt. Không coi kết quả ban đầu là đạt toàn bộ.
- TypeScript và bản dựng sản xuất đạt.
- Kiểm tra giao diện tại 1440×900, 1280×720 và 1024×768: không tràn ngang trang; cây cơ cấu, danh sách chọn và xác nhận hoạt động.
- Kiểm tra HTTP trên dữ liệu mẫu riêng: JSON sai trả 400; tải tệp mới trả 410; ba yêu cầu xuất đồng thời trả 200, 429, 429.
- Luồng số hóa đơn trực tiếp đạt tại danh sách thư, chi tiết, báo cáo, xuất bảng và kiểm tra nhập dữ liệu. Số hóa đơn mới không bắt buộc tạo trước trong sổ hóa đơn.
- Sao lưu/khôi phục tại máy, kiểm tra mã hóa và đối chiếu dữ liệu ứng dụng phục hồi đạt trên dữ liệu thử.
- Không nạp dữ liệu mẫu hoặc ghi thử nghiệp vụ vào Supabase chính thức.

Bằng chứng tại máy: `.local/backend-release/` và `test-results/directory-backend/`. Đây là các thư mục không đưa lên Git.

## Kiểm tra trên bản chính thức

- Hai tài khoản hiện có xác thực thành công, đọc được các phân hệ và nhận đúng số lượng hai kho. Kiểm tra dùng liên kết một lần do máy quản trị tạo, không gửi email, không đổi mật khẩu; chỉ đăng xuất phiên kiểm tra.
- Kiểm tra dữ liệu trả đúng phiên bản `202611270035`; số dư khớp sổ kho. Một số tồn âm ban đầu vẫn giữ nguyên theo dữ liệu đã chốt của người dùng.
- Trang Cơ cấu tổ chức hiển thị Khối chức năng; trang tạo thư có trường số hóa đơn và không có ô tải tệp.
- HTTP: kiểm tra dữ liệu, đọc tồn, cơ cấu, tạo thư và trạng thái sao lưu trả 200; tải tệp trả 410; JSON nhập dữ liệu sai trả 400.
- Cả hai tài khoản bị từ chối lệnh tải tệp và thay danh mục khi thiếu xác nhận. Người chưa đăng nhập không đọc được nghiệp vụ; cả người dùng lẫn người chưa đăng nhập đều không gọi được hàm sao lưu quản trị.
- Toàn bộ bảng nghiệp vụ công khai đã bật bảo vệ theo hàng; không còn chính sách cho phép ghi tệp mới vào vùng lưu trữ của app.
- [Kiểm tra nguồn trên nhánh chính](https://github.com/Yuhaig159/vfc-hanh-chinh/actions/runs/45968939010) đạt. [Lần sao lưu cloud đầu tiên](https://github.com/Yuhaig159/vfc-hanh-chinh/actions/runs/45969054057) đạt và đã ghi trạng thái thành công trong ứng dụng.
- Đã tải artifact mã hóa từ GitHub về, mở và phục hồi thử thành công **56 bảng, 948 dòng, 1 tệp cũ** sang cơ sở dữ liệu riêng. Bản sao lưu chứa thông tin hai tài khoản được mã hóa. Lịch chạy khoảng **02:23 giờ Việt Nam hằng ngày**, có thể trễ do hàng đợi GitHub.

Phạm vi phục hồi đã thử là dữ liệu ứng dụng, liên kết giữa các bảng và mã băm tệp. Chưa diễn tập dựng lại toàn bộ dịch vụ Supabase Auth trên một dự án cloud mới; kiểm tra đăng nhập hai tài khoản hiện tại không thay thế diễn tập đó. Các lần ghi nghiệp vụ hợp lệ được kiểm thử trên dữ liệu riêng, không tạo chứng từ thử trong dữ liệu thật.

Chi tiết triển khai: [Hướng dẫn cập nhật backend](TRIEN_KHAI_BACKEND_27112026.md). Khôi phục tài khoản: [Quy trình quản trị](KHOI_PHUC_TAI_KHOAN.md).
