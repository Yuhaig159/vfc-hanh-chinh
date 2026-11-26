# Lưu trữ, tốc độ và sao lưu VFC

## Bản đang dùng tại máy

Ứng dụng chạy tại `http://localhost:3000`. Dữ liệu nghiệp vụ nằm trong PostgreSQL nhúng PGlite, tại thư mục do `.local/database-profile.json` chỉ định. Tệp đính kèm nằm trong `.local/files`. Toàn bộ `.local`, tệp môi trường và dữ liệu kho gốc đều bị loại khỏi Git. Không dùng thư mục triển khai Vercel làm ổ đĩa lâu dài.

GitHub giữ mã nguồn; cơ sở dữ liệu và các bản sao lưu không đưa vào GitHub. Hiện chưa có URL repository để kết nối và chưa có bucket R2. Không có thao tác đẩy dữ liệu hay mã nguồn lên Internet trong lần cập nhật này.

## Làm nhanh mà vẫn giữ đúng dữ liệu

- Mỗi yêu cầu trang chỉ đọc một lần cho cùng tham số. Runtime tại máy có bộ nhớ đệm tối đa 48 mục, 8 MB và 15 giây; các yêu cầu đọc giống nhau đang chạy được gộp lại.
- Kiểm tra phiên đăng nhập trước khi lấy dữ liệu từ bộ nhớ đệm. Khóa đệm gồm người dùng và tham số; mọi ghi dữ liệu thành công đều xóa đệm cũ.
- Bộ nhớ đệm nằm trong RAM và được dựng lại sau khi khởi động. Không lưu tên người nhận, điện thoại hoặc bản dữ liệu kho trong localStorage hay cache công khai của trình duyệt.
- Các đường dẫn thẻ kho trong danh sách dài không tự tải trước 180 trang. Bộ lọc kho dùng URL để trở lại đúng danh sách mà không tải lại khi gõ từng ký tự.
- Chặn hai lần bấm lưu liên tiếp ở giao diện và kiểm tra khóa chống trùng tại cơ sở dữ liệu. Phiếu kho được ghi trong một giao dịch; cập nhật nhầm phiên bản, tồn không đủ, tháng đã khóa đều bị từ chối ở phía dữ liệu.
- Chỉ thông báo đã lưu sau khi cơ sở dữ liệu xác nhận. Sao lưu chạy nền và có trạng thái riêng; không hiển thị thành công giả khi mất kết nối.

## Tệp đính kèm

Giới hạn mỗi tệp 10 MB. Kiểm tra định dạng bằng nội dung và phần mở rộng; chỉ nhận PDF, PNG, JPEG, WebP và bảng tính được đọc thành công. Kiểm tra kích thước giải nén của bảng tính trước khi mở. Đường dẫn tệp do máy chủ tạo bằng dấu kiểm SHA-256, không dùng đường dẫn do người dùng gửi.

Cùng nội dung chỉ giữ một tệp vật lý; mỗi hồ sơ tham chiếu riêng đến tệp đó. Tệp mới có hai bước đặt chỗ rồi xác nhận ghi xong. Khi ghi thất bại, hồ sơ không nhận tệp chưa hoàn tất; việc thử lại dùng cùng dấu kiểm. Chưa tự xóa tệp không có tham chiếu để tránh xóa nhầm trong lúc thử lại; những tệp này vẫn tính dung lượng. Tệp cũ trước nâng cấp tiếp tục tải được.

R2 là bucket riêng tư. Khóa chỉ nằm trong môi trường máy chủ. Tải xuống qua URL ký có hiệu lực 60 giây sau khi kiểm tra đăng nhập; không dùng bucket công khai. Chưa kiểm chứng kết nối R2 thực tế vì chưa có bucket và thông tin cấu hình.

## Sao lưu tại máy

Trong **Cài đặt → Lưu trữ và sao lưu** có nút tạo bản sao lưu, tải bản sao lưu, tải khóa khôi phục và danh sách các bản trước. Mỗi 24 giờ khi ứng dụng đang chạy, hệ thống tự kiểm tra để sao lưu. Máy tắt thì không có lịch chạy; khi mở lại sẽ kiểm tra. Nếu dữ liệu chưa đổi, dùng lại bản gần nhất thay vì xuất toàn bộ cơ sở dữ liệu.

Bản sao lưu gồm ảnh chụp cơ sở dữ liệu và toàn bộ tệp được các hồ sơ tham chiếu. Ảnh chụp được thực hiện trong hàng đợi chung với thao tác ghi. Tệp được đối chiếu dấu kiểm trước khi hoàn tất. Bản sao lưu mã hóa AES-256-GCM; các tệp trùng giữa nhiều bản chỉ lưu một lần trong kho sao lưu tại máy. Giữ 7 bản gần nhất và tối đa 4 bản theo tuần. Dọn bản cũ chỉ tác động kho sao lưu, không xóa tệp hồ sơ đang dùng.

Khóa nằm tại `.local/backup-key`. Tải khóa và cất **riêng với bản sao lưu**, ngoài máy này. Ai có cả khóa và bản sao lưu có thể đọc dữ liệu. Mã hóa không thay thế việc bảo vệ tài khoản Windows và ổ đĩa. Bản sao lưu cùng ổ đĩa không bảo vệ được khi ổ hỏng, nên cần tải và cất ở nơi khác.

Khôi phục bằng lệnh sau, khi cần, vào thư mục mới trống:

```powershell
node scripts/restore-backup.mjs --file "D:\SaoLuu\vfc.vfcbackup" --key-file "D:\Khoa\vfc-recovery-key.txt" --target "D:\VFC-khoi-phuc"
```

Công cụ kiểm tra tính toàn vẹn gói mã hóa, dấu kiểm tệp và số lượng bản ghi; không chấp nhận ghi đè thư mục đang dùng. Phiên đăng nhập cũ bị xóa trong bản phục hồi. Sau khi đối chiếu, người vận hành mới chuyển bộ dữ liệu đã khôi phục vào ứng dụng. Không có nút khôi phục ghi đè dữ liệu thật trong giao diện.

## Chuẩn bị R2

1. Tạo bucket riêng tư dùng lớp Standard, tắt địa chỉ truy cập công khai. Tạo khóa chỉ có quyền đọc/ghi đối tượng trong đúng bucket.
2. Điền `R2_ACCOUNT_ID`, `R2_BUCKET`, `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY` trong `.env.local` tại máy; không gửi khóa trong chat, không đưa vào repository.
3. Đặt `STORAGE_PROVIDER=r2` nếu muốn tệp mới lưu tại R2; đặt `R2_ENABLE_WRITES=true` khi sẵn sàng. Khởi động lại ứng dụng. Tệp cũ vẫn đọc theo nơi lưu đã ghi nhận.
4. Tạo tệp thử và thử tải lại, sau đó thử sao lưu lên R2 và khôi phục vào thư mục trống. Chỉ coi kết nối hoàn tất sau khi các bước này đạt.

Ứng dụng chặn đặt chỗ vượt 8 GiB cho mỗi nơi lưu; riêng tệp đính kèm R2 giới hạn 3 GiB để dành chỗ cho sao lưu. Giới hạn ứng dụng là 100.000 lần ghi và 1.000.000 lần tải được cấp quyền mỗi tháng. Dữ liệu nghiệp vụ chặn thêm ở ngưỡng an toàn 450 MiB cho các thao tác tạo chính. Đây là rào chắn riêng cho app, không phải bảo đảm hóa đơn bằng 0 trên toàn tài khoản.

Các bản sao lưu R2 được giữ bất biến; hiện chưa tự xóa bản cũ trên R2. Khi gần ngưỡng, hệ thống dừng ghi thêm thay vì vượt giới hạn. Cần đối chiếu bản khôi phục trước khi xây chức năng dọn R2 tự động. URL ký có thể được tải nhiều lần trong thời hạn, nên bộ đếm ứng dụng không thay được số liệu thực của Cloudflare. Bucket khác, công cụ ngoài app và phần sử dụng trước đó của tài khoản cũng cùng tính hạn mức.

Theo [giá R2 Standard](https://developers.cloudflare.com/r2/pricing/), phần miễn phí gồm 10 GB-tháng, 1 triệu thao tác lớp A và 10 triệu thao tác lớp B mỗi tháng; vượt phần này có thể tính phí. Kiểm tra bảng sử dụng Cloudflare trước khi bật ghi. Miễn phí không áp dụng tương tự cho lớp Infrequent Access.

## Chuẩn bị GitHub

Khởi tạo Git tại máy và dùng repository **riêng tư**. Trước khi đẩy mã, kiểm tra `git status --short` và `git diff --cached`; không thêm `.local`, `.env.local`, dữ liệu kho, bản sao lưu, khóa hoặc báo cáo có dữ liệu thật. Chưa có remote thì chưa có bước push.

Workflow kiểm tra chỉ chạy bằng tay, không tự chạy mỗi lần lưu mã, không tải artifact hay cache để tránh tăng dung lượng. Đặt ngân sách dừng sử dụng trả phí trong GitHub trước khi chạy Actions. [Hạn mức GitHub](https://docs.github.com/en/billing/reference/product-usage-included) phụ thuộc gói và tài khoản, không coi Actions là miễn phí vô hạn.

## Khi chuyển sang dịch vụ dùng chung

Supabase đã có migration cho dữ liệu, xác thực và quy tắc truy cập; R2 lưu tệp. Bộ nhớ đệm dùng chung phải có cơ chế làm mới giữa nhiều máy chủ trước khi bật, nên bản Supabase chỉ dùng gộp đọc trong từng yêu cầu trang. Công việc sao lưu Supabase và phục hồi ở môi trường thật cần triển khai, kiểm chứng riêng; màn hình hiện nói rõ sao lưu tại máy không khả dụng khi chạy chế độ đó.

[Supabase Free](https://supabase.com/pricing) có giới hạn dữ liệu và không cung cấp cùng cơ chế sao lưu tự động như gói trả phí; cần tự quản lý bản sao lưu. [Vercel Hobby](https://vercel.com/docs/plans/hobby) dành cho mục đích cá nhân phi thương mại, vì vậy không mặc định dùng gói này cho ứng dụng nội bộ doanh nghiệp VFC. Bản localhost hiện không tạo chi phí các dịch vụ đó; phương án triển khai doanh nghiệp không phát sinh phí vẫn cần chốt trước khi đưa lên Internet.
