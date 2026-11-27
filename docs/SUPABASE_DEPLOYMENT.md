# Triển khai Supabase — VFC Hành Chính

## Môi trường dùng chung

- Dự án hiện hành: `vfc-hanh-chinh-seoul`, mã `ppikjuiwstvrkmevsbpq`, Seoul (`ap-northeast-2`).
- Vercel Functions chạy tại `icn1`; cấu hình được lưu trong `vercel.json`.
- Dự án Singapore cũ `dgwwqefzmburifewcjac` đang tạm dừng để giữ phương án phục hồi. Không xóa dự án này trong giai đoạn theo dõi chuyển vùng.
- Tài khoản đăng nhập ứng dụng: `huy.trangia@vfc.com.vn`, `tu.trananh@vfc.com.vn`. Hai người có cùng quyền nghiệp vụ theo thiết kế hiện tại. Quyền quản lý tài khoản dịch vụ thuộc chủ dự án, tách với quyền trong ứng dụng.
- Email chỉ dùng để nhận diện tài khoản. Không thay đổi tên miền, hộp thư hay mật khẩu email công ty.
- Đã tắt đăng ký công khai. Mật khẩu tối thiểu 12 ký tự; đổi mật khẩu phải cung cấp mật khẩu hiện tại.
- Dữ liệu tại máy và dữ liệu Supabase tách riêng. Không tự đồng bộ hai chiều khi chạy `pnpm dev`.

## Dữ liệu ban đầu

Chốt ngày **26/11/2026**. Có 180 vật tư, 180 số dư, 2 phiếu tồn ban đầu và 113 dòng sổ kho khác 0. Kho chính có 127 vật tư; kho phụ có 53 vật tư. Giữ nguyên số tồn, kể cả một số tồn âm đã có trong dữ liệu chốt. Không nhập thư gửi, danh bạ hoặc nhân sự mẫu.

Đối chiếu từng mã vật tư, từng kho và từng số lượng với bản tại máy đã khớp. Không cộng lại giao dịch trước ngày chốt. Phần cơ cấu tổ chức và các quy tắc cấp phát đã được tạo bằng các bản cập nhật cấu trúc. Các trường hợp định mức và chu kỳ hai năm chưa chốt vẫn giữ trạng thái chờ kiểm tra.

Tệp quy định cấp phát được lưu trong bucket `attachments` riêng tư. Nội dung được đối chiếu bằng SHA-256 khi chuyển. Không đưa PDF, bảng dữ liệu thật, tệp môi trường hay mật khẩu khởi tạo vào Git.

## Kết nối ứng dụng

Dùng `.env.supabase.example` làm mẫu cho cấu hình web. Chỉ cần URL và **publishable key** để xác thực theo tài khoản đang đăng nhập. Khóa secret/service-role chỉ dùng trong tác vụ vận hành tại máy, không cấp cho ứng dụng và không đưa vào Vercel.

`IMPORT_SIGNING_SECRET` là chuỗi ngẫu nhiên riêng, dùng ký bản xem trước khi nhập dữ liệu. Thay chuỗi này làm các bản xem trước đang chờ hết hiệu lực; dữ liệu đã lưu được giữ nguyên.

Trên Vercel, build dùng thư mục `.next`; tại máy dùng `.next-build`. Không chạy dịch vụ PostgreSQL nhúng trên Vercel. Các trang, thao tác và API đều kiểm tra thành viên; Proxy làm mới cookie phiên trước khi đọc trang.

## Lưu tệp và giới hạn

- Nút tải lên trên web nhận tệp tối đa **4 MB**, phù hợp giới hạn yêu cầu của nơi chạy web.
- Dịch vụ lưu trữ chỉ cho thành viên tải tệp đã đặt chỗ hợp lệ; không cho cập nhật đè hoặc xóa trực tiếp từ trình duyệt.
- Nội dung trùng được lưu một lần; liên kết tải có hiệu lực 60 giây.
- Ứng dụng dừng đặt chỗ khi đạt 800 MiB tệp, 20.000 lượt ghi trong tháng hoặc 3 GiB dung lượng tải được ghi nhận trong tháng.
- Đây là giới hạn bảo vệ ở ứng dụng; vẫn cần theo dõi tổng dung lượng, băng thông và hạn mức trên trang dịch vụ. Không tự nâng gói trả phí.

## Sao lưu và khôi phục

Bản tại máy tiếp tục sử dụng cơ chế sao lưu đã có. **Sao lưu tự động dữ liệu phát sinh trên Supabase chưa được cấu hình**; không coi bản chụp tại thời điểm chuyển kho là bản sao lưu cho giao dịch phát sinh sau đó. Trước khi dùng chính thức lâu dài, cần hoàn thiện lịch sao lưu và kiểm tra khôi phục. R2 đang tạm hoãn theo yêu cầu.

## Cập nhật sau này

Các tệp trong `supabase/migrations` là lịch sử cấu trúc. Gói do `scripts/prepare-supabase.mjs` tạo chỉ dùng khởi tạo dự án trống và sẽ từ chối khi ứng dụng đã tồn tại. Không chạy lại toàn bộ gói trên dự án này. Mỗi lần nâng cấp chỉ áp dụng bản mới, kiểm tra trước và đối chiếu sau.

Các biên bản đối chiếu, bản chụp nguồn và thông tin vận hành của lần chuyển nằm trong `.local/cloud-deployment/`, được loại khỏi Git. Không gửi các tệp chứa khóa hoặc mật khẩu qua chat.

## Chuyển vùng ngày 27/11/2026

Đã chặn ghi ở nguồn trước khi chụp, phục hồi đủ 55 bảng và đối chiếu bằng `EXCEPT ALL` theo cả hai chiều: không có dòng khác biệt. Giữ nguyên hai ID tài khoản và giá trị băm mật khẩu; không đặt lại mật khẩu, không gửi thư mời. Chuyển tệp riêng tư và đối chiếu SHA-256 thành công. Đã kiểm tra hai tài khoản truy cập dữ liệu, quyền tải tệp, 180 số dư và sự nhất quán của sổ kho.

Bản chụp mã hóa và biên bản kiểm tra nằm ở `.local/seoul-transfer/`, không đưa lên Git. Khóa phục hồi được lưu riêng trong cùng khu vực vận hành tại máy; cần cất một bản ở nơi riêng có bảo vệ. Bản chụp ngày chuyển vùng không thay thế sao lưu cho giao dịch phát sinh về sau.

Đã áp dụng riêng bản cập nhật `202611270031_performance.sql` sau khi đối chiếu. Bản này bổ sung truy vấn trạng thái nhỏ và danh mục theo màn hình; không sửa số lượng hoặc phiếu kho. Không chạy lại tệp này trên dự án đã áp dụng.

Nếu cần quay lại Singapore, trước hết dừng thao tác trên web và chụp toàn bộ phần phát sinh ở Seoul. Hạn mức tài khoản hiện chỉ cho hai dự án Free hoạt động, nên cần tạm dừng Seoul trước khi khôi phục nguồn cũ. Khôi phục quyền `execute` của `public.rpc_command(text,jsonb,uuid)` cho `authenticated`, đổi kết nối Vercel và triển khai lại. Không quay lại bản cũ khi chưa đối chiếu giao dịch phát sinh sau chuyển vùng.

Tham khảo cách cố định vùng Functions: [Vercel — regions](https://vercel.com/docs/project-configuration/vercel-json#regions). Xác thực phiên dùng [Supabase getClaims](https://supabase.com/docs/reference/javascript/auth-getclaims), đồng thời kiểm tra thành viên còn hoạt động trong cơ sở dữ liệu; không tin thông tin phiên chưa kiểm chứng ở trình duyệt.
