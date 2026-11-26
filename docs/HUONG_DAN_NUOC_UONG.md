# Nước uống — hướng dẫn thử trên localhost

## Mở đúng bộ dữ liệu

- **Bộ đang sử dụng:** http://localhost:3000/nuoc-uong. Giữ nguyên kho vật tư hiện có. Nước chưa có số tồn ban đầu và chưa có quy cách thùng thực tế, nên hiển thị **Chưa thiết lập**.
- **Bộ mẫu để thử:** http://localhost:3001/nuoc-uong. Có dải thông báo dữ liệu mẫu; cơ sở dữ liệu và phiên đăng nhập được tách riêng. Dùng bộ này để thử nhập, xuất, thu trả và sửa sai.

Bộ mẫu dùng 24 chai/thùng để kiểm tra quy đổi. Đây chỉ là số thử, không phải quy cách đã xác nhận của VFC. Hai bộ dùng hai phiên đăng nhập riêng để có thể mở cùng lúc.

## Các phần đã có

| Phần | Cách dùng |
|---|---|
| Tổng quan | Xem riêng bình 19L có vòi, không vòi và thùng VFC 500 ml; xem lượng đang chờ giao |
| Nhập – xuất | Tạo phiếu nhập, cấp, nhận lại nước còn nguyên, điều chỉnh; lưu nháp hoặc ghi nhận |
| Vỏ bình | Thu từ nơi sử dụng, trả nhà cung cấp, chuyển nơi giữ, đối chiếu vỏ |
| Đặt nước | Đặt riêng hoặc từ lịch, nhận nhiều lần, xem còn chờ, đóng phần không giao tiếp |
| Lịch đặt hàng | Lịch tháng/danh sách, một lần/hằng tuần/cách tuần, dời hoặc bỏ một lần |
| Báo cáo | Nhập xuất tồn theo tháng/quý/năm, vỏ, cấp theo người/nơi; xuất báo cáo |
| Kiểm kê | Chụp số sổ hôm nay, nhập thực tế và lý do lệch; chụp lại khi sổ đã thay đổi |
| Khóa tháng | Khóa tháng đã kết thúc, mở lại tháng gần nhất có lý do; riêng với kho vật tư |

## Một lượt thử ngắn

1. Mở bộ mẫu, vào **Nước uống** và xem số đang còn của từng loại.
2. Bấm **Nhập nước**, chọn nhà cung cấp, chọn loại nước, nhập số thực nhận. Nếu trả vỏ cùng chuyến, điền số vỏ thực trả ở phần riêng.
3. Bấm **Cấp nước**, chọn người, phòng ban hoặc khu vực nhận. Chọn loại và số lượng; ghi nhận rồi xem tác động trên phiếu.
4. Thử đưa một loại về đúng 5: chưa có nhắc dưới ngưỡng. Đưa tiếp xuống 4: hiện **Cần đặt thêm**. Với chai VFC, ngưỡng là 5 thùng quy đổi.
5. Vào **Vỏ bình → Thu vỏ bình**, chọn đúng nơi trả. Thu 1 vỏ sẽ tăng số vỏ rỗng và giảm số chưa thu của nơi đó; số nước đầy giữ nguyên.
6. Vào **Đặt nước**, tạo đơn. Tồn chưa đổi. Mở đơn, bấm **Ghi nhận hàng nhận** và thử nhận ít hơn số đặt để xem phần còn chờ.
7. Vào **Lịch đặt hàng**, tạo một lịch tuần. Chọn lần cần đặt và tạo đơn từ lịch. Khi đã có đơn, lịch dẫn về đúng đơn đó.
8. Mở **Báo cáo**, chọn tháng, quý hoặc năm; đối chiếu tồn cuối và tải báo cáo.

Nhập / cấp / thu / trả chỉ đổi số sau khi ghi nhận thành công. Nháp và đơn đang chờ không cộng/trừ tồn. Phiếu đã ghi dùng **Đảo phiếu** có lý do; nếu đã có phiếu phụ thuộc, cần xử lý phần liên quan trước.

## Theo dõi vỏ

Bình đầy ở kho, vỏ rỗng tại kho và bình đã cấp chưa thu vỏ là ba phần theo dõi khác nhau. Nơi giữ có thể là nhân sự, phòng ban hoặc một khu vực. Thu/nhận lại được phân bổ vào các lần cấp còn chưa trả của cùng nơi và loại bình, theo lần cũ trước; chi tiết phiếu lưu liên kết để kiểm tra lại.

Chênh lệch nhà cung cấp bằng đầu kỳ cộng vỏ nhận cùng nước, trừ vỏ đã giao lại. Màn hình này theo dõi số lượng; chưa quản lý tiền cọc.

## Khi nhập số thật cho nước

Vào **Cài đặt → Thiết lập nước uống**:

1. Điền số chai thực tế trong một thùng VFC, lưu quy cách và ngưỡng.
2. Thêm nhà cung cấp. Điền chênh lệch vỏ đầu kỳ nếu đã có số đối chiếu.
3. Chọn ngày bắt đầu nước; nhập bình đầy, thùng/chai, vỏ rỗng và bình đã cấp chưa thu vỏ. Nhập 0 ở phần đã xác định không có.
4. Kiểm tra và chốt tồn đầu. Số bình đầu kỳ chưa biết nơi giữ được xếp riêng; có thể chuyển sang nơi giữ cụ thể bằng **Chuyển nơi giữ bình**.

Tồn nước có ngày bắt đầu riêng. Quy cách được giữ khi đã có số liệu liên quan; tồn đầu đã chốt được sửa bằng điều chỉnh hoặc kiểm kê có căn cứ. Việc chốt nước không đổi số chốt kho vật tư.

## Giới hạn của bản local

Lịch nhắc trong ứng dụng; người sử dụng chủ động liên hệ và xác nhận đã đặt. Không gửi đơn cho nhà cung cấp hoặc gửi nhắc qua email/điện thoại. Khi mở lại ứng dụng, các ngày quá hạn được tính lại theo ngày Việt Nam.

Tệp giao nhận dùng nơi lưu riêng tư hiện có. Sao lưu mã hóa đã bao gồm bảng nước, vỏ, liên kết thu trả, đơn, lịch và kiểm kê; khôi phục kiểm tra số bản ghi và dấu đối chiếu. R2 vẫn chưa kết nối.

Kiểm kê chụp số sổ ngày hiện tại. Màn hình cấp theo nơi nhận hiển thị tối đa 1.000 dòng trong kỳ; xuất danh sách hỗ trợ tối đa 20.000 dòng và báo rõ nếu vượt giới hạn. Lịch lặp hỗ trợ tuần/cách tuần trong lần đầu.
