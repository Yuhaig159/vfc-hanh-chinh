# Cập nhật định dạng ngày giờ — 26/11/2026

- Ô nhập ngày dùng dd/mm/yyyy, có kiểm tra ngày thực tế và năm nhuận. Các ô dùng chung ở thư gửi, hóa đơn, phiếu kho và kiểm kê.
- Ô nhập giờ dùng hh:mm, 00:00–23:59, hoạt động độc lập với định dạng 12/24 giờ của trình duyệt. Bỏ trống nếu không rõ giờ. Lưu nháp cũng kiểm tra định dạng.
- Nhật ký, báo cáo, sổ và tệp xuất hiển thị ngày đủ hai chữ số và năm đủ bốn chữ số, theo giờ Việt Nam.
- Mẫu và phần xem trước Excel dùng dd/mm/yyyy; vẫn đọc ngày ISO của mẫu cũ. Chuẩn hóa ngày được kiểm tra trước khi nhập, không đảo ngày/tháng và không tự chấp nhận ngày không tồn tại.
- Cơ sở dữ liệu vẫn dùng kiểu ngày/giờ chuẩn để lưu và tính toán. Có ràng buộc từ chối 24:00 ngay cả khi bỏ qua giao diện.
- Hai tài khoản đang hoạt động có cùng quyền xác nhận. Kiểm tra bằng cơ sở dữ liệu riêng đã xác nhận tài khoản thứ hai được lưu đúng là người thực hiện. Không xác nhận thử trên dữ liệu Excel thật.

## Kiểm tra

- `pnpm typecheck`: đạt.
- `pnpm build`: đạt; bản localhost đã khởi động lại.
- `pnpm test`: 88/88 đạt.
- `node tests/vietnamese-format.e2e.mjs`: 5/5 đạt, không có lỗi JavaScript. Kiểm tra bằng trình duyệt tiếng Anh, bao gồm sáu loại phiếu kho, thư gửi, hóa đơn, kiểm kê, xem trước Excel và lưu phiếu với 03/04/2026 23:59.
- Phiếu nhập mẫu do kiểm tra tạo đã được đảo. Không ghi đè hay sửa số dư đối chiếu thật.
- Bằng chứng: `.local/evidence/vietnamese-format/results.json`, `.local/evidence/vietnamese-format/stock-form.png`.

Hướng dẫn bàn giao xác nhận: [HUONG_DAN_THU_KHO_XAC_NHAN.md](HUONG_DAN_THU_KHO_XAC_NHAN.md). Chưa thay đổi cấu hình truy cập từ máy khác trong đợt này.
