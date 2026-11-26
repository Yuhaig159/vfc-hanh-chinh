# Cập nhật phòng ban, người gửi và nhân sự — 26/11/2026

## Thay đổi trên localhost

- Bổ sung đủ 23 đơn vị: bảy phòng/bộ phận, hai nhánh và 14 khu vực trực thuộc. Có 21 đơn vị trực tiếp dùng để ghi người gửi/nhân sự; hai nhánh dùng để nhóm và lọc toàn nhánh. Giữ các đơn vị cũ ở trạng thái ngừng sử dụng để không mất tham chiếu lịch sử.
- Người gửi thư nhập họ tên trực tiếp, có gợi ý từ các thư đã gửi. Chọn gợi ý có thể điền phòng ban còn sử dụng. Không tạo nhân sự mới khi lưu tên người gửi. Mẫu nhập thư cũng dùng họ tên.
- Báo cáo người gửi tổng hợp theo tên đã ghi nhận, chuẩn hóa khoảng trắng/chữ hoa thường nhưng giữ dấu tiếng Việt. Liên kết báo cáo mở đúng danh sách thư theo tên. Người trùng họ tên có thể được gộp trong báo cáo thư; vật tư vẫn phân biệt bằng mã nhân sự.
- Bỏ nút **Thêm thư gửi** tại Tổng quan.
- Nhân sự có mã bắt buộc, chức vụ, chức danh, giới tính, ngày vào làm/nghỉ việc. Danh sách phân trang 50 người. Ô chọn ở phiếu kho, nước uống và báo cáo tìm từ máy chủ theo mã hoặc tên; không giới hạn trong 100 người đầu.
- Nhập lại danh sách nhân sự cập nhật người cùng mã và kiểm tra phiên bản để tránh ghi đè bản vừa được sửa. Thông tin bổ sung để trống giữ dữ liệu cũ. Có xem trước theo trang, phân biệt thêm mới/cập nhật; toàn đợt được hoàn tác nếu một dòng ghi không thành công.
- Xuất danh sách lấy toàn bộ nhân sự thay vì chỉ phần tải chung. Không tự ngừng người vắng trong tệp cập nhật.
- Khi nhận lại vật tư, chỉ tải các dòng cấp còn được trả của người đã chọn. Bộ nhớ đệm đọc xóa sau khi có ghi dữ liệu. Bản sao lưu mới đối chiếu nội dung đơn vị/nhân sự khi phục hồi, đồng thời vẫn hỗ trợ gói cũ.

## Kiểm chứng và phạm vi

- Build và kiểm tra TypeScript thành công.
- Bộ kiểm thử nghiệp vụ gồm 175 trường hợp. Kiểm tra bổ sung sau cập nhật bảo vệ dữ liệu và sao lưu gồm 31 trường hợp, có phần trùng với bộ đầy đủ; không cộng hai con số thành tổng.
- Thử qua trình duyệt trên bản mẫu riêng: nhập 1.500 người, xem trước 50 dòng/trang, tìm người cuối danh sách, xuất đủ danh sách, cập nhật lại theo mã, giữ thông tin bổ sung, nhập tên người gửi mới, gợi ý lần sau và lọc toàn nhánh.
- Trong lượt kiểm tra trình duyệt đầu, bước đóng hộp thoại gặp lỗi ở mã kiểm thử do có cả nút đóng góc trên và nút Đóng ở dưới. Đã sửa bộ kiểm thử để chọn rõ nút dưới, rồi chạy lại luồng kho, nước uống và báo cáo; cả ba đạt. Không coi lỗi bộ kiểm thử này là lỗi chức năng đã được xác minh.
- Kiểm tra đọc trên dữ liệu chính: 10/10 tình huống tồn kho đạt, không có lỗi JavaScript trên các trang đã thử. Mã đối chiếu toàn bộ 180 mặt hàng và 122 thư giống trước cập nhật; không thêm 1.500 người giả vào dữ liệu chính.
- Ảnh kiểm tra giao diện lưu trong `.local/evidence/people`, gồm giao diện thực sau khi hết màn hình chờ. Kết quả đọc dữ liệu trước/sau nằm ở `.local/evidence/people-live-before.json` và `people-live-after.json`.
- Có bản sao trước cập nhật ở `.local/backups/pre-people-20261126-140554`.

Đây là kiểm thử cho phạm vi thay đổi trên local. Chưa có kết luận vận hành cloud, liên kết R2 hoặc thử nghiệm đầy đủ 1.500 người nhận đồng phục trong một đợt cấp.

## Phần còn phụ thuộc tài liệu

Chưa nhận tệp quy chế và định mức mà người dùng sẽ đính kèm. Chưa cấu hình số lượng tự động, chu kỳ, đối tượng, khấu trừ phần đã cấp hoặc ngoại lệ. Chưa hoàn tất màn hình lập và ghi cấp hàng loạt theo quy chế.

Phương án triển khai tiếp nằm trong [Phương án cấp phát nhân sự 2027](./PHUONG_AN_CAP_PHAT_NHAN_SU_2027.md). Phiếu cấp riêng lẻ hiện có vẫn sử dụng được.

## Nơi kiểm tra

- Dữ liệu chính: `http://localhost:3000`.
- Bản mẫu riêng: `http://localhost:3001`; có dải thông báo dữ liệu mẫu. Mọi phép thử ghi trong lần cập nhật này chạy ở bản mẫu hoặc cơ sở dữ liệu kiểm thử tách riêng.

Vào **Danh mục → Phòng ban** để xem cơ cấu; **Danh mục → Nhân sự** để tra cứu; **Thư gửi → Thêm thư gửi** để thử nhập tên. Chức năng nhập danh sách chỉ nằm tại **Cài đặt → Nhập dữ liệu**.
