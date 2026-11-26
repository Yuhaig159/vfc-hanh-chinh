# Tồn kho ban đầu ngày 26/11/2026

## Trạng thái đang dùng

- Đã nạp 180 mặt hàng: 127 kho chính, 53 kho phụ.
- Dùng nguyên số tồn hiện có đã chốt đến ngày 26/11/2026. Không tính lại từ lịch sử và không cộng/trừ các giao dịch cũ lần nữa.
- Không có bước xác nhận lại. Dữ liệu được dùng trực tiếp trong sổ nghiệp vụ, thẻ kho, kiểm kê và báo cáo.
- Bao thư nhỏ: 8.158. Áo nữ tay dài 43: −1, giữ nguyên và đánh dấu tồn âm.
- Tồn ban đầu cố định; thao tác thay đổi thực tế dùng phiếu nghiệp vụ có lịch sử. Thao tác mới không được làm tăng thiếu hụt hoặc tạo âm tồn mới sau khi đã xử lý thiếu hụt.
- Đơn vị chưa được cung cấp dùng tên trung tính “Đơn vị”; không tự suy đoán là cái, bộ, mét hay ram. Có thể đổi đơn vị đúng trong danh mục trước khi có nghiệp vụ mới.

## Giao diện

- Tồn kho và bảng kích cỡ áo dùng chung sổ kho hiện tại.
- Tổng quan hiển thị hai kho và số lượng theo từng mặt hàng.
- Đã bỏ tên tệp, tọa độ ô, nhãn nguồn dữ liệu, số đề xuất và các bước xác nhận số dư.
- Trong các nhãn giao diện chỉ giữ từ Excel ở nút “Xuất Excel”.
- Đường dẫn cũ đến bước xác nhận chuyển sang màn hình tồn kho.

## Bảo toàn dữ liệu

Chuyển đổi thực hiện trên bản sao của cơ sở dữ liệu; bộ trước chuyển đổi vẫn nguyên ở `.local/postgres/`. Bộ đang dùng được chọn bởi `.local/database-profile.json`. Phần thư gửi, tệp đính kèm của thư và tài khoản được giữ lại. Lịch sử kho trước chuyển đổi được giữ nội bộ để truy vết; không hiển thị như nghiệp vụ mới.

Khởi tạo chỉ một lần. Khởi động lại hoặc gọi khởi tạo lại cùng dữ liệu không đặt lại số tồn và không xóa giao dịch mới. Tồn ban đầu không thể đảo bằng thao tác thông thường; sửa sai sau ngày chốt dùng phiếu điều chỉnh.

Khi sao lưu/khôi phục, giữ cấu hình bộ đang dùng, cơ sở dữ liệu đúng theo cấu hình và các tệp đính kèm; không mặc định lấy thư mục cơ sở dữ liệu cũ.

## Kiểm tra

- Kiểm tra kiểu dữ liệu và build: đạt.
- 98 kiểm tra tự động trên cơ sở dữ liệu riêng: đạt, gồm dùng đúng số tồn hiện tại, chống nạp lại, chống cộng trùng lịch sử, bảo vệ tồn ban đầu bằng 0, xử lý âm tồn ban đầu, chuyển kho, báo cáo và kiểm kê.
- 10 kiểm tra trình duyệt trên bộ dữ liệu đang dùng: đạt; chỉ đọc, không ghi thử lên số tồn thật.
- Kiểm tra sau khởi tạo so sánh từng mặt hàng và từng kho: đủ 180 giá trị trùng số đã được cung cấp.
- Bằng chứng tại máy: `.local/initial-inventory-verification.json`, `.local/evidence/initial-inventory/results.json`.

Hướng dẫn hiện hành: [Sử dụng kho vật tư](HUONG_DAN_SU_DUNG_KHO.md).
