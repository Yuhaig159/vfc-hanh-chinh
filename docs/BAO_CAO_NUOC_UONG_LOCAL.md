# Kiểm tra bản Nước uống trên localhost

Ngày kiểm tra: 26/11/2026. Kết luận: **đạt để tiếp tục thử bản desktop tại máy**. Đây là kiểm tra sau triển khai, không phải đánh giá của một nhóm độc lập hoặc kiểm toán bảo mật toàn diện.

## Kiểm tra nước, vỏ và sổ số lượng

Đã chạy 37 kiểm tra riêng cho nước trong cơ sở dữ liệu thử, cùng 124 kiểm tra cũ; tổng cộng **161/161 đạt**. Các tình huống gồm chưa thiết lập tồn, thiếu quy cách, chốt tồn một lần, nháp, cấp và thu vỏ, trả lại bình đầy, chuyển nơi giữ, ghi lùi ngày, vượt số còn, hai tài khoản cùng trừ tồn, sửa nhầm phiên bản và gửi lại yêu cầu.

Nước và vỏ được ghi theo cùng giao dịch khi giao nhận. Vỏ thu về không tăng nước đầy. Thu trả được phân bổ vào các lần cấp còn chưa trả, có liên kết về phiếu nguồn. Báo cáo đối chiếu được với sổ biến động và số dư hiện tại.

## Kiểm tra đơn đặt và lịch

Đã thử đơn nháp, xác nhận đã đặt, nhận nhiều lần, nhận vượt phần chờ, đóng phần còn lại sau giao một phần và tạo một đơn gốc từ cùng lần lịch với các khóa yêu cầu khác nhau. Lịch tuần, lịch một lần và dời một lần giữ được liên kết với ngày gốc.

Đơn đặt chưa tăng tồn. Báo cáo cấp theo kỳ chỉ tính các lần nhận lại đến hết kỳ đã chọn. Xuất báo cáo giữ số lượng dạng số và đơn vị rõ ràng, có quy cách chai/thùng để đối chiếu.

## Kiểm tra trên trình duyệt

**16/16 luồng nước đạt**, không ghi nhận lỗi JavaScript trong kịch bản. Đã thử thiết lập bằng biểu mẫu, nhà cung cấp, nhận nước kèm trả vỏ, cấp xuống dưới ngưỡng, thu vỏ, đơn giao một phần, lịch tuần, tải tệp, lỗi vượt tồn giữ biểu mẫu, xuất báo cáo, kiểm kê và khôi phục sao lưu.

Các trang nước và Cài đặt nước được mở ở độ rộng 1366 và 1920 px. Đã xem ảnh chụp thật để kiểm tra bảng, thẻ số tồn, lịch, trạng thái chưa thiết lập và dải thông báo bộ mẫu. Định dạng ngày Việt Nam và giờ 24 giờ dùng chung thành phần hiện có.

## Kiểm tra bảo mật và phiên đăng nhập

- Đường dẫn và dữ liệu nước yêu cầu đăng nhập; tài khoản bị ngừng không được đọc/ghi qua cơ sở dữ liệu.
- Vai trò ứng dụng không sửa trực tiếp số dư hay sổ biến động được.
- API thay đổi kiểm tra nguồn yêu cầu, gồm địa chỉ localhost và địa chỉ loopback hợp lệ; nguồn khác bị từ chối.
- Tệp gắn vào đúng hồ sơ được kiểm tra tồn tại, dùng nơi lưu riêng tư và chống trùng nội dung.
- Bộ mẫu có tên phiên riêng. Đăng nhập và đăng xuất bộ mẫu trên cùng hostname không làm mất phiên của bản chính.

Chính sách script của ứng dụng vẫn còn cho phép inline như giới hạn đã nêu trong báo cáo trước. Bản local không thay thế việc cấu hình và kiểm tra HTTPS, chính sách script chặt hơn, dịch vụ đăng nhập và vận hành khi phát hành dùng chung.

## Kiểm tra sao lưu và dữ liệu đang sử dụng

Bản sao trước nâng cấp được giữ trong `.local/backups/pre-water-*`. Số đối chiếu trước/sau nâng cấp cho thấy **180 mặt hàng của kho đang sử dụng giữ nguyên tên và số lượng từng kho**.

Đã khôi phục bộ mẫu vào thư mục mới, kiểm tra cả số bản ghi và dấu đối chiếu của bảng nước, vỏ, phân bổ thu trả, đơn, lịch, kiểm kê và các tệp. Đã khôi phục thử bộ chính vào thư mục riêng và đối chiếu đủ 180 mặt hàng. Không chuyển ứng dụng sang các bộ khôi phục.

Nước của bản chính vẫn **chưa thiết lập**, quy cách chai/thùng còn trống. Các số 24 chai/thùng và số nhập–xuất trong bộ mẫu chỉ là dữ liệu thử trong cơ sở dữ liệu riêng.

## Hồi quy phần đang có

Đã chạy lại **10/10 kiểm tra kho đã chốt** và **18/18 kiểm tra điều hướng/lưu trữ**. Các luồng cũ gồm tìm và lọc kho, quay lại thẻ kho, bảng size, vị trí nhập dữ liệu trong Cài đặt, báo cáo, xuất tệp, truy cập riêng tư và sao lưu. Không ghi nhận lỗi JavaScript trong các kịch bản này.

TypeScript và bản build dùng để chạy thử đều đạt. Bản chính ở cổng 3000 và bộ mẫu ở cổng 3001 dùng cùng bản build, khác dữ liệu và phiên đăng nhập.

## Phạm vi chưa kiểm tra

Chưa kết nối R2, GitHub remote, Supabase/Vercel thật, email nhắc lịch hoặc hệ thống đặt hàng của nhà cung cấp. Điện thoại nằm ngoài phạm vi. Chưa thực hiện thử tải đông người, kiểm toán trợ năng đầy đủ hoặc kiểm thử xâm nhập chuyên sâu. Lịch nhắc hoạt động trong ứng dụng; không tự liên hệ đặt nước.

Bằng chứng chi tiết và ảnh tại thư mục `vfc-water-qa-20261126` bên cạnh dự án; hồi quy lưu trữ tại `vfc-qa-20261126`. Các tệp khôi phục thử và khóa được giữ trong thư mục local riêng tư, không đưa vào mã nguồn.
