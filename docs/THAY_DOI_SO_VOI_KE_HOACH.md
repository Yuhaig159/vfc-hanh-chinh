# Các quyết định khi triển khai local

Ngày: 25/11/2026.

1. Máy có Node.js/pnpm nhưng chưa có Docker/WSL. Người dùng đã cho phép PostgreSQL nhúng tạm thời, tiếp tục chuẩn bị Supabase, không dùng cloud. Bản local dùng PGlite cho PostgreSQL và dịch vụ phiên đăng nhập ở loopback. Đây không phải bộ Supabase local hoàn chỉnh.
2. Giữ mã nguồn trong thư mục dự án đã được chọn. Chuỗi cài phụ thuộc, web dev, PostgreSQL nhúng, kiểm thử và build đã chạy được tại đường dẫn có dấu/khoảng trắng này. Chưa có lý do di chuyển thư mục.
3. Các nghiệp vụ ghi đi qua một hàm `rpc_command` có danh sách thao tác cho phép và các hàm riêng ở schema `private`. Không tạo hàng chục điểm HTTP tương ứng từng thao tác. Các thao tác vẫn kiểm tra thành viên, phiên bản, khóa dữ liệu và nhật ký trong giao dịch.
4. Mọi thay đổi kho dùng một khóa giao dịch dùng chung trước khi đọc/sửa. Với hai người dùng, phương án này đơn giản hơn khóa nhiều nhóm theo các thứ tự khác nhau và tránh đua giữa ghi nhận/kiểm kê/khóa kỳ. Cần đo lại nếu mở rộng nhiều người/kho.
5. Danh mục ghi qua hàm nghiệp vụ, không cấp quyền INSERT/UPDATE trực tiếp cho người dùng cơ sở dữ liệu. Giảm bề mặt có thể bỏ qua kiểm tra phiên bản và nhật ký.
6. Danh bạ bản đầu giữ từng bộ người nhận–công ty–địa chỉ trong một bản ghi. Công cụ hợp nhất và cấu trúc công ty/nhiều địa chỉ riêng chưa được nghiệm thu.
7. Xuất Excel bản local trả trực tiếp sau xác thực, chưa qua bucket xuất có thời hạn. Không áp dụng nguyên cách này cho tệp lớn trên Vercel trước khi đối chiếu hạn mức.
8. Giao diện dùng bộ thành phần viết riêng, biểu mẫu HTML/React, kiểm tra Zod ở máy chủ và ràng buộc ở PostgreSQL. Chưa dùng toàn bộ các thư viện giao diện đã dự kiến trong kế hoạch; không coi tên thư viện là điều kiện thay thế kết quả nghiệp vụ.
9. Dữ liệu mẫu có nhãn rõ trong ứng dụng. Dữ liệu E2E có tiền tố `qa_`, thư được hủy và phiếu cấp được đảo khi kiểm tra xong. Nhật ký được giữ lại.
10. Trước vận hành thật vẫn cần kiểm thử lại Auth, RLS, RPC, Storage bằng Supabase thật, hoàn thiện MFA/khôi phục và sao lưu/khôi phục. Kết quả trên PostgreSQL nhúng không thay thế kết quả trên bộ dịch vụ thật.
