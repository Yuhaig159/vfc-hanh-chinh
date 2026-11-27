# Sửa lỗi đổi tên cơ cấu tổ chức — 27/11/2026

## Nguyên nhân và cách sửa

Các đơn vị đã ngừng sử dụng bị ẩn khỏi danh sách mặc định nhưng vẫn nằm trong điều kiện kiểm tra trùng tên. Vì vậy, khi sửa tên hoặc chuyển trực thuộc, tên trùng với một đơn vị đã ngừng sử dụng vẫn bị từ chối. Trên Supabase đã tái hiện được lỗi đổi “Khối chức năng” thành “Khối Hỗ trợ” khi chọn trực thuộc Ban Điều hành, nơi có một đơn vị cùng tên đã ngừng sử dụng.

Migration `202611270036` chỉ giữ điều kiện tên duy nhất cho các đơn vị đang hoạt động trong cùng cấp quản lý. Tên của đơn vị đã ngừng sử dụng được dùng lại; khi mở lại đơn vị cũ, vẫn phải tránh trùng tên với đơn vị đang hoạt động. Tên giống nhau ở các cấp quản lý khác nhau vẫn được phép.

Mã đơn vị vẫn duy nhất, kể cả khi đơn vị đã ngừng sử dụng, để tránh nhầm khi nhập dữ liệu và tra cứu lịch sử. Thông báo nay phân biệt rõ trùng tên, trùng mã đang sử dụng và mã thuộc đơn vị đã ngừng sử dụng. Khi chỉ đổi tên, giữ nguyên mã hiện tại.

## Kiểm tra

- Tái hiện lỗi trước khi sửa bằng kiểm thử và bằng giao dịch phục hồi trên Supabase; không ghi thay đổi thử vào dữ liệu thật.
- 41 kiểm thử về cơ cấu, xác nhận danh mục và nhân sự đạt; TypeScript đạt.
- Kiểm thử đổi tên giữ nguyên ID, mã và các đơn vị trực thuộc; chặn trùng tên đang hoạt động, chặn mở lại đơn vị cũ có tên xung đột và phân biệt lỗi trùng mã.
- Sao lưu mã hóa trước khi nâng cấp. Đã áp dụng migration trên Supabase Seoul và thử lại tình huống gây lỗi bằng giao dịch phục hồi thành công. Không tự sửa tên hoặc chuyển trực thuộc đơn vị thật thay người dùng.
