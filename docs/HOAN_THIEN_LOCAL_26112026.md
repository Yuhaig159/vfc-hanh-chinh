# Cập nhật bản thử VFC ngày 26/11/2026

Ứng dụng chạy tại **http://localhost:3000**. Bộ dữ liệu đang dùng vẫn là 180 mặt hàng của hai kho, chốt theo số lượng ban đầu ngày 26/11/2026. Không tính lại từ lịch sử cũ và không yêu cầu xác nhận lại.

## 1. Quay lại từ thẻ kho

Thẻ kho có nút **Về kho vật tư**. Khi mở từ danh sách, nút này giữ kho, từ khóa tìm, nhóm hàng, tình trạng và vị trí mặt hàng. Khi mở từ bảng áo, nút quay lại đúng bảng kích cỡ và kho đã chọn. Đường dẫn mở trực tiếp vẫn có nút về danh sách. Không nhận địa chỉ quay lại ra ngoài ứng dụng.

Chi tiết phiếu kho và thư gửi cũng có nút về màn hình tương ứng. Thanh điều hướng chính tiếp tục hoạt động trên các trang chi tiết.

## 2. Bảng kích cỡ áo

Size 36–50 dùng các cột bằng nhau; tiêu đề size và số lượng cùng căn giữa, chữ số thẳng cột. Chiều cao hàng thống nhất; kiểm tra vị trí chữ thực tế ở màn hình 1366 và 1920 px. Giữ nguyên số âm, số 0 và dấu “—” cho kích cỡ không có trong danh mục. Không đổi số liệu để làm đẹp bảng.

## 3. Nhập dữ liệu trong Cài đặt

Đã bỏ mục nhập dữ liệu khỏi Thư gửi và Hóa đơn. Chức năng nằm tại **Cài đặt → Nhập dữ liệu**, có nút trở về Cài đặt. Đường dẫn cũ tự chuyển tới vị trí mới; không còn giao diện nhập riêng bên ngoài Cài đặt.

## 4. Lưu trữ, bộ nhớ đệm và sao lưu

Đã bổ sung tại Cài đặt:

- Dung lượng dữ liệu nghiệp vụ, tệp đính kèm và bản sao lưu.
- Trạng thái R2 và nút làm mới bộ nhớ đệm.
- Sao lưu trong nền, tải bản sao lưu mã hóa, tải khóa khôi phục và các bản trước.

Thao tác lưu nghiệp vụ vẫn chờ cơ sở dữ liệu xác nhận rồi mới báo thành công. Phần đọc dùng bộ nhớ đệm giới hạn dung lượng và thời gian; mỗi lần ghi thành công đều làm mới dữ liệu cũ. Chặn bấm lưu liên tiếp ngay ở giao diện và chống trùng ở cơ sở dữ liệu.

Tệp đính kèm cùng nội dung chỉ lưu một lần. Kiểm tra dung lượng, loại tệp, đường dẫn và giới hạn giải nén bảng tính. Tệp chưa ghi thành công không được gắn vào hồ sơ. Tải tệp và sao lưu đều yêu cầu đăng nhập.

Bản sao lưu gồm cơ sở dữ liệu và các tệp đính kèm, mã hóa AES-256-GCM. Tự kiểm tra mỗi 24 giờ khi ứng dụng đang chạy; dữ liệu chưa thay đổi thì không tạo thêm bản giống nhau. Giữ 7 bản gần nhất và tối đa 4 bản theo tuần tại máy. Khôi phục chỉ ghi vào thư mục mới trống, không ghi đè bộ dữ liệu đang dùng.

Git đã khởi tạo tại máy. Chưa có URL repository để gắn remote và chưa có bucket R2. Đã chuẩn bị cấu hình R2 riêng tư, giới hạn dung lượng và số thao tác; chế độ ghi R2 đang tắt. Không có thao tác đưa dữ liệu lên dịch vụ trong đợt này.

Xem [hướng dẫn lưu trữ, hạn mức và khôi phục](LUU_TRU_VA_SAO_LUU.md) để biết cấu hình, nơi cất khóa và giới hạn của từng dịch vụ. Chưa kết luận triển khai doanh nghiệp lên Internet có thể miễn phí hoàn toàn.

## 5. Rà soát giao diện, máy chủ và các luồng

Đã đối chiếu các tab kho, thư gửi, hóa đơn, báo cáo, danh mục và Cài đặt; thử liên kết quay lại và URL cũ. Tách phần bộ nhớ đệm, hàng đợi truy cập, lưu tệp, mã hóa, quản lý sao lưu và khôi phục thành các mô-đun riêng; quy tắc tồn kho, phiên bản và chống trùng vẫn kiểm tra tại cơ sở dữ liệu.

Thống nhất cách trả lỗi cho các API đọc, tìm kiếm, tải tệp và sao lưu để phân biệt hết phiên, không tìm thấy và mất kết nối. Khóa riêng không được đưa vào dữ liệu trình duyệt. Bản build dùng để chạy thử đã bỏ quyền thực thi `unsafe-eval`; chính sách script còn cho phép inline, được ghi là điểm cần siết thêm trước khi phát hành trên Internet.

Rà soát phụ thuộc phát hiện cảnh báo UUID của ExcelJS; đã ghim bản vá 11.1.1 và chạy lại kiểm tra. [Thông báo từ dự án](https://github.com/advisories/GHSA-w5hq-g745-h8pq) nêu rõ phạm vi các hàm bị ảnh hưởng; không coi sự hiện diện của thư viện là bằng chứng ứng dụng đã bị khai thác.

## Kết quả kiểm tra

| Phần | Kết quả |
|---|---|
| TypeScript và bản build dùng để chạy thử | Đạt |
| Kiểm tra tự động nghiệp vụ, dữ liệu, ngày giờ, tệp, đệm và sao lưu | 124/124 |
| Kiểm tra trình duyệt cho thay đổi lần này | 18/18 |
| Hồi quy bộ kho đã chốt | 10/10 |
| Lỗi JavaScript trong các kịch bản trình duyệt | 0 |
| Cảnh báo thư viện dùng khi chạy, sau bản vá | 0 tại thời điểm kiểm tra |
| Khôi phục thực tế vào thư mục riêng | 180 mặt hàng, 122 thư, 113 dòng sổ, 4 tệp |
| Số tồn sau kiểm tra và trong bản khôi phục | Khớp dữ liệu đang dùng |

Các phép thử ghi nghiệp vụ chạy trong bộ dữ liệu mẫu riêng. Trên bộ thật chỉ đọc, xuất, sao lưu và khôi phục vào thư mục mới; không tạo phiếu làm đổi tồn. Đã giữ bản sao cơ sở dữ liệu trước nâng cấp trong `.local/backups`.

Phạm vi chưa kiểm thử: kết nối R2 và GitHub thật, vận hành Supabase/Vercel thật, gửi email khôi phục tài khoản, tải nhiều người và kiểm toán trợ năng đầy đủ. Điện thoại nằm ngoài phạm vi theo yêu cầu. Kết quả đủ để tiếp tục thử bản desktop tại máy, không thay thế kiểm tra phát hành môi trường dùng chung.

## Thử nhanh

1. Vào Kho vật tư, chọn kho và tìm một mặt hàng. Mở thẻ kho rồi bấm **Về kho vật tư**.
2. Chuyển sang **Bảng kích cỡ áo**, xem hai bảng Nam/Nữ và mở một số lượng.
3. Vào Thư gửi, kiểm tra không còn mục nhập dữ liệu. Mở Cài đặt để dùng chức năng này.
4. Trong Cài đặt, bấm **Sao lưu ngay**, chờ hoàn tất rồi tải bản sao lưu và khóa khôi phục. Cất khóa ở nơi riêng, ngoài máy này.
