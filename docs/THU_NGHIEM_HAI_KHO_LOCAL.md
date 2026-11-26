# Bản thử hai kho trên localhost

Ngày cập nhật: 26/11/2026. Giao diện web dành cho máy tính, chạy tại http://localhost:3000.

## Các màn hình để thử

| Màn hình | Địa chỉ | Nội dung |
|---|---|---|
| Tổng quan | `/` | Hai kho, xem nhanh tồn tính theo từng mặt hàng; tách rõ phần sổ công việc mẫu |
| Hai kho từ Excel | `/kho/doi-chieu` | 180 dòng hàng, tìm không dấu, lọc kho/nhóm/tình trạng, đối chiếu từng dòng |
| Bảng kích cỡ | `/kho/doi-chieu?view=shirts` | Nam/nữ, dài/ngắn tay, đủ 50 biến thể kể cả hàng bị ẩn trong nguồn |
| Lịch sử nguồn | `/kho/doi-chieu?view=history` | 283 dòng, tách trước/sau mốc chốt, giữ nguyên người yêu cầu và người nhận thực tế khi nguồn có |
| Cần đối chiếu | `/kho/doi-chieu?view=issues` | Bao thư nhỏ lệch 1.230, tổng tồn đầu áo bỏ sót 9, áo nữ dài tay 43 tồn tính −1 |
| Sổ kho thử | `/kho/ton-kho` | Kho chính, kho phụ, tổng hai kho theo từng mặt hàng bằng dữ liệu mẫu |
| Chuyển kho | `/kho/chuyen-kho` | Hai vế ghi đồng thời, tổng công ty không đổi |
| Cấp / Cho / Hủy | `/kho/cap-phat` | Kho chính cấp nội bộ; kho phụ ghi phương thức, bên nhận và ghi chú |
| Báo cáo kho | `/bao-cao/kho` | Nhập–xuất–tồn theo tháng/quý/năm, riêng từng kho hoặc cả hai |
| Báo cáo bên nhận | `/bao-cao/kho?view=issues` | Người nhận nội bộ hoặc bên nhận bên ngoài, kho và phương thức xuất |

## Cách hiểu dữ liệu

- Mốc đã xác nhận: cuối ngày 31/10/2026. Lịch sử từ 01/11/2026 được thể hiện riêng.
- Dữ liệu Excel thật được lưu riêng để đối chiếu: 127 dòng kho chính, 53 dòng kho phụ. Các giao dịch kho mẫu dùng để thử thao tác không làm thay đổi số nguồn này.
- Tồn mở sổ đề xuất được tính từ tồn đầu nguồn và lịch sử đến ngày chốt. Chưa coi các số đề xuất là số kiểm kê đã xác nhận.
- Mỗi dòng có thể lưu số tồn ngày chốt, đơn vị và căn cứ xác nhận. Chặn số dư còn làm âm tồn, chống sửa phiên bản cũ, lưu lịch sử người thao tác. Không tự suy đoán đơn vị.
- Lưu đối chiếu không ghi vào sổ kho. Chưa triển khai nạp hàng loạt dữ liệu nguồn thật thành sổ nghiệp vụ chính thức.
- Xuất Excel đối chiếu có 180 dòng và nhãn chưa ghi sổ. Xuất báo cáo nghiệp vụ phân biệt kho, phương thức, chuyển vào/chuyển ra.
- Hàng nhận lại không dùng được vẫn cộng số lượng vào kho phụ, không cộng vào số có thể cấp của kho chính.
- Sau ghi nhận phiếu, ứng dụng mở đúng phiếu vừa tạo để kiểm tra; phiếu đã ghi dùng thao tác đảo để bù tác động.
- Tệp gốc không bị chỉnh sửa. Chuẩn bị lại cùng nội dung nguồn giữ nguyên các đối chiếu đã lưu.

## Kết quả kiểm tra khi phát triển

| Nhóm | Kết quả | Bằng chứng tại máy |
|---|---:|---|
| Kiểm tra kiểu dữ liệu / build Next.js | Đạt | `pnpm typecheck`, `pnpm build` |
| Kiểm tra nghiệp vụ và bảo mật bằng PostgreSQL nhúng riêng | 59/59 | `pnpm test` |
| Giao diện, nguồn Excel, lọc và xuất hai kho | 12/12 | `.local/evidence/two-warehouses/results.json` |
| Ghi chuyển kho, cho/biếu tặng, xem báo cáo, đảo phiếu; chặn nguồn âm tồn | 5/5 | `.local/evidence/two-warehouses/movement-results.json` |
| Hồi quy thư gửi và chức năng cũ | 13/13 | `.local/evidence/e2e-results.json` |
| Số dư và lịch sử kho sau kiểm tra | Khớp, không âm | `integrity.balance_ok=true`, `integrity.history_ok=true` |
| Số dòng nguồn sau khởi động lại | 180 hàng, 283 lịch sử | Đọc lại từ PostgreSQL đang chạy |
| Lỗi JavaScript trên các bộ kiểm tra trình duyệt | 0 | Các tệp kết quả nêu trên |

Đã kiểm tra không tràn ngang trang ở chiều rộng 1366 và 1920 px. Bảng dữ liệu rộng cuộn trong khung bảng. Ảnh giao diện nằm tại `.local/evidence/two-warehouses/`.

Các phiếu chuyển và cho/biếu tặng do kiểm tra mới tạo đã được đảo để trả số dư về trước khi thử; giữ lịch sử để truy vết. Kiểm tra trình duyệt không xác nhận hoặc sửa số liệu Excel thật.

Đây là kiểm tra trong quá trình phát triển bản local, chưa phải nghiệm thu triển khai Internet, kiểm tra Supabase Auth/Storage thật, kiểm thử tải hoặc nghiệm thu toàn bộ kế hoạch gốc.

## Lưu trữ và chạy lại

- Khởi động: `pnpm start` cho bản đã build; `pnpm dev` khi phát triển. Dữ liệu vẫn lưu sau khi khởi động lại.
- PostgreSQL nhúng: `.local/postgres/`. Nguồn đối chiếu: `.local/source-data/two-warehouses.json`.
- Bản sao trước nâng cấp: `.local/backups/before-two-warehouses-20261126/` gồm cơ sở dữ liệu, tệp đính kèm và khóa runtime.
- Các tệp thật và thư mục `.local` được loại khỏi danh sách đưa lên kho mã nguồn. Không có thao tác đưa dữ liệu lên cloud trong đợt này.
- Chưa xây ứng dụng điện thoại; chưa chuyển môi trường hiện tại sang Supabase/Vercel.
