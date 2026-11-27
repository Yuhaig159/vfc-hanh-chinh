# Chuyển Seoul và tối ưu VFC Hành Chính

Ngày thực hiện: 27/11/2026. Bản web: https://vfc-hanh-chinh.vercel.app.

## Dữ liệu và hạ tầng

Supabase mới tại Seoul (`ppikjuiwstvrkmevsbpq`), Vercel Functions tại `icn1`. Giữ dự án Singapore ở trạng thái tạm dừng. Không thay đổi dự án khác, không thêm R2 hay dịch vụ trả phí.

Đối chiếu cả 55 bảng: 0 dòng khác biệt. Giữ 180 vật tư, 113 dòng sổ kho và hai tài khoản với mật khẩu cũ. Tệp quy định vẫn riêng tư, đối chiếu bằng SHA-256. Bản mã hóa trước chuyển vùng được giữ tại máy. Quy trình và giới hạn sao lưu xem `SUPABASE_DEPLOYMENT.md`.

## Những phần đã thay đổi

- Khung trang chỉ đọc ngày và dấu cập nhật, bỏ việc tải toàn bộ danh mục cho mọi lần mở trang.
- Màn hình thư, nước và kho nhận đúng nhóm danh mục cần dùng. Với dữ liệu hiện tại, danh mục nước/phòng ban khoảng 9,6 KB thay vì 63,7 KB; thông tin kỳ và ngày chỉ khoảng 206 byte. Đây là kích thước JSON chưa nén đo trực tiếp từ API, không phải tổng dung lượng trang.
- Giảm gọi máy chủ xác thực lặp, vẫn kiểm tra chữ ký phiên và thành viên đang hoạt động. Các lệnh ghi và đọc nghiệp vụ được chặn ở cơ sở dữ liệu.
- Danh sách phiếu nước chỉ mang các dòng số lượng. Lịch sử, tệp và phân bổ vỏ được tải khi mở chi tiết.
- Tab chính chỉ chuẩn bị trang khi người dùng hướng tới nút; tab con tôn trọng lựa chọn không tải trước. Các liên kết trong bảng không tự tải hàng loạt trang chi tiết.
- Trang vừa xem được giữ trong bộ nhớ trình duyệt 30 giây. Không lưu dữ liệu nghiệp vụ vào localStorage. Ghi dữ liệu làm mất hiệu lực bộ nhớ đệm qua Server Action; bỏ lượt tải lại trùng ở trình duyệt.
- Một bộ kiểm tra cập nhật chung, mỗi 45 giây khi trang đang hiển thị; có kiểm tra khi quay lại cửa sổ và báo thay đổi giữa các tab. Khi mất kết nối sẽ báo rõ số liệu có thể chưa mới. Cơ chế này không phải đồng bộ tức thời.
- Hình nền đăng nhập giảm từ 4.799.048 xuống 69.952 byte, giữ nguyên nội dung và màu thương hiệu. Bản gốc còn trong mã nguồn.

## Tự căn chỉnh màn hình

Thanh bên tự thu về dạng biểu tượng khi vùng hiển thị dưới 1.200 px nếu người dùng chưa chọn thủ công. Nút thu/mở vẫn ở trong thanh bên. Khung trên đứng yên; chỉ vùng nội dung cuộn.

Các vùng thẻ, biểu mẫu và chi tiết đổi số cột theo diện tích có sẵn. Hộp thoại dùng chiều cao khả dụng, giữ tiêu đề và nút hành động khi cuộn. Bảng rộng cuộn trong chính bảng, không kéo tràn cả trang. Không dùng CSS zoom hoặc thu toàn bộ chữ để nhét nội dung.

Đã quan sát vùng làm việc khoảng 1024×600, 1280×720, 1366×768, 1536×864, 1920×1080 và 2560×1440. Tại vùng nhỏ nhất, bảy màn hình Thư gửi, Kho, Nước, Lịch đặt, Nhân sự, Cài đặt, Sổ tay không làm tràn ngang trang. Phiếu cấp phát hiển thị đủ nút và danh sách chọn bám đúng trường nhập. Thử ghi một phiếu trong bộ dữ liệu riêng đã mở đúng chi tiết và lưu đúng số lượng.

Danh sách dài vẫn cần cuộn hoặc phân trang. Chưa xây giao diện điện thoại riêng.

## Kiểm chứng và bằng chứng

Các phép đo API và web được lưu riêng ở `.local/seoul-transfer/`; không chứa khóa truy cập trong báo cáo. Có phép đo trang sau chuyển vùng nhưng trước tối ưu mã, và phép đo sau bản tối ưu. Đây là mẫu nhỏ trên một đường mạng; không dùng làm cam kết tốc độ cho mọi mạng hay lần khởi động nguội.

Kiểm thử nghiệp vụ dùng cơ sở dữ liệu riêng, không ghi thử trên dữ liệu chính thức. Bộ kiểm thử bao gồm chống trùng, xung đột phiên bản, ghi nhận tồn kho, vỏ bình, phân trang nhân sự, tệp và khôi phục bản sao. `pnpm build` và kiểm tra TypeScript đã đạt trên đúng bản Next.js đang cài. Bộ kiểm thử nghiệp vụ: 231 trường hợp qua đủ, không bỏ qua, trên 14 tệp; bổ sung 4 kiểm tra lớp đọc cloud về thiếu phiên, phiên lỗi, phiên hợp lệ và thành viên ngừng hoạt động. Thử giao diện còn xác minh được thay đổi từ tài khoản thứ hai tự xuất hiện và đăng xuất rồi quay lại vẫn về màn hình đăng nhập. Không ghi nhận lỗi trình duyệt trong các luồng đã thử.

Để đo tiếp: đăng nhập, chuyển giữa các tab hai lần, thử đúng màn hình/DPI đang sử dụng, rồi so thời gian lần đầu với lần quay lại. Nếu cần rút thêm thời gian báo cáo nhiều dữ liệu, phải đo trên số giao dịch thực tế sau giai đoạn sử dụng; không có số liệu để cam kết trước.

## Phạm vi đánh giá

Kết luận kiểm tra cho lần chuyển vùng và tối ưu này: **Đạt để tiếp tục sử dụng và thử nghiệm nghiệp vụ**. Không thay đổi số liệu thật trong kiểm tra giao diện. Các chức năng có quy tắc chưa chốt từ trước vẫn giữ trạng thái chờ, không tự tính định mức thay người dùng.

Chưa có phép đo tải đồng thời lớn, chưa thử trên mọi dòng màn hình và chưa chốt tốc độ theo mọi mạng nội bộ. Kết quả này không chứng nhận các hạng mục nằm ngoài thay đổi, như lịch sao lưu cloud tự động còn ghi nhận trong tài liệu triển khai.
