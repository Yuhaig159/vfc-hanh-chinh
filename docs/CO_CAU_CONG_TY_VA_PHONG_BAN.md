# Cơ cấu công ty và phòng ban

Cập nhật ngày 26/11/2026 cho bản chạy tại localhost.

## Cơ cấu đã thiết lập

```text
Công ty
├── Ban Điều hành
├── Ngành Nông dược
│   ├── Các phòng ban và bộ phận hiện có
│   ├── Nhánh Bán hàng → A01 đến A07
│   └── Nhánh Tiếp thị thương mại → A01 đến A07
└── Ngành Khử trùng - PCO
    ├── Khử trùng
    │   └── Chi nhánh → Phòng ban / Bộ phận
    └── PCO
        └── Chi nhánh → Phòng ban / Bộ phận
```

Các đơn vị cũ được đưa vào Ngành Nông dược, giữ nguyên mã, tên và các liên kết đã lưu. Khử trùng và PCO chưa có chi nhánh mẫu mang tên đơn vị thật; người sử dụng thêm theo danh sách hiện hành.

## Cách sử dụng

1. Mở **Danh mục → Phòng ban**. Chọn **Toàn công ty**, **Ban Điều hành**, **Ngành Nông dược** hoặc **Ngành Khử trùng - PCO** để xem từng phạm vi.
2. Tại dòng **Khử trùng** hoặc **PCO**, bấm **Thêm chi nhánh**, điền tên và lưu. Có thể để trống mã để ứng dụng tạo tự động.
3. Tại dòng chi nhánh vừa thêm, bấm **Thêm phòng ban**. Chọn loại **Phòng ban**, **Bộ phận** hoặc loại phù hợp, kiểm tra mục **Trực thuộc** và lưu.
4. Nút **Thêm đơn vị** phía trên dùng để thêm đơn vị và tự chọn nơi trực thuộc. Muốn thêm bộ phận cho Ban Điều hành hoặc đơn vị của Nông dược, cũng có thể dùng **Thêm trực thuộc** ngay tại dòng tương ứng.
5. Bấm biểu tượng sửa tại từng dòng để đổi tên hoặc nơi trực thuộc. Với đơn vị thông thường, có thể bỏ chọn **Đang sử dụng** khi không còn dùng. Đơn vị có cấp dưới đang hoạt động cần xử lý các cấp dưới trước.

**Mở tất cả**, **Thu gọn** và mũi tên trên từng dòng giúp xem cơ cấu. Ô tìm kiếm tìm theo tên, mã hoặc loại đơn vị và giữ lại các dòng cấp trên để biết đơn vị thuộc ngành, chi nhánh nào. Khi đang tìm kiếm, các dòng liên quan tự mở; xóa tìm kiếm để thu gọn lại.

## Chọn đơn vị trong các nghiệp vụ

- Thư gửi, nhân sự và các phiếu nghiệp vụ dùng chung danh mục. Tên lựa chọn có đầy đủ đường dẫn để phân biệt các phòng ban trùng tên giữa nhiều chi nhánh.
- Có thể chọn Ban Điều hành, một chi nhánh hoặc một phòng ban/bộ phận cụ thể làm đơn vị nhận hoặc gửi. Nhóm ngành, ngành và nhóm/khối dùng để tổ chức cơ cấu, không chọn làm đơn vị ghi nhận giao dịch.
- Các bộ lọc theo cơ cấu trong danh sách nhân sự, thư gửi, báo cáo cấp phát và đợt cấp đồng phục bao gồm toàn bộ cấp dưới, kể cả phòng ban nằm sâu trong chi nhánh.
- Thay đổi cơ cấu không tự thay đổi nhóm công việc dùng để tính định mức đồng phục, bảo hộ. Nhóm công việc vẫn cần đối chiếu theo chức danh và quy chế.

## Kiểm tra và giữ lịch sử

- Mã đơn vị không được trùng trên toàn công ty. Tên đơn vị không được trùng trong cùng một đơn vị quản lý; hai chi nhánh hoặc phòng ban thuộc hai nơi quản lý khác nhau được phép trùng tên.
- Không thể đặt đơn vị trực thuộc chính nó hoặc cấp dưới của nó. Cơ cấu tối đa tám cấp.
- Năm đơn vị nền gồm Ban Điều hành, Ngành Nông dược, Ngành Khử trùng - PCO, Khử trùng và PCO được giữ ổn định; không thể tắt hoặc đổi cấp trực thuộc của chúng.
- Đơn vị đã được dùng trong nghiệp vụ không thể chuyển thành nhóm chứa để tránh mất ý nghĩa của các liên kết.
- Khi hai người cùng sửa một đơn vị, bản đã thay đổi sẽ yêu cầu tải lại trước khi ghi đè.
- Chuyển phòng ban sang chi nhánh khác giữ nguyên mã nhận diện nội bộ và các liên kết. Tên đơn vị đã ghi trên chứng từ cũ được giữ nguyên; bộ lọc theo cơ cấu sử dụng nơi trực thuộc hiện tại.

## Nhập và xuất danh mục

Chức năng nhập dữ liệu nằm tại **Cài đặt → Nhập dữ liệu**. Mẫu phòng ban có thêm **Loại đơn vị** và **Mã đơn vị quản lý**. Cần tạo hoặc nhập đơn vị quản lý trước khi nhập cấp dưới. Bỏ trống loại thì hiểu là Phòng ban; bỏ trống đơn vị quản lý thì mặc định thuộc Ngành Nông dược. Với chi nhánh Khử trùng/PCO, điền mã của Khử trùng hoặc PCO vào cột đơn vị quản lý.

Nút **Xuất Excel** ở danh mục xuất mã, tên, loại, đơn vị quản lý, đường dẫn đầy đủ và trạng thái của các đơn vị.

## Dữ liệu thật sau cập nhật

Đã sao lưu dữ liệu trước khi nâng cấp. Đối chiếu sau nâng cấp xác nhận toàn bộ 24 dòng danh mục cũ, gồm cả đơn vị ngừng sử dụng, giữ nguyên mã nhận diện, mã đơn vị và tên; bổ sung năm đơn vị nền. Số lượng và nội dung dữ liệu 180 vật tư, 122 thư gửi giữ nguyên.
