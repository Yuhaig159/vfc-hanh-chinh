# Kết quả triển khai cấp phát theo quy định 138

Ngày cập nhật: 26/11/2026. Phạm vi: web trên máy tính, localhost; chưa triển khai cloud.

## Kết quả

Đã nối danh sách nhân sự, công việc, cỡ, định mức, quy cách xuất, đợt cấp, phiếu kho, lịch sử và ký nhận. Hướng dẫn thao tác ở [Hướng dẫn cấp phát đồng phục 138](./HUONG_DAN_CAP_PHAT_DONG_PHUC_138.md).

Giữ riêng các trường hợp người dùng đã chọn xử lý sau: thủ kho PCO và trưởng trạm Khử trùng có dòng định mức chồng lấn; nón bảo hiểm và ba lô chưa có năm bắt đầu chu kỳ cố định. Cấp bổ sung không trừ định mức định kỳ.

Không tự gán ngành, công việc, cỡ hoặc lịch sử cho nhân sự thật; không nạp 1.500 hồ sơ giả vào bản chính. Dự phòng tối đa 10% không được cộng tự động vào quyền cá nhân.

## Kiểm thử nghiệp vụ và giao diện

- Build và kiểm tra TypeScript thành công; đã loại bỏ cảnh báo khiến cơ chế đóng gói truy vết toàn bộ thư mục dự án.
- 200 kiểm thử tự động đạt, gồm các bộ kho, thư, nước uống, hồ sơ, định dạng Việt Nam, định mức, chống trùng và sao lưu.
- Bộ cấp phát qua trình duyệt đã kiểm tra 14 tình huống: riêng tư dữ liệu/tài liệu, các lựa chọn quy tắc đang áp dụng, sửa công việc/cỡ, quy cách mặt hàng, lập đợt, tổng hợp nhu cầu, mở đợt, giao một phần cho nhiều người, ký nhận sau giao qua đầu mối, xuất dự kiến/thực tế, nhập lịch sử, bổ sung ngoài định mức, nhận lại không tự khôi phục quyền cấp và các trang desktop.
- Có một xác nhận trong bộ kiểm thử ban đầu tìm chuỗi ký nhận khớp tuyệt đối, trong khi ô còn hiển thị ngày xác nhận. Đã sửa cách chọn ô và kiểm tra lại cả giao diện lẫn dữ liệu lưu; hai người nhận đều có xác nhận đúng. Bản kết quả trước và sau kiểm tra lại được giữ để đối chiếu.
- Kiểm thử thêm đính kèm danh sách ký nhận: tải lên, tải lại cùng tệp không tạo bản trùng, tải xuống có đăng nhập giữ đúng nội dung.
- Không phát hiện lỗi JavaScript trong các luồng giao diện đã kiểm tra. Giao diện mới dùng chung màu, kiểu nút, bảng và hộp thoại của hệ thống.

Thử quy mô 1.500 người trong cơ sở dữ liệu tách riêng: lập đợt, đọc tối đa 50 người mỗi trang và tổng hợp nhu cầu theo mặt hàng. Đây không phải bằng chứng đã giao đồng phục thực tế cho 1.500 người; các lần giao hàng loạt được ghi theo từng nhóm đã chọn, tối đa 50 dòng mỗi lần.

## Kiểm thử lưu tệp và phục hồi

Tệp quy định và chứng từ đợt cấp dùng chung nơi lưu riêng tư của ứng dụng. Danh sách đính kèm cũ của Nước uống được giữ nguyên khi mở rộng loại tệp hỗ trợ. Kiểm thử hồi quy bao gồm việc thay đổi chứng từ nước và cập nhật số phiên dữ liệu đúng một lần khi ghi, không tăng lại khi gửi lặp.

Đã tạo gói sao lưu mã hóa trên bản mẫu, phục hồi vào thư mục trống riêng và kiểm chứng:

- Định mức, hồ sơ, quy cách, đợt và các lần giao khớp dấu kiểm trong gói.
- Hai người trong đợt thử vẫn có trạng thái ký nhận đúng.
- Nội dung PDF quy định khớp SHA-256 của tài liệu cung cấp.
- Tệp danh sách ký nhận mẫu phục hồi đúng từng byte.
- Phiên đăng nhập cũ không được giữ lại sau phục hồi.

Tệp ký nhận dùng để thử là dữ liệu mẫu, không phải chữ ký thật. R2 chưa được kết nối; không có bước tải dữ liệu thật lên GitHub hoặc dịch vụ cloud trong lần triển khai này.

## Dữ liệu chính

Kiểm tra đọc sau cập nhật đạt 10/10 tình huống của bộ tồn kho. Toàn bộ 180 mặt hàng và 122 thư giữ nguyên so với trước cập nhật.

- Dấu kiểm tồn kho: `505dbd6e0ed24012da60d2b5ea58975fe6c8e5704f752b468c7dd7564c687e89`.
- Dấu kiểm thư: `9482a14deecb4ee55dd29c403bbe5714e43ee594c0a6d73cfd5d24d367eac030`.
- Bản sao trước thay đổi: `.local/backups/pre-allocations-20261126-161840`.
- Bằng chứng kiểm thử mới: `.local/evidence/allocations`; đối chiếu dữ liệu chính ở `.local/evidence/allocation-live-before.json` và `allocation-live-after.json`.

## Giới hạn

Chưa kiểm thử vận hành Supabase/Vercel/R2 thực tế, dữ liệu nhân sự thật đầy đủ hoặc những quy chế khác trong tương lai. Xác nhận quản lý/ký nhận trong ứng dụng ghi lại căn cứ đã có, không tự tạo một quy trình phê duyệt bằng tài khoản quản lý hay thay thế chữ ký.

Chức năng mua sắm, hợp đồng và giữ hàng riêng cho đợt không thuộc phần đã hoàn tất; kế hoạch chỉ so nhu cầu với số tồn hiện tại, không tự giữ hoặc trừ tồn.
