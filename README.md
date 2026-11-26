# VFC Hành Chính

Bản web máy tính chạy localhost, quản lý kho chính và kho phụ bằng số tồn ban đầu đã chốt. Mã nguồn nằm trong thư mục dự án hiện tại, không di chuyển sang ổ/thư mục khác.

Bản dùng chung sử dụng Supabase cho dữ liệu, đăng nhập và tệp riêng tư; xem [hướng dẫn triển khai](docs/SUPABASE_DEPLOYMENT.md). Cấu hình cloud tách khỏi cấu hình tại máy. R2 đang tạm hoãn.

## Dữ liệu kho ban đầu — chốt ngày 26/11/2026

- [Kho vật tư](http://localhost:3000/kho/ton-kho): 180 mặt hàng, gồm 127 kho chính và 53 kho phụ, có cả mặt hàng hết tồn và số tồn âm ban đầu.
- Số tồn được lấy nguyên theo số đang có đã chốt ngày 26/11/2026. Không tính lại hoặc cộng/trừ thêm lịch sử trước ngày chốt. Không có bước xác nhận lại.
- Các phiếu nhập, cấp/cho/hủy, chuyển kho, nhận lại, kiểm kê và điều chỉnh dùng chung sổ kho này. Báo cáo tính tồn ban đầu trong số mở kỳ, không coi là lần nhập hàng mới.
- Tồn ban đầu được giữ cố định; sửa thay đổi thực tế bằng phiếu điều chỉnh có lý do. Hàng có số tồn âm ban đầu được hiển thị rõ; thao tác mới không được làm tăng thiếu hụt hoặc tạo âm tồn mới.
- Đơn vị chưa có thông tin được đặt tên trung tính “Đơn vị”, không tự suy đoán là cái/bộ/mét/ram. Có thể đổi sang đơn vị đúng trong danh mục trước khi mặt hàng phát sinh nghiệp vụ mới.
- Cấu hình bộ dữ liệu đang dùng: `.local/database-profile.json`. Thư mục cơ sở dữ liệu được ghi trong cấu hình này; không mặc định coi `.local/postgres` là bộ đang dùng.
- Bộ dữ liệu trước chuyển đổi vẫn nguyên tại `.local/postgres/`. Trong bộ mới cũng lưu nội bộ lịch sử kho cũ để truy vết. Không phục hồi đè bộ đang dùng khi chưa đối chiếu các thao tác phát sinh sau khi chốt.
- Khởi tạo chỉ chạy một lần; chạy lại không đặt lại số tồn hoặc xóa giao dịch mới. Không tự nạp lại khi khởi động app.
- Chỉ kiểm tra trình duyệt bằng `node tests/initial-inventory.e2e.mjs` trên dữ liệu thật (chỉ đọc). Các bộ kiểm tra cũ có thao tác mẫu được chặn khi gặp bộ tồn ban đầu đã nạp.

## Mở ứng dụng

Ngày nhập và hiển thị dùng `dd/mm/yyyy`; giờ dùng `hh:mm` từ `00:00` đến `23:59`, theo múi giờ Việt Nam. Mẫu và xem trước Excel dùng cùng định dạng ngày. Tệp cũ chứa ngày ISO vẫn đọc được.

Người thủ kho có thể sử dụng bằng tài khoản riêng. Dữ liệu ban đầu đã nạp, không cần xác nhận lại. Xem [hướng dẫn dùng kho](docs/HUONG_DAN_SU_DUNG_KHO.md). Bản hiện tại mở trên máy đang chạy app; truy cập từ máy khác cần cấu hình địa chỉ dùng chung.

Địa chỉ: [http://localhost:3000](http://localhost:3000)

Tài khoản mẫu:

| Email | Mật khẩu khởi tạo |
|---|---|
| `huy@vfc.local` | `VfcLocal!2026` |
| `vanthu@vfc.local` | `VfcLocal!2026` |

Hai tài khoản có cùng quyền nghiệp vụ. Nếu đã đổi mật khẩu trong ứng dụng, dùng mật khẩu mới. Đây là thông tin thử tại máy, không được tái sử dụng làm tài khoản thật.

## Chạy lại trên Windows

Yêu cầu Node.js 24 và pnpm. Tại thư mục dự án:

```powershell
pnpm install --frozen-lockfile
pnpm dev
```

Lệnh `dev` khởi động PostgreSQL nhúng tại `127.0.0.1:54329`, rồi web tại `127.0.0.1:3000`. Chỉ mở một phiên chạy ứng dụng. Có thể mở bằng `localhost:3000` trong trình duyệt.

Ứng dụng không dùng cloud trong chế độ này. Phông chữ và hình thương hiệu được phục vụ từ máy, không tải từ Google Fonts khi sử dụng.

## Lưu trữ dữ liệu mẫu

- Cơ sở dữ liệu PostgreSQL nhúng: `.local/postgres/`.
- Tệp đính kèm: `.local/files/`.
- Khóa trao đổi giữa web và dịch vụ dữ liệu: `.local/runtime-key`, không gửi xuống trình duyệt.
- Không lưu dữ liệu nghiệp vụ hoặc phiên đăng nhập vào localStorage.
- Cookie phiên là HttpOnly, SameSite=Lax; chỉ có hiệu lực trong 8 giờ ở bản local.
- Dữ liệu không mất khi tải lại trình duyệt hoặc khởi động lại ứng dụng. Seed chỉ chạy khi chưa có dấu hoàn tất khởi tạo.

Để sao lưu bản local, dừng ứng dụng rồi sao chép **toàn bộ thư mục `.local`** đến nơi lưu riêng. Cần cả cơ sở dữ liệu và tệp đính kèm. Không sao chép tệp cơ sở dữ liệu đang được ghi như một bản sao lưu nhất quán.

## Các phần đã có trong bản local

- Đăng nhập hai tài khoản, đổi mật khẩu, đăng xuất và thu hồi các phiên khác khi đổi mật khẩu.
- Tổng quan, tìm nhanh, chỉ tiêu thư và mức tồn.
- Thư nháp/đã gửi/hủy, nhân bản, chỉnh sửa có phiên bản và lý do, dịch vụ kết hợp, khai báo hàng hóa.
- Gợi ý danh bạ không dấu, điền người gửi/phòng ban và bên nhận; lưu người nhận sau khi lưu thư.
- Vận đơn duy nhất, cước chưa có/tạm tính/xác nhận, cước 0 đồng, điều chỉnh cước.
- Hóa đơn gộp nhiều vận đơn và đối chiếu chênh lệch.
- Tồn kho, đơn vị/quy đổi; phiếu nhập, cấp, nhận lại, tồn đầu, điều chỉnh, nháp/ghi nhận/đảo.
- Chống âm tồn hiện tại và lịch sử; nguyên phiếu ghi tất cả hoặc không ghi; nhận lại có giới hạn.
- Kiểm kê có mốc sổ, phát hiện sổ thay đổi, tạo điều chỉnh; khóa/mở kỳ theo thứ tự.
- Báo cáo thư tháng/năm, theo cá nhân/phòng ban và tỉ lệ; báo cáo kho tháng/quý/năm, cấp phát theo người/phòng ban/mặt hàng, thẻ kho.
- Nhập Excel có xem trước và xác nhận; chống lặp phiên/tệp; xuất Excel với mã và điện thoại giữ dạng văn bản.
- Đính kèm riêng tư, kiểm tra loại tệp, tải xuống sau đăng nhập.
- In trang/phiếu có bố cục in, nhật ký thao tác và kiểm tra sổ–số dư.

## Phạm vi cần hoàn thiện so với toàn bộ kế hoạch v2

Đây là bản triển khai local đầu tiên, chưa phải nghiệm thu toàn bộ 36 chương của kế hoạch.

- Chưa chạy bộ dịch vụ Supabase Auth/Storage/PostgREST thật vì máy chưa có Docker/WSL. Người dùng đã cho phép PostgreSQL nhúng tạm thời. Adapter Supabase và migration được chuẩn bị nhưng **chưa được kiểm thử trên Supabase thật**.
- Đăng nhập local dùng tài khoản có mật khẩu băm scrypt và phiên riêng; chưa có MFA hoặc gửi email khôi phục. Không coi đây là bản sẵn sàng triển khai Internet.
- Danh bạ local đang lưu mỗi bộ người liên hệ/công ty/địa chỉ trong một mục. Chưa có cấu trúc công ty–nhiều địa chỉ riêng và công cụ hợp nhất danh bạ đầy đủ như v2.
- Chưa có nhập bảng kê cước chuyên biệt, gắn vận đơn hàng loạt, lưu bộ lọc/cấu hình cột, cảnh báo mức dùng bình quân và tác vụ toàn vẹn chạy theo lịch.
- Chưa có bảng so sánh/giải quyết sửa chồng: hiện chặn lưu phiên bản cũ và giữ phần đã nhập.
- Chưa đo trên tải hiệu năng lớn; chưa có diễn tập sao lưu/khôi phục có số đo; chưa triển khai CI hay môi trường cloud.
- Các mẫu in nâng cao, mẫu A5 và phân trang bản in cần nghiệm thu trên máy in thực tế.
- Chưa xây giao diện điện thoại; chưa tích hợp Vietnam Post API.

## Kiểm tra

```powershell
pnpm typecheck
pnpm test
node tests/e2e.mjs
pnpm build
```

Kiểm tra cơ sở dữ liệu dùng PostgreSQL nhúng trong bộ nhớ riêng, không sửa dữ liệu local. Kiểm tra trình duyệt dùng Chrome đã cài; tạo dữ liệu có tiền tố `qa_`, hủy thư và đảo phiếu thử sau kiểm tra, giữ lịch sử để truy vết. Không dùng script E2E này trên dữ liệu thật.

Với bộ kho 180 mặt hàng đang dùng, chạy các kiểm tra an toàn sau thay cho `tests/e2e.mjs`:

```powershell
node tests/initial-inventory.e2e.mjs
node tests/storage-navigation.e2e.mjs
```

Hai kịch bản này không sửa nghiệp vụ hay số tồn. Kịch bản lưu trữ có tạo bản sao lưu và khôi phục vào thư mục riêng trong `.local` để đối chiếu; không chuyển ứng dụng sang bộ dữ liệu khôi phục.

Trong Cài đặt có nhập dữ liệu, theo dõi dung lượng, làm mới bộ nhớ đệm, tạo và tải bản sao lưu mã hóa. Xem [hướng dẫn lưu trữ và khôi phục](docs/LUU_TRU_VA_SAO_LUU.md). Git đã được khởi tạo tại máy; chưa gắn remote GitHub và chưa kết nối R2.

Ảnh và kết quả phát triển được lưu tại `.local/evidence/`. Kết quả kiểm tra có phạm vi cụ thể trong `docs/BAO_CAO_KIEM_THU_LOCAL.md` sau khi kiểm tra hoàn tất.

## Hướng chuyển sang Supabase local

1. Cài và chạy môi trường Docker tương thích trên Windows.
2. Chạy `pnpm db:start` để dựng dịch vụ local.
3. Áp migration bằng CLI và tạo hai thành viên bằng script vận hành.
4. Cấu hình `.env.local` từ `.env.example`, chọn `DATA_PROVIDER=supabase`, dùng URL local và khóa publishable phù hợp.
5. Tạo bucket riêng tư và chính sách bằng migration Storage.
6. Chạy lại kiểm tra truy cập, RPC, Auth và Storage bằng dịch vụ thật trước khi kết luận đạt.

Cấu trúc ứng dụng: `app/` là các màn hình; `components/` là phần giao diện dùng lại; `lib/` là kết nối, xử lý và định dạng; `supabase/migrations/` là nghiệp vụ PostgreSQL; `scripts/` là môi trường local; `tests/` là kiểm tra.

Kế hoạch gốc v2 được giữ tại [docs/reference/KE_HOACH_BUILD_WEB_APP_VFC_v2.md](docs/reference/KE_HOACH_BUILD_WEB_APP_VFC_v2.md).
