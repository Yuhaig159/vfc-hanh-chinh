# Sử dụng kho vật tư

## Dữ liệu ban đầu

Số tồn chốt ngày **26/11/2026** đã được nạp vào sổ: 127 mặt hàng kho chính và 53 mặt hàng kho phụ. Không cần xác nhận lại. Lịch sử trước ngày chốt không được cộng/trừ thêm vào số này.

Mở **Kho vật tư → Tồn kho** để xem cả hai kho hoặc lọc riêng từng kho. Có thể tìm không dấu, lọc nhóm và tình trạng; quần áo có bảng kích cỡ riêng. Chọn tên mặt hàng để xem thẻ kho.

Số tồn âm ban đầu được giữ nguyên và đánh dấu. Khi có thông tin thay đổi thực tế, lập phiếu điều chỉnh hoặc nhập kho có căn cứ. Không sửa trực tiếp số tồn đã chốt.

Đơn vị chưa được cung cấp dùng tên trung tính “Đơn vị”. Có thể cập nhật đơn vị đúng trong danh mục trước khi phát sinh nghiệp vụ mới của mặt hàng, không cần qua bước xác nhận số dư.

## Ghi nhận nghiệp vụ

- **Nhập kho:** chọn kho nhận, ngày, giờ nếu biết, mặt hàng và số lượng.
- **Cấp / Cho / Hủy:** kho chính cấp nội bộ; kho phụ ghi phương thức, bên nhận và ghi chú.
- **Chuyển kho:** chọn kho đi và kho nhận. Tổng số lượng công ty không đổi.
- **Nhận lại:** liên kết phiếu cấp; hàng không dùng được vào kho phụ và vẫn được theo dõi số lượng.
- **Kiểm kê:** kiểm kê riêng từng kho, nhập số thực tế và lý do chênh lệch.
- **Sửa sai:** đảo phiếu nghiệp vụ hoặc lập phiếu điều chỉnh có căn cứ. Tồn ban đầu không có thao tác đảo.

Sau khi ghi nhận, ứng dụng mở đúng phiếu vừa tạo. Bản nháp chưa thay đổi số tồn. Các thao tác mới được kiểm tra số lượng, thời điểm, kỳ kho, phiên bản và trùng yêu cầu.

## Báo cáo

Báo cáo kho bắt đầu theo dõi từ 26/11/2026. Số tồn ban đầu nằm trong phần tồn đầu của kỳ bao gồm ngày bắt đầu, không tính là hàng mới nhập. Chọn tháng/quý/năm và kho để xem. Nút **Xuất Excel** tải bảng số liệu đang quản lý.

Ngày dùng **dd/mm/yyyy**; giờ dùng **00:00–23:59**. Để trống giờ nếu chưa rõ thời điểm thực tế.

## Người sử dụng và truy cập

Các tài khoản đang hoạt động có cùng quyền nghiệp vụ. Mỗi người nên dùng tài khoản riêng để lịch sử ghi đúng người thực hiện.

Trên máy đang chạy ứng dụng, mở http://localhost:3000. Người dùng máy khác trong mạng VFC cần địa chỉ dùng chung được cấu hình riêng; bản hiện tại vẫn chỉ lắng nghe trên máy chạy app. Các máy phải dùng chung một cơ sở dữ liệu để cùng cập nhật tồn.
