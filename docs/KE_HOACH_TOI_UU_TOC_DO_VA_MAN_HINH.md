# Kế hoạch tối ưu tốc độ và tự căn chỉnh màn hình — VFC Hành Chính

Ngày lập: 26/11/2026. Phạm vi: bản web dùng máy tính, bao gồm các tab chính, tab con, biểu mẫu và báo cáo. Kế hoạch gốc được cập nhật ngày 27/11/2026: chuyển cả Supabase và Vercel Functions sang Seoul theo quyết định mới. Kết quả thực hiện được ghi tại `KET_QUA_TOI_UU_SEOUL.md`.

## 1. Kết quả cần đạt

1. Bấm chuyển tab có phản hồi ngay, không tạo cảm giác đứng ứng dụng.
2. Giảm thời gian đọc và lưu dữ liệu thật, giảm số lần gọi dịch vụ và số dữ liệu tải thừa.
3. Khi quay lại trang vừa xem, tận dụng dữ liệu đã tải và kiểm tra thay đổi đúng lúc.
4. Hai người dùng vẫn nhìn thấy thay đổi của nhau; số tồn dùng để ghi nhận nhập/xuất luôn được kiểm tra tại cơ sở dữ liệu.
5. Ở mức zoom trình duyệt 100%, giao diện tự bố trí theo phần diện tích thực sự có thể sử dụng. Các nút, trường nhập và nội dung đều truy cập được, không cần người dùng thu nhỏ cả trang.
6. Giữ nhận diện VFC, định dạng ngày dd/mm/yyyy, giờ 00:00–23:59 và các quy tắc nghiệp vụ đã chốt.
7. Dùng các dịch vụ hiện có trong hạn mức miễn phí. Không thêm gói trả phí, Redis hay dịch vụ trung gian chỉ để làm bộ nhớ đệm.

“Hiển thị toàn bộ nội dung” được hiểu là không mất thông tin, không che nút và không tràn khung trang. Danh sách dài vẫn cần cuộn dọc hoặc phân trang; bảng có rất nhiều cột có thể cuộn trong chính bảng. Không thu toàn bộ 1.500 nhân sự hoặc mọi cột báo cáo vào một màn hình bằng chữ quá nhỏ.

Điện thoại chưa nằm trong phạm vi xây dựng một giao diện nghiệp vụ riêng. Cửa sổ web hẹp vẫn phải giữ khả năng truy cập nội dung.

## 2. Những điểm đã xác minh

### 2.1. Cấu hình trước khi tối ưu

Đã đọc trực tiếp cấu hình Functions của dự án Vercel:

- Vùng đang chọn: **Washington, D.C., Mỹ — iad1**.
- Supabase của dự án được đặt tại **Singapore — ap-southeast-1**.
- Vercel hiện bật Fluid Compute. Gói hiện tại cho chọn một vùng; giao diện có lựa chọn Singapore — sin1.

Đây là điểm nghẽn cần xử lý đầu tiên. Một lần mở trang có thể gồm nhiều lượt kiểm tra phiên, thành viên và đọc dữ liệu; khoảng cách Mỹ–Singapore làm tăng thời gian của từng lượt. Chưa có phép đo mới để kết luận điểm này chiếm bao nhiêu phần trăm tổng thời gian chờ.

Hướng xử lý: chuyển Functions về **sin1**, gần Supabase, rồi triển khai lại và xác minh vùng của bản triển khai thực tế. Giữ nguyên cơ sở dữ liệu và địa chỉ web. Hướng dẫn chính thức cũng khuyến nghị đặt nơi xử lý gần nguồn dữ liệu. [Tài liệu Vercel](https://vercel.com/docs/functions/configuring-functions/region).

### 2.2. Các điểm trong mã nguồn

| Điểm đã thấy | Vị trí | Ảnh hưởng có thể gây ra | Hướng xử lý |
|---|---|---|---|
| Khung ứng dụng đọc `directory` chỉ để lấy ngày hiện tại | `app/(app)/layout.tsx` | Lần tải khung ban đầu phải chờ một gói danh mục lớn | Trả thông tin khởi tạo nhỏ: thành viên, ngày Việt Nam và phiên bản dữ liệu cần thiết |
| `directory` chứa phòng ban, tối đa 100 nhân sự đầu, toàn bộ người nhận, mặt hàng, nhóm, đơn vị và quy đổi | `private.directory_compact()` | Nhiều trang nhận các danh mục không dùng tới; người nhận tăng thì gói tiếp tục lớn | Tách từng danh mục và tìm gợi ý theo nhu cầu |
| Luồng đọc phải chờ xác thực rồi mới gọi đọc dữ liệu | `lib/server.ts`, `proxy.ts` | Các bước nối tiếp làm độ trễ đường truyền cộng dồn | Đo riêng từng bước, loại kiểm tra trùng trong cùng yêu cầu, giữ kiểm tra quyền cần thiết |
| Sau mọi lệnh nghiệp vụ đều yêu cầu làm mới từ layout gốc; phía giao diện còn gọi `router.refresh()` | `lib/actions.ts`, `components/ui.tsx` | Có thể làm đọc lại phạm vi rộng hơn thay đổi thực tế | Xác định một nơi điều phối sau lưu và chỉ cập nhật nhóm dữ liệu liên quan |
| Bộ nhớ đệm ở `read()` dùng React `cache()` theo lượt dựng phía máy chủ | `lib/server.ts` | Đã tránh một phần đọc trùng trong cùng lượt dựng, nhưng chưa phải kho dữ liệu dùng lại lâu hơn khi đổi tab | Bổ sung bộ nhớ đệm có thời hạn ở phía trình duyệt cho các phần phù hợp |
| Có thư viện TanStack Query nhưng chưa thấy thiết lập QueryClient dùng chung trong mã giao diện đã rà | `package.json`, `components`, `app` | Chưa tận dụng thư viện đã cài để gộp yêu cầu và dùng lại dữ liệu | Đưa vào từng phần, không viết lại toàn bộ ứng dụng cùng lúc |
| Một số Link tắt tải trước; thành phần `Tabs` nhận tham số `prefetch` nhưng chưa truyền xuống Link | `components/page.tsx`, các thẻ nước/vật tư/cấp phát | Ý định cấu hình và hành vi thực tế không thống nhất | Chuẩn hóa chính sách tải trước theo loại liên kết |
| Nước uống đọc danh mục trước, sau đó mới đọc dữ liệu trang; phần dữ liệu chung còn chứa nhiều khối | `components/water/screen.tsx`, các hàm đọc nước | Các trang phụ phải chờ và nhận nhiều dữ liệu hơn mức cần | Tách tồn tóm tắt, lịch, vỏ, danh sách phiếu và chi tiết |
| Danh sách phiếu nước gọi hàm tạo chi tiết, gồm thêm các dữ liệu liên quan | `private.water_read()`, `private.water_document_json()` | Các phép tổng hợp và truy vấn con tăng theo số dòng | Danh sách trả bản tóm tắt; chỉ đọc chi tiết, đính kèm và nhật ký khi mở phiếu |
| Nền đăng nhập là PNG 8000×4500, khoảng 4,80 MB | `public/brand/login-vfc.png` | Chậm tải hình lần đầu và tốn băng thông | Tạo bản web nhẹ hơn từ chính ảnh hiện có, giữ nguyên nội dung và màu |
| Bố cục đã có một số mức thích ứng nhưng còn nhiều kích thước tối thiểu cố định | Các tệp CSS của khung, bảng, cài đặt và nước uống | Cửa sổ hẹp hoặc màn hình đặt tỷ lệ hiển thị lớn dễ thiếu chỗ | Thiết kế theo diện tích phần nội dung, chiều cao và độ rộng thực tế |

Không kết luận mọi lần chuyển trang đều tải trùng `directory`: React cache và cơ chế giữ layout của Next.js đã có tác dụng ở một số trường hợp. Cần đo các yêu cầu thực tế trước khi sửa.

Danh sách nhân sự hiện đã có phân trang phía máy chủ, và `allPeople()` dành cho nhập/xuất chủ động. Không coi ứng dụng hiện đang tải cả 1.500 người mỗi lần đổi tab.

### 2.3. Phần chưa đo trong lượt lập kế hoạch

- Thời gian từng tab trên máy người dùng đang sử dụng, trước và sau thay đổi.
- Tỷ lệ chậm do khởi động xử lý sau thời gian không có truy cập, mạng nội bộ hoặc trình duyệt.
- Chi phí thực thi từng câu đọc ở Supabase khi đã có nhiều giao dịch.
- Kích thước dữ liệu trả về và số yêu cầu thực tế của từng thao tác có đăng nhập.

Các mục này là đầu việc của giai đoạn đo, không thay bằng nhận định từ mã nguồn.

## 3. Mục tiêu đo được

Các số dưới đây là mục tiêu để nghiệm thu, cần đối chiếu lại sau khi có số đo ban đầu. Điều kiện: mạng văn phòng ổn định, hai người dùng, dữ liệu trong phạm vi đã thử, trình duyệt zoom 100%.

| Thao tác | Mục tiêu ban đầu |
|---|---|
| Bấm tab, mở hộp nhập, thu/mở sidebar | Có phản hồi giao diện trong khoảng 100 ms |
| Đổi tab đã có dữ liệu hợp lệ trong bộ nhớ | Nội dung sẵn có hiện trong khoảng 300–500 ms; kiểm tra mới không chặn toàn trang |
| Đọc trang phổ biến khi nơi xử lý đã sẵn sàng | 95% lượt hoàn tất nội dung chính trong 1,5 giây |
| Mở trang đầu sau đăng nhập, khi nơi xử lý đã sẵn sàng | 95% lượt thấy nội dung chính trong 2,5 giây |
| Lưu một thư hoặc một phiếu thông thường | 95% lượt nhận kết quả xác nhận trong 2 giây; nút phản hồi ngay khi bấm |
| Tìm tên hoặc mã | Gộp các phím gõ cách nhau khoảng 200–300 ms; không gửi lại kết quả của từ khóa cũ |
| Thay đổi do người còn lại ghi nhận | Kiểm tra lại khi quay về cửa sổ; khi đang làm việc, mục tiêu cập nhật trong 30 giây |
| Bố cục | Không tràn ngang toàn trang, không che nút lưu/đóng ở các kích thước nghiệm thu |

Tách riêng lượt truy cập sau thời gian dài không sử dụng và tác vụ lớn: nhập danh sách, xuất cả năm, tải tệp, tính cấp phát hàng loạt. Những tác vụ này cần tiến trình và giới hạn riêng; không áp mục tiêu lưu một phiếu cho cả đợt lớn.

Đo ít nhất số giữa, số chậm ở nhóm 5% cuối, kích thước trả về và số yêu cầu. Không chỉ báo một lượt nhanh nhất hoặc điểm Lighthouse của trang đăng nhập.

## 4. Trình tự thực hiện

### Giai đoạn 0 — Đo trước khi sửa

1. Ghi nhận commit và cấu hình bản đang chạy; lập danh sách trang chính/tab con từ mã nguồn.
2. Dùng tài khoản thử trên bộ dữ liệu tách riêng để đo các thao tác ghi. Bản thật chỉ đọc khi đo thông thường.
3. Đo lần đầu, lần thứ hai, quay lại tab cũ, đổi bộ lọc và mở chi tiết. Đo khoảng 10 lượt cho luồng quan trọng khi đã sẵn sàng; ghi riêng các lượt đầu sau thời gian nghỉ.
4. Tách thời gian xác thực, đọc thành viên, chờ cơ sở dữ liệu, dựng trang và xử lý trên trình duyệt. Ghi thời gian, kích thước, loại thao tác; không ghi token, mật khẩu, địa chỉ hoặc nội dung chứng từ.
5. Kiểm tra số yêu cầu tự phát sinh khi vừa vào trang và khi chưa bấm liên kết nào.
6. Chụp bố cục các màn hình nghiệm thu, ghi vị trí bị tràn/che/cần thu nhỏ.

Đầu ra: bảng trước sửa, bản đồ yêu cầu theo trang và danh sách điểm nghẽn xếp theo tác động. Không bật thêm công cụ trả phí để lấy số đo.

### Giai đoạn 1 — Sửa nơi chạy và các bước chờ chung

1. Chuyển dữ liệu Supabase sang Seoul và vùng Functions từ iad1 về icn1 bằng cấu hình dự án được ghi nhận rõ trong mã nguồn/cấu hình triển khai; tránh để dashboard và cấu hình mã nguồn mâu thuẫn.
2. Triển khai lại, xác minh bản mới thực sự xử lý tại Seoul. Proxy/Routing Middleware có cơ chế vùng riêng; không mặc định mọi thành phần đều chuyển theo Functions.
3. Thay việc đọc danh mục ở layout bằng thông tin khởi tạo gọn. Ngày phải tiếp tục là ngày Việt Nam và đổi đúng khi qua nửa đêm.
4. Đo việc xác thực để loại chờ trùng. Client Supabase chỉ dùng trong phạm vi yêu cầu, không tạo một client mang phiên người dùng dùng chung toàn máy chủ.
5. Nếu cân nhắc dùng kết quả xác minh token thay cho một lượt gọi Auth từ xa, phải kiểm tra hết phiên, ngừng tài khoản, thu hồi và đăng xuất trước. Không tự bỏ kiểm tra thành viên hoặc lưu dài hạn kết quả “được phép truy cập”.
6. Giảm ảnh nền đăng nhập, mục tiêu bản mặc định khoảng 200–400 KB nếu chất lượng thực tế đạt. Có thể thêm bản lớn cho màn hình mật độ cao; xác minh dung lượng và hình ảnh, không ép giảm chất lượng bằng mọi giá.

Đầu ra: đo lại để biết phần lợi ích từ vùng chạy và khởi tạo, trước khi thay nhiều cơ chế dữ liệu.

### Giai đoạn 2 — Mỗi trang chỉ đọc phần nó cần

Tách các hợp đồng dữ liệu rõ ràng:

| Nhóm đọc | Chỉ trả về |
|---|---|
| Khởi tạo khung | Thành viên đang dùng, ngày Việt Nam, thông tin phiên bản cần thiết |
| Tổng quan | Các tổng số và danh sách ngắn đang được hiển thị |
| Danh mục | Phòng ban/đơn vị/nhóm theo yêu cầu; người nhận và nhân sự tìm theo từ khóa, có giới hạn |
| Tồn vật tư | Số dư và thuộc tính cần cho bảng tồn; không kèm cả lịch sử chứng từ |
| Phiếu kho/thư | Trang danh sách đã lọc; mở một bản ghi mới đọc chi tiết của bản ghi đó |
| Nước uống | Tách tồn 3 loại, vỏ, đơn đặt, lịch, phiếu, kiểm kê và báo cáo |
| Lịch nước | Chỉ khoảng ngày cần xem và phạm vi đệm nhỏ; không tải toàn bộ lịch sử mọi năm |
| Cấp phát định kỳ | Danh sách đợt, trang người trong đợt và tổng hợp nhu cầu tương ứng |
| Nhật ký/đính kèm | Chỉ tải khi mở phần xem tương ứng |

Thực hiện thêm:

- Cho các yêu cầu độc lập chạy đồng thời sau khi đã xác thực; không tạo chuỗi chờ chỉ để lấy ngày hoặc danh mục ít thay đổi.
- Mỗi danh sách mặc định 50 dòng; bộ chọn gợi ý khoảng 20–50 kết quả. Có tổng số, tìm kiếm và nút chuyển trang.
- Giữ việc tải đủ dữ liệu cho xuất báo cáo/nhập danh sách ở tác vụ chủ động. Không dùng bộ nhớ 50 dòng của màn hình làm nguồn cho xuất cả năm.
- Không bắt toàn Tổng quan chờ một khối chậm: tách các khối kho, nước và thư để hiển thị dần, giữ chỗ tránh nhảy bố cục.
- Đo truy vấn trước khi thêm chỉ mục. Ưu tiên các điều kiện thực tế: ngày, kho, người nhận/người được cấp, trạng thái, mã và nhóm. Chỉ thêm chỉ mục chứng minh được lợi ích vì chúng cũng tốn dung lượng và thời gian ghi.
- Không dùng cấu hình Data API để vô tình tăng giới hạn đọc toàn bộ dữ liệu.

### Giai đoạn 3 — Bộ nhớ đệm và cập nhật có kiểm soát

Ưu tiên bộ nhớ trong trình duyệt, tận dụng TanStack Query đã có. Mã đọc phía máy chủ tiếp tục xác thực, kiểm tra thành viên và dùng quyền của chính tài khoản đang đăng nhập.

| Dữ liệu | Thời gian dùng lại ban đầu | Khi phải kiểm tra mới |
|---|---|---|
| Phòng ban, nhóm, đơn vị tính | Khoảng 5 phút | Sau khi sửa danh mục hoặc phát hiện phiên bản mới |
| Tìm gợi ý tên/mã | Khoảng 1–2 phút theo từ khóa | Tên/mã vừa được thêm hoặc sửa |
| Danh sách thư/phiếu đang xem | Khoảng 30 giây | Sau ghi/hủy/sửa, quay lại cửa sổ hoặc phát hiện thay đổi |
| Tồn kho/tồn nước để xem | Khoảng 10–15 giây | Sau mọi nghiệp vụ liên quan; trước khi lập thao tác cần số mới |
| Chi tiết chứng từ | Theo ID và phiên bản | Sau sửa/ghi nhận/đảo hoặc có thay đổi từ người khác |
| Báo cáo kỳ đã khóa | Có thể dài hơn sau khi xác minh | Khi kỳ được mở lại hoặc có điều chỉnh liên quan |
| Quyền đăng nhập và số dùng để kiểm tra ghi kho | Không dùng bộ nhớ cũ làm căn cứ cho phép | Máy chủ/cơ sở dữ liệu phải kiểm tra khi yêu cầu đến |

Các thời hạn trên là cấu hình khởi đầu, sẽ điều chỉnh bằng số đo và hạn mức, không phải cam kết mọi dữ liệu được phép cũ tới hết thời hạn.

Yêu cầu kỹ thuật và hành vi:

1. Khóa bộ nhớ chứa người dùng, môi trường, loại dữ liệu, trang, bộ lọc và ID/phiên bản khi cần. Hai bộ lọc khác nhau không được dùng nhầm kết quả.
2. Gộp các yêu cầu đọc giống nhau đang chạy. Dữ liệu khởi tạo từ máy chủ được đưa vào bộ nhớ đúng cách để tránh vừa nhận xong lại gọi một lượt giống hệt.
3. Giới hạn dung lượng/số trang giữ trong bộ nhớ; loại trang ít dùng sau khoảng 10 phút. Không tải trước cả danh bạ, cả lịch sử hoặc 1.500 người.
4. Xóa dữ liệu của phiên khi đăng xuất, đổi tài khoản hoặc nhận lỗi không còn quyền. Tài khoản tiếp theo không được thấy nội dung người trước qua bộ nhớ.
5. Giữ phản hồi có đăng nhập ở chế độ riêng tư, không đưa vào bộ nhớ công khai của CDN. `no-store` ở HTTP không ngăn việc dùng bộ nhớ ứng dụng có kiểm soát trong phiên.
6. Không lưu mật khẩu/token nghiệp vụ vào localStorage. Các lựa chọn giao diện như sidebar có thể giữ riêng. Không xây hàng đợi tự ghi kho khi mất mạng trong đợt sửa này.
7. Tạo phiên bản thay đổi theo nhóm dữ liệu, tăng trong cùng giao dịch đã ghi thành công. Không tăng bộ đếm trước khi giao dịch thực sự hoàn tất.
8. Sau khi người hiện tại lưu, cập nhật bản ghi vừa nhận và làm mất hiệu lực các tổng số/danh sách bị ảnh hưởng. Dùng bộ đếm nhẹ để biết thay đổi từ người còn lại.
9. Chỉ có một đầu mối kiểm tra thay đổi trên mỗi trang ứng dụng; tránh mỗi khối cùng thăm dò một lần. Kiểm tra khi quay lại cửa sổ và tối đa khoảng 30 giây khi trang đang hoạt động; tạm dừng khi tab bị ẩn, tránh làm mới trên mỗi lần rê chuột.
10. Trước khi gửi phiếu, số lượng và phiên bản phải được máy chủ kiểm tra lại trong giao dịch. Nếu người khác vừa dùng hết tồn thì báo rõ, giữ biểu mẫu để sửa.

Không kỳ vọng bộ nhớ trong một tiến trình Vercel sẽ tồn tại mãi hoặc được chia sẻ giữa mọi tiến trình. Không dùng bộ nhớ đó làm nơi lưu chứng từ hay hàng đợi ghi.

### Giai đoạn 4 — Chuyển tab và lưu nhanh, có phản hồi rõ

- Giữ sidebar, thanh ngang và khung trang khi đổi nội dung. Có trạng thái “đang mở” tại mục vừa bấm và phần chờ tương ứng với trang sắp đến.
- Giữ trạng thái chọn thực tế theo đường dẫn; trạng thái chờ tách riêng. Nếu đổi trang thất bại thì không để menu báo đã mở một trang chưa đến được.
- Bổ sung phần chờ riêng cho kho, nước, thư, danh mục và báo cáo. Trang dài chỉ chờ ở khối dữ liệu liên quan.
- Chuẩn hóa `Tabs`: tham số tải trước phải có tác dụng thật. Không bật tải trước vô điều kiện cho mọi dòng chứng từ hoặc mọi tháng lịch.
- Tải trước có chọn lọc khi người dùng dừng chuột khoảng 150–250 ms hoặc đưa bàn phím tới tab. Ưu tiên các tab chính và tab liền kề; hạn chế 1–2 yêu cầu nền đồng thời, dừng khi không còn phù hợp.
- Tải trước chỉ đọc, tuyệt đối không tạo đơn nước, ghi phiếu, tăng tồn, xuất tệp hoặc kích hoạt nghiệp vụ.
- Sau lưu, chỉ có một cơ chế điều phối làm mới. Đo xem Server Action đã gửi phần trang cập nhật hay chưa trước khi loại/bổ sung `router.refresh()`; không sửa hàng loạt theo phỏng đoán.
- Hạn chế `revalidatePath('/', 'layout')` cho mọi lệnh. Dùng bảng liên hệ nghiệp vụ ở mục 5 để cập nhật đúng phạm vi.
- Nút phản hồi ngay, chống bấm hai lần. Trong lúc chờ có thể hiển thị dòng “Đang ghi nhận”, nhưng chỉ báo “Đã ghi nhận” khi máy chủ xác nhận thành công.
- Lưu lỗi hoặc mất mạng phải giữ dữ liệu nhập. Thử lại dùng cùng mã chống trùng cho cùng nội dung; khi nội dung đổi phải theo đúng quy tắc mã yêu cầu hiện có.
- Tìm kiếm tiếp tục gộp các phím gõ và hủy yêu cầu cũ; ưu tiên dùng lại kết quả vừa xem theo đúng từ khóa.

Next.js có hỗ trợ tải trước và phần chờ, nhưng tải trước quá nhiều cũng tạo chi phí không cần thiết. [Hướng dẫn tải trước](https://nextjs.org/docs/app/guides/prefetching), [chuyển trang và hiển thị dần](https://nextjs.org/docs/app/getting-started/linking-and-navigating).

## 5. Bảng cập nhật sau nghiệp vụ

| Khi làm việc này | Phần phải cập nhật ngay | Phần không cần tải lại toàn bộ |
|---|---|---|
| Thêm/sửa/hủy thư | Thư vừa thao tác, danh sách đang xem, tổng thư/cước và báo cáo bị ảnh hưởng | Tồn vật tư, lịch nước, toàn bộ nhân sự |
| Đổi hóa đơn/cước | Chi tiết thư/hóa đơn, đối chiếu và tổng cước liên quan | Kho và nước |
| Nhập/xuất/nhận lại/chuyển/đảo kho | Phiếu, tồn của mặt hàng/kho liên quan, thẻ kho, tổng quan và báo cáo liên quan | Danh bạ gửi thư và lịch đặt nước |
| Cấp phát định kỳ | Phiếu kho, tồn, số đã cấp của người/đợt, nhu cầu còn thiếu và tổng hợp | Toàn bộ lịch sử mọi đợt |
| Nhập/xuất/thu/trả vỏ nước | Phiếu, tồn nước/vỏ, nơi giữ, tổng quan và báo cáo liên quan | Kho vật tư và danh sách thư |
| Đặt/nhận/hủy nước | Đơn, lượng chờ, lịch liên quan; cập nhật tồn/vỏ nếu có giao nhận được ghi nhận | Mọi tháng lịch khác |
| Sửa cơ cấu/nhân sự | Danh mục liên quan, bộ chọn và hồ sơ/đợt còn cần tính lại | Không tự sửa tên đã chụp trong chứng từ lịch sử |
| Khóa/mở kỳ | Trạng thái kỳ, báo cáo và các biểu mẫu chịu ảnh hưởng | Toàn bộ ứng dụng |

## 6. Cơ chế tự căn chỉnh theo màn hình

### 6.1. Căn theo cửa sổ thực tế

Lấy độ rộng và chiều cao có thể dùng của cửa sổ trình duyệt, đồng thời xét độ rộng phần nội dung sau sidebar. Không dựa đơn thuần vào thông số màn hình 1920×1080.

Ví dụ màn hình 1920×1080 ở tỷ lệ hiển thị Windows 150% có không gian theo đơn vị giao diện nhỏ hơn đáng kể. Khi người dùng kéo sang màn hình khác hoặc chia đôi cửa sổ, bố cục phải tự tính lại, giữ nội dung biểu mẫu đang nhập.

Ưu tiên CSS co giãn và quy tắc theo vùng chứa. Chỉ dùng theo dõi thay đổi kích thước bằng mã khi cần cho biểu đồ, danh sách dài hoặc vị trí bộ chọn. Không áp `zoom`, `transform: scale()` cho cả ứng dụng và không khóa khả năng phóng to của trình duyệt.

### 6.2. Mức bố trí dự kiến

Các khoảng dưới đây tính theo độ rộng cửa sổ hiển thị thực tế, có điều chỉnh theo phần nội dung. Ngưỡng cuối cùng được chốt bằng bảng và biểu mẫu thật.

| Độ rộng | Điều hướng | Phần nội dung |
|---|---|---|
| Từ 1440 px | Sidebar đầy đủ khoảng 220–234 px | Có thể chia 3–4 thẻ nếu đủ chỗ; bảng có khoảng cách thoải mái |
| 1200–1439 px | Sidebar khoảng 200–208 px; cho phép thu gọn | Hai cột chính; bộ lọc tự xuống hàng |
| 1024–1199 px | Ưu tiên sidebar biểu tượng khoảng 64–76 px | Một hoặc hai cột tùy khối; thanh thao tác gọn |
| 768–1023 px hoặc chia đôi cửa sổ | Điều hướng dạng ngăn mở/đóng, không chiếm thường trực phần lớn chiều ngang | Một cột; biểu mẫu thích ứng; bảng cuộn trong khối |
| Hẹp hơn | Giữ truy cập các mục bằng ngăn điều hướng và bố cục một cột | Phương án duy trì khả năng dùng web; chưa thiết kế sản phẩm điện thoại riêng |

Tách lựa chọn tự động theo màn hình với lựa chọn thu/mở do người dùng bấm. Khi tự chuyển mức bố trí, không ghi đè lựa chọn đã lưu của người dùng. Màn hình quá hẹp có thể tạm dùng ngăn điều hướng để bảo đảm phần nhập liệu có chỗ.

### 6.3. Khung, sidebar và thanh ngang

- Giữ nút ba gạch trong sidebar, kích thước biểu tượng gọn theo yêu cầu trước đây. Khi sidebar thu gọn, mọi biểu tượng vẫn bấm được và có tên khi rê chuột/điều khiển bàn phím.
- Thanh ngang luôn đứng yên; vùng nội dung chính là vùng cuộn của trang. Sidebar có vùng cuộn điều hướng riêng khi chiều cao không đủ.
- Chiều cao khung theo cửa sổ hiển thị hiện tại; phần con được phép co lại, không bị đẩy tràn bởi kích thước tối thiểu cố định.
- Thanh ngang giảm khoảng cách, rút phần mô tả tài khoản hoặc cách trình bày ô tìm trước khi mất nút đăng xuất/tìm kiếm.
- Sử dụng khoảng cách co giãn có mức tối thiểu/tối đa. Chữ chính khoảng 16 px, chữ trong bảng khoảng 14 px, nhãn phụ khoảng 12–13 px; không giải quyết tràn bằng cách thu chữ cả ứng dụng xuống quá nhỏ.
- Màn hình rộng dùng thêm diện tích cho bảng và biểu mẫu; khối văn bản hướng dẫn giữ độ dài dòng dễ đọc. Không để khoảng trắng quá lớn trong khi bảng bị ép hẹp.

### 6.4. Tab con, bộ lọc và nút thao tác

- Tab con ít mục tự phân bố; nhiều mục có thể xuống hàng rõ ràng hoặc dùng thanh cuộn trong vùng tab, luôn đưa mục đang chọn vào vùng nhìn thấy.
- Tiêu đề và nút tạo mới tách hàng khi thiếu chỗ; không để nút quan trọng nằm ngoài màn hình.
- Bộ lọc xếp theo số cột phù hợp. Các điều kiện ít dùng có thể đưa vào “Bộ lọc thêm”, có chỉ báo khi đang áp dụng, không tự mất điều kiện đã chọn.
- Giữ bộ lọc trong đường dẫn để Back/Forward và tải lại đúng trạng thái.

### 6.5. Bảng dữ liệu và ma trận áo

- Không có thanh cuộn ngang ở toàn bộ trang. Bảng rộng có khung cuộn ngang riêng, tiêu đề cột rõ, cột định danh được giữ khi cần.
- Tên dài được xuống dòng hợp lý; mã và số quan trọng giữ dễ đọc. Không cắt mất giá trị mà không có cách xem đủ.
- Cột ít dùng có thể mở trong phần “Xem thêm” hoặc bảng chi tiết; mọi trường vẫn có chỗ truy cập. Không âm thầm ẩn các thông tin nghiệp vụ bắt buộc.
- Ma trận áo giữ cột kiểu tay/nhóm áo và các cột size dùng cùng cấu trúc. Size và số lượng canh giữa theo đúng trục dọc. Các bảng nam/nữ tương ứng phải dùng chung quy tắc độ rộng.
- Khi nhiều size không đủ chỗ, cuộn trong chính ma trận, giữ nhãn định danh. Không ép tất cả cột nhỏ tới mức khó phân biệt số.
- Danh sách nhân sự/đợt cấp phát phân trang phía máy chủ. Chỉ cân nhắc dựng các dòng đang nhìn thấy khi số đo cho thấy trình duyệt là điểm nghẽn; không thêm cơ chế phức tạp cho bảng 50 dòng.
- Bản in/xuất giữ đủ cột và dữ liệu đúng theo bộ lọc, không phụ thuộc cột đang thu gọn trên màn hình.

### 6.6. Biểu mẫu và cửa sổ nhập liệu

- Biểu mẫu đủ rộng dùng hai cột; hẹp tự chuyển một cột. Trường ngày, giờ, số lượng và đơn vị vẫn có chiều rộng đủ nhập.
- Hộp nhập có chiều rộng/chiều cao tối đa theo cửa sổ thực tế, chừa mép. Tiêu đề và hàng nút lưu/đóng luôn có thể tiếp cận; phần thân dài cuộn bên trong.
- Danh sách nhiều mặt hàng trong một phiếu có khung riêng, giữ nhãn và nút thêm dòng. Việc đổi kích thước không làm mất người nhận, số lượng hoặc nội dung đang nhập.
- Bộ chọn người/vật tư/phòng ban tự mở lên hoặc xuống theo chỗ trống, không rộng hơn vùng có thể dùng. Tính lại vị trí khi cuộn vùng nội dung, đổi kích thước hoặc thu/mở sidebar.
- Không dùng chế độ vừa khung bằng cách giấu phần nội dung quá chiều cao.

### 6.7. Tổng quan và lịch nước

- Thẻ tổng hợp tự đổi 4 → 2 → 1 cột theo độ rộng thực sự của khối.
- Biểu đồ tự đo phần chứa, giữ nhãn và số đọc được; hạn chế hiệu ứng làm nặng khi chuyển tab.
- Lịch nước vẫn có thu/mở; mặc định gọn. Chiều cao ngày theo không gian còn lại, ngày có nhiều lịch hiện số lượng và mở chi tiết, không đẩy toàn trang cao bất thường.
- Với cửa sổ rất hẹp, có thể trình bày danh sách lịch theo ngày trong vùng lịch thay vì ép bảy cột; vẫn chọn được tháng và có đủ sự kiện.
- Các nút tháng trước/sau giữ dạng biểu tượng và tháng ở giữa chọn được như yêu cầu đã chốt.

## 7. Phạm vi kiểm tra theo từng phần

| Phần chính | Các trang/chức năng phải đi qua |
|---|---|
| Đăng nhập và khung | Đăng nhập, đăng xuất, hết phiên, sidebar, thanh ngang, tìm nhanh, Back/Forward |
| Tổng quan | Tổng hai kho, cảnh báo, nước, thống kê thư, liên kết sang danh sách đã lọc |
| Thư gửi | Danh sách, bộ lọc, tạo/sửa/nhân bản/hủy, gợi ý người gửi, người nhận, đính kèm, hóa đơn/đối chiếu |
| Kho vật tư | Tồn hai kho, chọn thẻ kho và quay về, nhập/xuất/nhận lại/chuyển/đảo, phiếu chi tiết, ma trận áo, kiểm kê, khóa kỳ |
| Cấp phát | Danh sách đợt, người trong đợt, nhu cầu, cấp thực tế, lịch sử và hồ sơ định mức |
| Nước uống | Tồn ba loại, nhập/xuất, vỏ, nơi giữ, đơn đặt/nhận từng phần, lịch, báo cáo, kiểm kê, khóa kỳ |
| Báo cáo | Kho và thư theo tháng/quý/năm; lọc cá nhân/đơn vị, chuyển dạng xem, xuất đúng toàn bộ phạm vi |
| Danh mục | Cơ cấu phòng ban, nhân sự, người nhận, mặt hàng, đơn vị, nhóm và quy đổi |
| Cài đặt | Tài khoản, dữ liệu/nhập dữ liệu, lưu trữ, nhật ký, định mức cấp phát và thiết lập nước |
| Sổ tay | Chọn chủ đề, tìm kiếm, mở hướng dẫn và chuyển tới đúng chức năng |

Không đưa chức năng nhập dữ liệu trở lại các tab thường dùng. Chức năng này tiếp tục chỉ nằm tại Cài đặt.

## 8. Kiểm tra trước khi đưa bản sửa lên web

### 8.1. Tốc độ

- Đo lại cùng luồng, cùng điều kiện và cùng bộ dữ liệu trước/sau. Tách số của localhost và Vercel, không so hai môi trường như cùng một phép đo.
- Thử lần đầu, quay lại, bấm nhanh hai tab, Back/Forward, đổi bộ lọc, mở nhiều chi tiết và để trang nghỉ rồi dùng lại.
- Kiểm tra số yêu cầu khi tải trước: không tải cả loạt chi tiết phiếu, mọi tháng lịch hoặc xuất báo cáo khi chưa yêu cầu.
- Kiểm tra JavaScript thực sự được tải: tách phần nặng như đọc bảng tính, biểu mẫu ít dùng; không kéo mã vận hành database nhúng hoặc SDK lưu trữ không dùng vào gói trình duyệt.
- Ghi dung lượng dữ liệu, số lượt gọi và mức dùng dịch vụ sau thay đổi. Không chấp nhận nhanh hơn bằng cách nhân số yêu cầu nền không kiểm soát.

### 8.2. Màn hình

Kiểm tra theo cửa sổ ở zoom 100%: 1024×600, 1280×720, 1366×768, 1536×864, 1600×900, 1920×1080, 2560×1440 và màn hình rộng 3440×1440.

Thử thêm kéo hẹp cửa sổ, chia đôi màn hình, chiều cao thấp, sidebar thu/mở và không gian tương ứng Windows 125%/150%. Không tự thay cài đặt hiển thị của máy người dùng để vượt qua kiểm tra.

Nghiệm thu:

- Không có tràn ngang ngoài các vùng bảng/tab được thiết kế cuộn riêng.
- Thanh ngang vẫn đứng yên; các mục sidebar cuối như Cài đặt/Sổ tay vẫn truy cập được khi màn hình thấp.
- Mọi nút lưu, đóng, hủy, thêm dòng đều thấy hoặc tới được bằng cuộn nội bộ và bàn phím.
- Không mất dữ liệu nhập khi kéo cửa sổ, đổi sidebar hoặc đổi vị trí bộ chọn.
- Size và số lượng áo thẳng cột, rõ số âm/0/không có dữ liệu theo quy tắc hiện có.
- Logo không méo; nền dùng đúng ảnh; màu và kiểu nút nhất quán toàn hệ thống.
- Người dùng vẫn có thể chủ động phóng to bằng trình duyệt khi cần đọc; ứng dụng không vô hiệu hóa tính năng đó.

### 8.3. Đúng dữ liệu và bảo mật

1. Đối chiếu tồn hai kho, nước đầy/vỏ và báo cáo trước/sau sửa.
2. Hai tài khoản cùng mở một vật tư, cùng thử cấp vượt tổng tồn trên bộ thử: chỉ giao dịch hợp lệ được ghi, giao dịch còn lại nhận thông báo và giữ biểu mẫu.
3. Một người sửa chứng từ, người kia lưu từ phiên bản cũ: không được ghi đè âm thầm.
4. Sau một lần nhập/xuất, kiểm tra phiếu, tồn, thẻ kho, tổng quan, nhu cầu cấp phát và báo cáo liên quan cùng khớp.
5. Thử gửi lặp cùng mã yêu cầu và thử lại sau mất kết nối: không tạo chứng từ trùng hoặc trừ tồn hai lần.
6. Đăng xuất rồi đổi người: bộ nhớ người cũ không xuất hiện. Tài khoản ngừng hoạt động không được tiếp tục đọc/ghi qua dữ liệu đệm.
7. Thử nhật ký, tệp riêng tư và các API khi chưa đăng nhập. Giữ chính sách quyền tại cơ sở dữ liệu.
8. Không thay các quy tắc còn chờ xác minh: định mức ngoại lệ và mốc chu kỳ hai năm vẫn giữ như đã thống nhất.

## 9. Thứ tự ưu tiên và cách bàn giao

| Đợt | Công việc | Điều kiện hoàn tất |
|---|---|---|
| 1 — Gỡ chậm chung | Đo ban đầu; vùng sin1; khởi tạo khung gọn; đường chờ xác thực; ảnh nền nhẹ | Có số đo trước/sau và vùng triển khai đã kiểm chứng |
| 2 — Dữ liệu và chuyển tab | Tách gói đọc; bộ nhớ phiên; cập nhật đúng phạm vi; tải trước có chọn lọc; phần chờ theo trang | Chuyển tab/lưu phổ biến đạt mục tiêu đã hiệu chỉnh; không tăng truy vấn thừa |
| 3 — Tự căn chỉnh | Khung, sidebar, thanh ngang, bảng, biểu mẫu, lịch và bộ chọn theo vùng chứa | Ma trận màn hình đạt ở zoom 100%; không mất trường/nút/dữ liệu nhập |
| 4 — Kiểm tra xuyên suốt | Hai người dùng; chống trùng; tồn/báo cáo; hạn mức và khả năng quay lại bản trước | Có bằng chứng đúng nghiệp vụ, so sánh tốc độ và các giới hạn còn lại |

Làm theo từng đợt nhỏ để biết thay đổi nào mang lại lợi ích và có thể quay lại khi cần. Chưa chốt số ngày thực hiện trước khi có phép đo ban đầu; không cam kết một tỷ lệ tăng tốc cho toàn hệ thống từ việc chỉ đọc mã.

Trước đợt có thay đổi cơ sở dữ liệu, tạo bản sao kiểm chứng được và chuẩn bị cách khôi phục. Không chạy reset/seed hoặc ghi dữ liệu thử lên kho thật. Mọi thay đổi cấu trúc dùng bản cập nhật mới, không sửa lịch sử đã áp dụng.

Sao lưu tự động cloud đang là đầu việc riêng chưa hoàn tất. Tối ưu tốc độ không được coi là đã giải quyết phần sao lưu đó; cần bản sao trước khi triển khai thay đổi dữ liệu và kế hoạch vận hành riêng như đã ghi nhận.

Hồ sơ bàn giao bản sửa gồm: mã nguồn, bản cập nhật dữ liệu nếu có, bảng tốc độ trước/sau, bảng màn hình đã thử, kết quả kiểm tra hai người dùng, mức sử dụng dịch vụ và hướng dẫn quay lại bản trước.

## 10. Các tệp dự kiến tác động khi triển khai

| Nhóm | Vị trí chính |
|---|---|
| Vùng chạy và cấu hình | Cấu hình Vercel của dự án, có thể bổ sung `vercel.json`; `next.config.ts` chỉ đổi khi có bằng chứng cần thiết |
| Khởi tạo và xác thực | `app/(app)/layout.tsx`, `lib/server.ts`, `proxy.ts` |
| Đọc/ghi và cập nhật | `lib/actions.ts`, `app/api/read/route.ts`, `components/ui.tsx`, các bản cập nhật mới trong `supabase/migrations` |
| Bộ nhớ phiên | Provider/khóa dữ liệu theo người dùng, các điểm đọc ở từng module; dùng thư viện đã cài |
| Điều hướng | `components/shell.tsx`, `components/page.tsx`, các thành phần tab, phần chờ tại từng nhóm trang |
| Bố cục | `app/shell.css`, `app/globals.css`, CSS nước, lịch, cài đặt, cấp phát và sổ tay |
| Biểu mẫu/bảng | Thành phần vật tư, nước, bộ chọn và cửa sổ nhập; các trang báo cáo/danh mục |
| Tài nguyên | Bản web nhẹ của nền đăng nhập và cách chọn kích thước phù hợp; giữ ảnh nguồn |
| Kiểm chứng | Kiểm tra nghiệp vụ hiện có, bổ sung kiểm tra bộ nhớ và làm mới hai người, kiểm tra kích thước màn hình và đo tốc độ |

## 11. Căn cứ

- Mã nguồn hiện tại được rà tại commit `0721531`, cùng cấu hình Functions đọc trực tiếp trên Vercel ngày 26/11/2026. Lượt này không đổi cấu hình hoặc triển khai ứng dụng.
- [Vercel — cấu hình vùng Functions](https://vercel.com/docs/functions/configuring-functions/region): vùng nên gần dữ liệu; gói Hobby dùng một vùng.
- [Next.js — chuyển trang](https://nextjs.org/docs/app/getting-started/linking-and-navigating): phần chờ, tải trước và hiển thị nội dung dần.
- [Next.js — kiểm soát tải trước](https://nextjs.org/docs/app/guides/prefetching): tránh tải quá nhiều liên kết hoặc phát sinh nghiệp vụ khi tải trước.
- Tài liệu của đúng bản Next.js đã cài, trong `node_modules/next/dist/docs/`, đặc biệt phần chuyển trang, TanStack Query và `revalidatePath`.
- Skill `ui-ux-pro-max`: hướng dẫn bố cục co giãn, bảng cuộn trong khối và giữ nội dung khi đổi độ rộng. Quy tắc nhận diện và phạm vi web của người dùng được ưu tiên.
