# Sửa nhanh mặt hàng và thanh lưu cố định — 27/11/2026

## Cách sử dụng

Vào **Danh mục → Mặt hàng → Sửa nhanh**. Các ô mã, tên, đơn vị cơ sở, mức tối thiểu và trạng thái trở thành trường nhập ngay tại bảng. Bộ lọc được giữ và khóa trong lúc sửa; thứ tự cùng vị trí bảng không bị đặt lại. Dòng đã thay đổi được đánh dấu và có nút hoàn tác riêng.

Thanh dưới màn hình hiển thị số mặt hàng đã sửa, nút hủy và nút lưu. Thanh này nằm ngoài vùng cuộn, không đè lên dữ liệu. Bấm lưu, xem ảnh hưởng và nhập **Tôi đồng ý**. Chỉ những dòng đã thay đổi được gửi đi, tối đa 500 mặt hàng mỗi đợt.

Nếu có dòng lỗi, không lưu bất kỳ dòng nào trong đợt; phần đang nhập vẫn ở trên bảng. Thông báo chỉ rõ mặt hàng liên quan. Khi một dòng đã được người khác sửa, có thể lấy bản mới riêng dòng đó và tiếp tục giữ các dòng đang sửa khác.

Nhóm vật tư, số chữ số lẻ, quy cách và ghi chú không hiển thị trên bảng được giữ nguyên. Chức năng sửa từng mặt hàng vẫn dùng cho các thông tin bổ sung này. Sửa danh mục không trực tiếp sửa số tồn. Các quy tắc khóa đơn vị sau phát sinh và việc hoàn thiện đơn vị ban đầu vẫn áp dụng như trước.

## Thanh thao tác dùng chung

Thanh lưu/xác nhận cố định được dùng ở biểu mẫu thư gửi, cấp phát, ký nhận, nhập dữ liệu, thiết lập và chốt tồn nước, cùng các cửa sổ nhập phiếu, kiểm kê, sửa danh mục và xác nhận. Trong cửa sổ, tiêu đề và nút thao tác đứng yên, phần nội dung giữa cuộn riêng.

Nút gửi biểu mẫu vẫn thuộc đúng biểu mẫu ban đầu, kể cả khi được đưa ra vùng cuộn khác. Kiểm tra trường bắt buộc, giá trị theo biểu mẫu và các luồng xác nhận được giữ. Nội dung các cửa sổ đang đóng chỉ được dựng khi mở để giảm số ô nhập không cần thiết trong danh sách nhiều mặt hàng.

## Backend và triển khai

Migration `202611270038` thêm một lệnh lưu cả đợt trong cùng giao dịch, kiểm tra quyền, giới hạn số dòng, xác nhận ảnh hưởng, phiên bản từng mặt hàng và khóa dùng chung. Yêu cầu gửi lại cùng mã thao tác không ghi lặp. Kiểm tra mã trùng, đơn vị được phép, số lượng chữ số lẻ và nhật ký nghiệp vụ tiếp tục đi qua các quy tắc hiện có.

Đã sao lưu mã hóa trước cập nhật và thử lệnh trên Supabase Seoul bằng giao dịch hoàn tác; không lưu thay đổi thử vào mặt hàng thật.

## Kiểm tra

- 264 kiểm thử đạt trên 21 tệp; TypeScript đạt.
- Có kiểm thử lưu nhiều dòng, chống trùng mã, lưu lặp, phiên bản cũ, ảnh hưởng thay đổi, quyền truy cập và hoàn tác cả đợt khi một dòng lỗi.
- Giao diện kiểm tra trên bộ dữ liệu mẫu riêng gồm 198 mặt hàng. Lưu hai dòng thành công; lỗi đổi đơn vị giữ cả hai dòng đang sửa và không lưu một phần.
- Nút lưu ngoài vùng cuộn vẫn kiểm tra trường bắt buộc và gửi đúng biểu mẫu. Hai biểu mẫu thiết lập/chốt tồn nước không bị lẫn dữ liệu.
- Kiểm kê 198 dòng giữ nút xác nhận đứng yên và không che ô đang nhập ở dòng cuối.
- Không tràn ngang trang tại 1440, 1280 và 1024 px. Số tồn cùng thông tin ngoài bảng được đối chiếu không thay đổi.

Bằng chứng tại `test-results/item-bulk-edit/` và `.local/item-bulk-release/`, không đưa dữ liệu thật hoặc khóa lên Git.
