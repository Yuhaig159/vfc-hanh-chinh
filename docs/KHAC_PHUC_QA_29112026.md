# Khắc phục QA bảo mật và giao diện — 29/11/2026

Đã sửa và kiểm tra lại 11 phát hiện đã xác minh trên mã nguồn hiện tại, bản dựng production tại máy và cơ sở dữ liệu thử riêng. Đây là kết quả kiểm thử trước phát hành; bằng chứng phát hành và đối chiếu dữ liệu được lưu riêng trong `.local/qa-release-20261129/`.

## Bảo mật và API

- Migration `202611290039_rpc_input_validation.sql` kiểm tra cước và kiểu/độ dài trường thư ngay tại DB. Gọi RPC trực tiếp và nhập thư lồng trong một đợt import đều chịu cùng giới hạn. Cước tối đa giữ đúng giới hạn hiện có của web: 1.000.000.000.000 VND.
- Bổ sung kiểm tra body JSON là object. `null`, mảng và giá trị nguyên thủy trả lỗi 400; không còn bị phân loại thành lỗi nội bộ 503.
- Hàm kiểm tra mới và dispatch cũ không được cấp quyền gọi trực tiếp cho thành viên hoặc người chưa đăng nhập.

## Giao diện

- Thư đang nhập và các dòng sửa nhanh được giữ trong bộ nhớ của layout đã đăng nhập khi đi Back/Forward. Không ghi dữ liệu nghiệp vụ vào localStorage/sessionStorage. Lưu thành công, hủy có xác nhận hoặc đăng xuất sẽ bỏ phần lưu tạm. Tải lại toàn bộ trang vẫn dùng cảnh báo rời trang khi chưa lưu.
- Lỗi lưu thư nằm ở đầu biểu mẫu, được cuộn vào vùng nhìn thấy và nhận focus.
- Tìm nhanh xóa kết quả của truy vấn cũ, báo trạng thái đang tìm và cho thử lại sau lỗi mạng.
- Sửa nút dài và hàng chọn tháng/năm cho vùng làm việc hẹp; không bỏ cơ chế cuộn riêng của bảng dữ liệu.
- Bảng xem trước hai kho loại ID trùng, không lặp mặt hàng đang có số tồn tại cả hai kho.
- Bổ sung tên truy cập cho ô năm, ô chọn tệp và hộp chọn đơn vị; sửa ngữ nghĩa biểu đồ tương tác, tiêu đề cột thao tác, tên vùng điều hướng và cấp tiêu đề nhập Excel.

## Kiểm tra đã chạy

| Phần | Kết quả |
|---|---|
| Toàn bộ kiểm thử | 272/272 đạt trên 23 tệp; không bỏ qua ca nào |
| TypeScript | Đạt |
| `pnpm build` | Đạt |
| Kiểm tra lại độc lập | 10/10 nhóm đạt, gồm cả khôi phục bản nhập qua Back/Forward và bỏ bản nhập khi đăng xuất |
| Ca nghiệp vụ bổ sung | 7/7 đạt: tạo thư, chặn vận đơn trùng, cấp/đảo phiếu, sửa nhanh có xác nhận và hủy thư thử |
| Accessibility | Axe không còn violation trên 10 màn hình quét lại; hộp chọn đơn vị được kiểm tên riêng |
| Lỗi JavaScript trong các lượt trình duyệt sau sửa | 0 |

Hai tệp kiểm thử mới là `tests/rpc-input-validation.test.ts` và `tests/http-input.test.ts`. Chúng kiểm tra giới hạn ở role thành viên, rollback toàn đợt nhập, quyền gọi hàm, và phân loại body JSON sai kiểu.

Ảnh và kết quả gốc nằm ngoài repo trong `../QA VFC Security UI 20261129/after-fix/`; báo cáo trước sửa vẫn giữ nguyên trong thư mục QA cha để đối chiếu.

## Áp dụng khi phát hành

Bản web mới cần đi cùng migration 039. Không tự nạp lại dữ liệu mẫu, chạy reset hoặc thay bộ kho đã chốt.

Migration giữ dữ liệu lịch sử bằng ràng buộc `NOT VALID`, nhưng vẫn kiểm tra mọi bản ghi mới/cập nhật. Trước khi xác nhận ràng buộc cho toàn bộ lịch sử, quản trị viên cần đối chiếu truy vấn chỉ đọc:

```sql
select id, code, cost_amount
from public.shipments
where cost_amount > 1000000000000;
```

Nếu có kết quả, xác minh và điều chỉnh theo nghiệp vụ; không tự cắt số tiền hoặc xóa chứng từ. Sau khi không còn ngoại lệ đã được xác minh mới cân nhắc `VALIDATE CONSTRAINT shipment_cost_web_range` theo quy trình phát hành.

Mục VERIFY-001 của báo cáo QA vẫn cần thử trên tài khoản cloud được chỉ định: replay JWT sau khi thu hồi phiên hoặc đổi mật khẩu. Kiểm tra local không chứng minh thời điểm thu hồi access token của Supabase thật. Cũng chưa nghiệm thu screen reader đầy đủ, tải nhiều người dùng và phục hồi toàn bộ Supabase Auth sang dự án mới trong công việc này.
