# Khôi phục tài khoản VFC Hành Chính

Áp dụng cho hai tài khoản đã cấp. Không mở đăng ký mới và không phụ thuộc dịch vụ gửi email có tính phí.

1. Khi quên mật khẩu, người dùng liên hệ Huy — người quản lý dự án — qua kênh nội bộ đã biết. Không gửi mật khẩu hoặc khóa qua cửa sổ hỗ trợ công khai.
2. Huy xác minh trực tiếp người yêu cầu và đúng email công ty; không dựa riêng vào tên hiển thị hoặc một tin nhắn lạ.
3. Trên máy quản trị, dùng khóa vận hành Supabase đang được bảo vệ. Đặt mật khẩu tạm ngẫu nhiên, riêng cho lần khôi phục, ít nhất 12 ký tự vào biến môi trường `VFC_RECOVERY_PASSWORD`; không ghi mật khẩu vào đối số dòng lệnh hoặc Git.
4. Chạy `node --env-file=.env.ops.seoul.local scripts/recover-member.mjs <email-công-ty>`. Công cụ chỉ cho khôi phục tài khoản đã tồn tại và còn hoạt động trong ứng dụng. Sau đó xóa biến môi trường khỏi phiên terminal.
5. Cung cấp mật khẩu tạm trực tiếp qua kênh nội bộ đã xác minh. Người nhận đăng nhập rồi đổi ngay mật khẩu tại Cài đặt → Tài khoản. Luồng đổi mật khẩu đăng xuất các phiên khác.
6. Kiểm tra lại đăng nhập bằng mật khẩu mới; không giữ mật khẩu tạm trong sổ ghi chép. Nếu nghi ngờ tài khoản bị chiếm, chủ dự án kiểm tra các phiên trên Supabase và thu hồi các phiên liên quan trước khi bàn giao.

Không chạy công cụ này để kiểm thử tài khoản thật. Kiểm thử tự động dùng dịch vụ giả để kiểm tra điều kiện và lời gọi đổi mật khẩu; việc xác minh người yêu cầu là trách nhiệm của người quản lý dự án.
