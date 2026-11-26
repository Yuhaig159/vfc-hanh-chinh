# Kết quả kiểm tra bản local

Ngày: 25/11/2026. Phạm vi: web máy tính, localhost, PostgreSQL nhúng và dữ liệu mẫu. Đây là kiểm tra kỹ thuật trong cùng công việc xây dựng ứng dụng, không phải chứng nhận độc lập cho môi trường vận hành thật.

## Kết quả đã chạy

| Nhóm | Kết quả | Bằng chứng |
|---|---|---|
| Kiểm tra TypeScript | Đạt | `pnpm typecheck` |
| Migration và nghiệp vụ PostgreSQL | 33/33 đạt trên cơ sở dữ liệu riêng trong bộ nhớ | `tests/database.test.ts`, `pnpm test` |
| Build Next.js | Đạt | `pnpm build`, kết quả trong `.next-build` |
| Luồng trình duyệt Chrome | 13/13 đạt; 0 lỗi JavaScript | `tests/e2e.mjs`, `.local/evidence/e2e-results.json` |
| Rà soát đọc bằng tài khoản thứ hai | 25 kiểm tra, gồm 16 route chính; tiêu đề, ngôn ngữ, ảnh và khung desktop đạt kiểm tra cơ bản | `QA_VFC_Local/browser-checks.json` ở thư mục báo cáo cạnh dự án |
| Khôi phục bản sao PostgreSQL | Khớp 120 bản ghi thư và tồn của 8 mặt hàng; sổ khớp số dư, lịch sử không âm | `.local/evidence/restore-result.json` |
| Phiên và truy cập | Cookie HttpOnly/SameSite=Lax; đọc/xuất không đăng nhập hoặc sau đăng xuất trả 401 | E2E và lượt đọc cuối |
| Tệp | Tải/lấy tệp sau đăng nhập, từ chối tệp EXE đổi đuôi PDF và yêu cầu sai Origin | E2E |
| Thương hiệu | Đã xem ảnh đăng nhập, tổng quan, biểu mẫu và kho; dùng logo/nền VFC | `.local/evidence/` và ảnh trong thư mục QA |

Các lỗi hộp thoại lồng biểu mẫu gây lệch dựng giao diện đã được sửa trong quá trình phát triển; lượt E2E cuối không còn lỗi JavaScript. Ô ngày được hiển thị rõ `dd/mm/yyyy`, đã kiểm tra `25/11/2026` trên trình duyệt.

## Những tình huống dữ liệu đã kiểm tra

- Không đăng nhập, tài khoản ngoài danh sách, thành viên bị thu hồi.
- Ghi trực tiếp sổ kho, số dư, nhật ký và đọc bảng thông tin đăng nhập local bị chặn.
- Mã vận đơn chuẩn hóa trùng; nhiều thư không có vận đơn vẫn hợp lệ.
- Chưa có cước khác cước 0; dịch vụ kết hợp; hàng hóa cần kê khai.
- Cùng yêu cầu trả lại cùng kết quả; cùng mã yêu cầu nhưng nội dung khác bị từ chối.
- Sửa bằng phiên bản cũ hoặc không có phiên bản bị từ chối.
- Đổi danh mục không làm thay đổi phòng ban đã lưu trên thư.
- Hóa đơn gộp nhiều vận đơn; hủy thư vẫn giữ cước cần đối chiếu.
- Phiếu nháp không đổi tồn, một dòng sai hoàn tác toàn phiếu.
- Hai yêu cầu cấp cạnh tranh không làm âm tồn trên runtime nhúng.
- Ghi lùi trước nguồn tồn bị chặn; số lượng lẻ của mặt hàng nguyên chiếc bị chặn.
- Nhận lại không vượt lượng đã cấp; hàng không dùng được không tăng tồn.
- Đảo phiếu một lần; chặn đảo phiếu cấp đã có nhận lại.
- Phát hiện số sổ kiểm kê đã thay đổi; khóa kỳ chặn ghi lùi.
- Công thức nhập–xuất–tồn khớp, cuối tháng trước bằng đầu tháng sau.
- Xuất Excel giữ mã/điện thoại là văn bản và tiền là số.
- Nhập có xem trước, xác nhận nguyên đợt, gửi lại không nhân đôi và nhận diện tệp đã nhập.

## Kiểm tra bản sao và khởi động lại

Đã dừng dịch vụ dữ liệu, sao chép thư mục PostgreSQL vào vị trí kiểm tra riêng, sao chép thư mục tệp, mở bản sao bằng runtime khác và đối chiếu số bản ghi/tồn từng mặt hàng. Sau đó khởi động lại dữ liệu gốc. Không thay thế dữ liệu đang dùng bằng bản sao.

Việc mở lại và đối chiếu cơ sở dữ liệu đã đạt. Tệp được sao chép, nhưng chưa diễn tập đầy đủ khôi phục Auth/Storage trên Supabase Cloud; không suy kết quả local thành kết quả cloud.

## Phạm vi chưa kiểm hoặc chưa hoàn thiện

- Supabase Auth, PostgREST và Storage thật; nhiều kết nối PostgreSQL độc lập. PGlite chạy một tiến trình và tuần tự hóa giao dịch, nên kết quả đồng thời hiện tại không thay phép thử trên Supabase thật.
- MFA, khôi phục qua email, triển khai Vercel và cấu hình vận hành Internet.
- Hiệu năng ở tải 10.000 thư/20.000 dòng sổ, kiểm thử thuộc tính ngẫu nhiên và CI.
- Screen reader, axe và đánh giá WCAG đầy đủ. Kiểm tra giao diện/bàn phím cơ bản không phải chứng nhận tuân thủ.
- Điện thoại, dữ liệu thật, API Vietnam Post và các chức năng v2 còn liệt kê trong README.

## Phụ thuộc

`pnpm audit --prod` ghi nhận 0 critical, 0 high và 1 moderate ở `uuid` gián tiếp qua ExcelJS. Mã ExcelJS đã đọc dùng `v4`; advisory được báo liên quan các hàm v3/v5/v6 với buffer do bên gọi truyền. Chưa tái hiện đường khai thác từ app. Giữ mục này để theo dõi nâng phụ thuộc và kiểm tra lại trước phát hành thật.

## Kết luận theo phạm vi

Cho phép dùng thử bản localhost với dữ liệu mẫu. Chưa nghiệm thu toàn bộ kế hoạch v2 và chưa đủ căn cứ triển khai dữ liệu thật/Internet.

Báo cáo checklist chi tiết: [QA-Report.md](../../QA_VFC_Local/QA-Report.md) và [QA-Report.html](../../QA_VFC_Local/QA-Report.html). Điểm tự động trong báo cáo chỉ phản ánh các lớp và trường hợp đã kiểm, không phải điểm hoàn thành toàn dự án.
