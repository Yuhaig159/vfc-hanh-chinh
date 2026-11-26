# Kế hoạch xây dựng web app quản lý kho và thư gửi VFC

Ngày lập: 25/11/2026 (v1.0) · Cập nhật: 25/11/2026 (v2.0)  
Phiên bản kế hoạch: 2.0  
Trạng thái: Kế hoạch triển khai; chưa phải xác nhận ứng dụng đã được xây dựng hoặc kiểm thử.  
Thư mục dự án: `D:\1. Gia Huy\2. Cá nhân\Project\Web app kho và văn thư`

## Điểm cải tiến của phiên bản 2.0

Phần A (chương 1–22) giữ toàn bộ yêu cầu của v1.0, được làm rõ ở một số chỗ; **Phần B (chương 23–36) là mới**.

| Nhóm | Nội dung bổ sung |
|---|---|
| Kiến trúc | 16 quyết định kiến trúc (ch. 23): RLS-first, nghiệp vụ trong hàm PostgreSQL, không dùng service role trong luồng yêu cầu, idempotency, sổ kho chỉ thêm |
| Frontend | Cấu trúc thư mục, bản đồ route, design token VFC, thư viện thành phần, quản lý biểu mẫu/trạng thái, phím tắt, hành vi bảng, định dạng vi-VN, tiếp cận WCAG 2.2, hiệu năng (ch. 24) |
| Màn hình | 30+ màn hình/báo cáo có trường, cột, hành động, ma trận sửa theo trạng thái (ch. 25) |
| Backend | Luồng yêu cầu, xác thực, danh mục RPC, mã lỗi, idempotency, khóa lạc quan, tải tệp, tác vụ bảo trì, biến môi trường (ch. 26) |
| Cơ sở dữ liệu | DDL chi tiết, chỉ mục, trigger, RLS, view (ch. 27) |
| Thuật toán kho | Ghi nhận, kiểm tra tồn theo lịch sử khi ghi lùi ngày, nhận lại, đảo, kiểm kê, khóa/mở kỳ, 9 bất biến (ch. 28) |
| Báo cáo & Excel | Truy vấn mẫu, xuất nhất quán một mốc, quy trình nhập/xuất chi tiết, nhập bảng kê cước (ch. 29–30) |
| Chức năng mới | In phiếu, tìm toàn cục, việc cần làm, nhân bản thư, nhập vận đơn hàng loạt, bảng kê cước, bộ lọc đã lưu, mức dùng vật tư, hợp nhất danh bạ, kiểm tra toàn vẹn (ch. 31) |
| Quy trình & vận hành | CI, kiểm thử theo tầng, định nghĩa “xong”, môi trường, sao lưu, quản lý thành viên, dữ liệu cá nhân, lưu ý gói cloud (ch. 32–33) |
| Quản trị | Sổ rủi ro, 13 quyết định cần xác nhận kèm mặc định, ma trận truy vết, 30 ca kiểm thử mới (ch. 34–35) |

Các điều chỉnh đối với v1.0: đường dẫn dự án nên là ASCII (ADR-16); thêm chặng 0 chuẩn bị môi trường; làm rõ cách nhận lại hàng không dùng được và “cấp ròng” (D-03); làm rõ cách thể hiện phiếu đảo trong báo cáo (D-11); bổ sung quy tắc nghi trùng mềm khi chưa có vận đơn; bổ sung ma trận được sửa theo trạng thái thư.

Tài liệu tổng hợp yêu cầu đã trao đổi và đề xuất cách triển khai. Các quy tắc được đánh dấu là “đề xuất” là phương án làm việc ban đầu, có thể điều chỉnh khi đối chiếu dữ liệu và cách vận hành thực tế. Không cần dừng từng công việc để hỏi lại những yêu cầu đã chốt.

## Mục lục

1. [Mục tiêu và phạm vi](#1-mục-tiêu-và-phạm-vi)
2. [Cách sử dụng các skill](#2-cách-sử-dụng-các-skill)
3. [Quy chuẩn thương hiệu VFC](#3-quy-chuẩn-thương-hiệu-vfc)
4. [Quy chuẩn giao diện và trải nghiệm](#4-quy-chuẩn-giao-diện-và-trải-nghiệm)
5. [Cấu trúc màn hình](#5-cấu-trúc-màn-hình)
6. [Nghiệp vụ thư gửi](#6-nghiệp-vụ-thư-gửi)
7. [Danh bạ và tự điền thông tin](#7-danh-bạ-và-tự-điền-thông-tin)
8. [Nghiệp vụ kho](#8-nghiệp-vụ-kho)
9. [Báo cáo và công thức tính](#9-báo-cáo-và-công-thức-tính)
10. [Nhập và xuất Excel](#10-nhập-và-xuất-excel)
11. [Kiến trúc và công nghệ](#11-kiến-trúc-và-công-nghệ)
12. [Thiết kế dữ liệu](#12-thiết-kế-dữ-liệu)
13. [Bảo mật và bảo vệ dữ liệu](#13-bảo-mật-và-bảo-vệ-dữ-liệu)
14. [Chống trùng và xử lý thao tác đồng thời](#14-chống-trùng-và-xử-lý-thao-tác-đồng-thời)
15. [Hiệu năng và độ ổn định](#15-hiệu-năng-và-độ-ổn-định)
16. [Môi trường localhost và dữ liệu mẫu](#16-môi-trường-localhost-và-dữ-liệu-mẫu)
17. [Kế hoạch kiểm thử](#17-kế-hoạch-kiểm-thử)
18. [Lộ trình triển khai](#18-lộ-trình-triển-khai)
19. [Điều kiện nghiệm thu](#19-điều-kiện-nghiệm-thu)
20. [Bàn giao và vận hành](#20-bàn-giao-và-vận-hành)
21. [Các giả định và điểm cần đối chiếu](#21-các-giả-định-và-điểm-cần-đối-chiếu)
22. [Thứ tự bắt đầu build](#22-thứ-tự-bắt-đầu-build)

**Phần B — Đặc tả kỹ thuật chi tiết (v2.0)**

23. [Quyết định kiến trúc (ADR rút gọn)](#23-quyết-định-kiến-trúc-adr-rút-gọn)
24. [Frontend chi tiết](#24-frontend-chi-tiết)
25. [Đặc tả từng màn hình](#25-đặc-tả-từng-màn-hình)
26. [Backend chi tiết](#26-backend-chi-tiết)
27. [Lược đồ cơ sở dữ liệu chi tiết](#27-lược-đồ-cơ-sở-dữ-liệu-chi-tiết)
28. [Thuật toán kho chi tiết](#28-thuật-toán-kho-chi-tiết)
29. [Báo cáo, tổng quan và xuất dữ liệu: thiết kế truy vấn](#29-báo-cáo-tổng-quan-và-xuất-dữ-liệu-thiết-kế-truy-vấn)
30. [Nhập Excel và xuất Excel: quy trình chi tiết](#30-nhập-excel-và-xuất-excel-quy-trình-chi-tiết)
31. [Chức năng bổ sung và phân ưu tiên](#31-chức-năng-bổ-sung-và-phân-ưu-tiên)
32. [Quy trình phát triển, kiểm thử và chất lượng mã](#32-quy-trình-phát-triển-kiểm-thử-và-chất-lượng-mã)
33. [Vận hành, quan sát và bảo vệ dữ liệu](#33-vận-hành-quan-sát-và-bảo-vệ-dữ-liệu)
34. [Rủi ro và quyết định cần xác nhận](#34-rủi-ro-và-quyết-định-cần-xác-nhận)
35. [Ma trận truy vết và bổ sung kiểm thử](#35-ma-trận-truy-vết-và-bổ-sung-kiểm-thử)
36. [Tài liệu tham khảo](#36-tài-liệu-tham-khảo)

## 1. Mục tiêu và phạm vi

### 1.1. Mục tiêu sử dụng

Ứng dụng phục vụ hai nhóm công việc hằng ngày:

- Ghi nhận thư, tài liệu và hàng hóa gửi từ nội bộ qua Vietnam Post; theo dõi người gửi, nơi nhận, vận đơn, hóa đơn và cước gửi.
- Quản lý vật tư trong kho; biết đã nhập gì, cấp loại nào, cấp cho ai, bao nhiêu và vào thời điểm nào; xem được nhập, xuất, tồn theo tháng, quý và năm.

Người sử dụng phải tìm và nhập được thông tin ngay trên màn hình làm việc, hạn chế mở nhiều tệp hoặc dò lại danh sách cũ. Báo cáo phải truy ngược được về từng thư hoặc phiếu kho tạo ra số liệu.

### 1.2. Các yêu cầu đã chốt

| Nội dung | Phạm vi thực hiện |
|---|---|
| Nền tảng ưu tiên | Web dùng trên máy tính, thao tác bằng bàn phím và chuột |
| Điện thoại | Chỉ thiết kế và triển khai khi người dùng yêu cầu sau này |
| Số người dùng | Hai tài khoản cá nhân: người xây dựng và một người sử dụng chính |
| Phân quyền nghiệp vụ | Không xây cấp quản lý, vai trò hay luồng duyệt nhiều cấp |
| Bảo mật | Có đăng nhập, giới hạn tài khoản được truy cập, bảo vệ dữ liệu và ghi lịch sử thao tác |
| Cơ sở dữ liệu | Supabase |
| Nền tảng triển khai web sau này | Vercel |
| Giai đoạn phát triển đầu tiên | Chạy ứng dụng và các dịch vụ dữ liệu trên localhost |
| Dữ liệu giai đoạn đầu | Hoàn toàn là dữ liệu mẫu |
| Dữ liệu kho thật | Người dùng cung cấp sau khi ứng dụng đã được xây dựng và kiểm thử |
| Nhận diện | Theo tài sản thương hiệu VFC đã cung cấp; không tự thêm bảng màu khác |
| Ngôn ngữ giao diện | Tiếng Việt rõ nghĩa, tự nhiên, nhất quán |

### 1.3. Kết quả phải nhận được

Đối với thư gửi, ứng dụng phải trả lời được:

- Trong năm đã gửi bao nhiêu thư hoặc bưu gửi?
- Mỗi tháng và cả năm đã phát sinh bao nhiêu tiền cước?
- Một người đã gửi bao nhiêu thư trong năm?
- Một phòng ban đã gửi bao nhiêu thư, chiếm bao nhiêu phần trăm số thư của công ty?
- Thư nào chưa có mã vận đơn, chưa biết cước hoặc chưa được gắn hóa đơn?
- Một vận đơn gửi cho ai, ở đâu, do ai gửi và thuộc phòng ban nào?

Đối với kho, ứng dụng phải trả lời được:

- Đã cấp vật tư cho ai và thuộc phòng ban nào?
- Cấp loại gì, số lượng bao nhiêu, vào ngày giờ nào?
- Một người hoặc phòng ban đã nhận tổng cộng bao nhiêu của từng loại?
- Trong một kỳ đã nhập, xuất, nhận lại và điều chỉnh bao nhiêu?
- Tồn đầu kỳ, tồn cuối kỳ và tồn hiện tại của từng mặt hàng là bao nhiêu?
- Số tồn chênh lệch sau kiểm kê đã được xử lý bằng phiếu nào?

### 1.4. Phạm vi chưa triển khai ở giai đoạn đầu

- Giao diện riêng cho điện thoại, ứng dụng iOS/Android hoặc PWA có chế độ làm việc ngoại tuyến.
- Hệ thống vai trò, phòng ban được cấp quyền riêng hoặc duyệt phiếu nhiều cấp.
- Tự động lấy trạng thái giao hàng, tạo vận đơn, mua nhãn hoặc tính cước từ Vietnam Post khi chưa có tài liệu và quyền sử dụng API phù hợp.
- Hệ thống kế toán, hạch toán thuế hoặc định giá tồn kho theo phương pháp kế toán.
- Quản lý nhiều kho, vị trí kệ, số sê-ri, lô và hạn sử dụng khi dữ liệu thực tế chưa yêu cầu.
- AI tự đọc hóa đơn, tự suy đoán nội dung bưu gửi hoặc tự hợp nhất danh bạ.
- Nhắn tin, gửi email hay thông báo ra bên ngoài ứng dụng.

Những phần này không phải điều kiện để bản web đầu tiên hoạt động đúng. Cấu trúc dữ liệu cần đủ rõ để bổ sung sau mà không làm sai lịch sử đã ghi nhận.

## 2. Cách sử dụng các skill

### 2.1. Skill dùng cho thiết kế và nội dung

| Skill | Công việc áp dụng | Kết quả cần có |
|---|---|---|
| `ui-ux-pro-max` | Cấu trúc màn hình, bảng dữ liệu, nhập liệu, tìm kiếm, điều hướng, khả năng tiếp cận | Bộ quy tắc dùng chung cho các màn hình |
| `frontend-design` | Tổ chức bố cục và cách thể hiện nhận diện VFC | Giao diện có chủ đích, gọn, phù hợp công việc nội bộ |
| `humanizer-vi` | Biên tập nhãn, hướng dẫn, thông báo và nội dung trống | Tiếng Việt tự nhiên, nói đúng việc người dùng cần làm |

Các gợi ý màu mặc định trong skill phải nhường cho yêu cầu thương hiệu VFC. Các hướng dẫn ưu tiên điện thoại trong skill cũng phải điều chỉnh theo phạm vi đã chốt là web máy tính trước.

### 2.2. Skill dùng khi triển khai và kiểm thử

- Khi bắt đầu xây website, đọc skill `sites:sites` để xác định quy trình phù hợp với dự án mã nguồn chạy local và hướng triển khai đã chọn. Việc đọc skill không làm thay đổi yêu cầu Supabase, Vercel hoặc phạm vi localhost.
- Khi đến giai đoạn kiểm thử, dùng `web-app-qa` để kiểm tra độc lập và lập báo cáo có bằng chứng. Skill này chỉ kiểm thử và báo cáo; sửa lỗi là công việc triển khai riêng.
- Chỉ dùng skill bảng tính khi cần tạo hoặc kiểm tra tệp Excel thực tế. Việc hỗ trợ nhập/xuất Excel trong ứng dụng vẫn được lập trình thành chức năng của app.
- Không dùng công cụ sinh ảnh để vẽ lại logo công ty hoặc thay nền đăng nhập đã được chỉ định.

### 2.3. Quy tắc viết nội dung giao diện

Nhãn giao diện gọi tên công việc, không lộ tên biến, tên hàm, tên bảng dữ liệu hoặc mã lỗi nội bộ. Tài liệu kỹ thuật vẫn giữ những thuật ngữ cần thiết và giải thích mục đích sử dụng.

| Tránh hiển thị | Nội dung dùng trên giao diện |
|---|---|
| Submit | Lưu thư / Ghi nhận phiếu |
| Create shipment | Thêm thư gửi |
| Recipient entity | Người nhận |
| Inventory transaction | Phiếu nhập / Phiếu cấp phát |
| Mutation failed | Chưa lưu được. Thông tin bạn đã nhập vẫn được giữ lại. |
| Unique constraint violation | Mã vận đơn này đã có trong danh sách. |
| Insufficient stock | Chỉ còn 8 ram giấy A4; bạn đang cấp 10 ram. |
| Stale version | Thông tin này vừa được cập nhật ở nơi khác. Hãy xem bản mới trước khi lưu. |

Không đổi mọi thuật ngữ chuyên môn thành cách gọi mơ hồ. Những từ như “mã vận đơn”, “báo phát”, “tồn đầu kỳ” hoặc “đối chiếu hóa đơn” vẫn dùng vì đúng nghiệp vụ.

## 3. Quy chuẩn thương hiệu VFC

### 3.1. Tài sản đã được cung cấp

| Tài sản | Tệp nguồn | Cách sử dụng |
|---|---|---|
| Logo VFC | `C:\Users\Huy.TranGia\Pictures\Logo-VFC-Final-encode-sans-02-1536x1108.png` | Đăng nhập, khu vực nhận diện ứng dụng và các vị trí phù hợp |
| Nền đăng nhập | `C:\WallpaperVFC\wallpaperVFC04.png` | Nền màn hình đăng nhập trên máy tính |

Khi triển khai, sao chép bản dùng cho web vào thư mục tài sản của dự án và giữ nguyên tệp nguồn. Trang web không tham chiếu trực tiếp đường dẫn cá nhân trên ổ C.

### 3.2. Màu sử dụng

Các mã dưới đây được lấy từ ảnh đã cung cấp, chưa được coi là mã chính thức trích từ cẩm nang thương hiệu đầy đủ.

| Vai trò | Mã màu | Ghi chú |
|---|---|---|
| Xanh VFC cho thành phần giao diện | `#14695C` | Lấy từ logo |
| Vàng VFC cho điểm nhấn | `#FCAF17` | Lấy từ logo |
| Trắng | `#FFFFFF` | Nền làm việc, nền ô nhập, chữ trên nút xanh |
| Xanh có sẵn trong hình nền | `#006B5B` | Giữ nguyên trong ảnh nền |
| Vàng có sẵn trong hình nền | `#FBAE17` | Giữ nguyên trong ảnh nền |

Không tự thêm xanh dương, tím, đỏ, cam hoặc bảng màu xám có sắc khác vào thành phần giao diện. Các trạng thái mặc định của thư viện phải được thay bằng quy chuẩn VFC, kể cả thông báo lỗi và biểu đồ.

Đề xuất dùng các lớp xanh VFC có độ đậm hoặc độ trong suốt khác nhau trên nền trắng để tạo đường viền, nền được chọn và trạng thái tương tác. Đây là biến thể của màu thương hiệu, không phải một hệ màu mới; phải kiểm tra độ tương phản của màu hiển thị cuối cùng. Chữ nội dung chính vẫn dùng xanh đủ đậm, không giảm độ rõ chỉ để giao diện trông nhẹ hơn.

Nếu có cẩm nang thương hiệu chính thức sau này, đối chiếu lại mã màu và khoảng trống logo trước khi thay các giá trị dùng chung.

### 3.3. Quy tắc dùng logo

- Giữ nguyên tỉ lệ, màu sắc, biểu tượng và nội dung trong logo.
- Có thể thay kích thước theo nơi đặt; không khóa một kích thước duy nhất cho mọi màn hình.
- Không kéo giãn chiều ngang/dọc độc lập, không thêm viền, bóng hoặc hiệu ứng đổi màu.
- Dùng cách hiển thị vừa khung và chừa khoảng thở; tránh làm khẩu hiệu quá nhỏ đến mức không đọc được.
- Logo nguồn có phần trong suốt khá rộng. Khi đặt vào giao diện phải tính theo vùng hình thực tế để tránh logo trông bé dù khung ảnh lớn.
- Nếu cần bản logo gọn cho thanh điều hướng hoặc biểu tượng tab trình duyệt, ưu tiên xin hoặc dùng biến thể chính thức. Không tự vẽ lại biểu tượng.
- Không cắt bỏ khẩu hiệu và coi đó là biến thể logo chính thức khi chưa có tài sản phù hợp.

### 3.4. Màn hình đăng nhập

Trên màn hình máy tính:

- Dùng ảnh thứ hai làm nền, giữ bố cục nhận diện và hình bàn tay/cây ở phía phải.
- Đặt khối đăng nhập nền trắng ở vùng trái vốn ít chi tiết.
- Không đặt ô nhập hoặc nút đè lên logo và khẩu hiệu có sẵn trong nền.
- Khối đăng nhập gồm tên ứng dụng, email, mật khẩu, nút hiện/ẩn mật khẩu, đăng nhập và cách khôi phục mật khẩu.
- Không có nút đăng ký tài khoản công khai.
- Ở độ rộng laptop hẹp hơn, điều chỉnh vị trí/khung nhìn của nền và kích thước khối đăng nhập; không bóp méo ảnh.
- Cấu hình ảnh phù hợp cho web, giữ bản nguồn nguyên vẹn. Nếu tạo bản nén, kiểm tra lại bằng mắt trước khi dùng.

Tên làm việc đề xuất trên giao diện: **Kho và thư gửi**. Tên này có thể đổi sau mà không ảnh hưởng dữ liệu.

### 3.5. Nút bấm và trạng thái

| Loại thao tác | Hình thức | Ví dụ |
|---|---|---|
| Thao tác chính | Nền xanh VFC, chữ trắng | Đăng nhập, Lưu thư, Ghi nhận phiếu |
| Thao tác phụ | Nền trắng, viền và chữ xanh | Xuất Excel, Lưu nháp |
| Thao tác nhẹ | Chữ xanh, có dấu hiệu tương tác rõ | Xem chi tiết, Đóng |
| Thao tác làm mất hiệu lực | Nhãn rõ việc, vị trí tách khỏi nút lưu, xác nhận tác động | Hủy thư, Đảo phiếu |
| Đang xử lý | Giữ kích thước nút, có chỉ báo và lời phù hợp | Đang lưu… |
| Chưa đủ điều kiện | Thể hiện không thể bấm, có lý do khi cần | Chưa thể ghi nhận do thiếu người nhận |

Không có một màu nút bắt buộc áp dụng cho toàn thế giới. Tiêu chuẩn cần theo là ý nghĩa thao tác nhất quán, độ tương phản, khả năng dùng bàn phím, vùng bấm và phản hồi rõ ràng.

### 3.6. Độ tương phản và nhận biết trạng thái

Kết quả kiểm tra màu tham khảo:

| Cặp màu | Tỉ lệ gần đúng | Cách dùng |
|---|---|---|
| Xanh logo và trắng | 6,55:1 | Phù hợp cho chữ thông thường |
| Xanh nền ảnh và trắng | 6,45:1 | Phù hợp cho chữ thông thường |
| Xanh logo và vàng logo | 3,52:1 | Không dùng cho chữ nhỏ thông thường |
| Trắng và vàng logo | 1,86:1 | Tránh dùng chữ trắng trên nền vàng |

Mục tiêu cho chữ thường là tối thiểu 4,5:1; chữ lớn có ngưỡng 3:1 theo hướng dẫn [WCAG về độ tương phản](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html).

Lỗi, cảnh báo và thành công phải có chữ hoặc biểu tượng kèm theo. Không để người dùng phải dựa riêng vào màu để hiểu trạng thái, phù hợp [WCAG về sử dụng màu](https://www.w3.org/WAI/WCAG22/Understanding/use-of-color.html).

## 4. Quy chuẩn giao diện và trải nghiệm

### 4.1. Hướng bố cục

Ứng dụng là nơi làm việc với dữ liệu. Bảng danh sách, bộ lọc và biểu mẫu được ưu tiên diện tích. Không dùng bố cục quảng cáo, hiệu ứng trang trí lớn hoặc chia mọi thông tin thành nhiều thẻ giống nhau.

Khung làm việc đề xuất:

```text
┌──────────────────────────────────────────────────────────────────────┐
│ Nhận diện VFC        Kho và thư gửi                    Tài khoản      │
├───────────────┬──────────────────────────────────────────────────────┤
│ Tổng quan     │ Tên màn hình                         Thao tác chính  │
│ Thư gửi       │ Bộ lọc / tìm kiếm / khoảng thời gian                 │
│ Kho           │                                                      │
│ Báo cáo       │ Bảng dữ liệu hoặc biểu mẫu                           │
│ Danh mục      │                                                      │
│               │ Tổng số dòng / tổng tiền / phân trang                │
└───────────────┴──────────────────────────────────────────────────────┘
```

Thanh điều hướng giữ ổn định giữa các trang. Vị trí thao tác chính nhất quán, không đổi tên cùng một chức năng giữa các màn hình.

### 4.2. Màn hình máy tính cần kiểm tra

Đề xuất kiểm tra trên các vùng hiển thị 1366×768, 1440×900 và 1920×1080. Đây là các kích thước thử nghiệm, không phải kích thước cố định của giao diện.

- Trang không bị tràn ngang ngoài ý muốn.
- Bảng nhiều cột được phép cuộn ngang trong vùng bảng, có cột nhận diện giữ lại khi cần.
- Khối nhập dài được chia nhóm, không bắt người dùng kéo qua một trang hỗn độn.
- Khi phóng to trình duyệt, nội dung và nút vẫn đọc được và tiếp cận được.
- Không xây điều hướng hay biểu mẫu chuyên biệt cho điện thoại trong giai đoạn này.

### 4.3. Chữ, khoảng cách và biểu tượng

- Đề xuất một họ chữ hỗ trợ đầy đủ tiếng Việt, ưu tiên Encode Sans nếu phù hợp sau khi kiểm tra giấy phép và hiển thị; không suy rằng tên tệp logo đã xác nhận phông chữ bắt buộc cho cả ứng dụng.
- Cỡ chữ nội dung thường 16 px; bảng có thể 14 px khi vẫn đọc rõ. Tránh giảm chữ để nhét thêm cột.
- Tiêu đề, nhãn và nội dung dùng một hệ cỡ/độ đậm thống nhất.
- Khoảng cách dùng các mức lặp lại, ví dụ 4, 8, 12, 16, 24 và 32 px.
- Nút và ô nhập chính cao khoảng 40–44 px; hàng bảng khoảng 44–48 px tùy nội dung.
- Một bộ biểu tượng nét thống nhất. Nút chỉ có biểu tượng phải có tên đọc được bằng công nghệ hỗ trợ và chú giải khi phù hợp.
- Không dùng emoji để thay biểu tượng chức năng.
- Chuyển động chỉ phục vụ phản hồi mở, đóng hoặc lưu; tôn trọng cài đặt giảm chuyển động.

### 4.4. Biểu mẫu

- Mỗi trường có nhãn luôn nhìn thấy; không dùng chữ gợi ý trong ô làm nhãn duy nhất.
- Trường bắt buộc có dấu hiệu và lời giải thích nhất quán.
- Lỗi hiện gần trường sai, đồng thời có tóm tắt khi biểu mẫu dài.
- Khi gửi biểu mẫu sai, đưa con trỏ đến lỗi đầu tiên mà không xóa các dữ liệu còn lại.
- Số tiền căn và định dạng rõ; số điện thoại, vận đơn được nhập như chuỗi để giữ số 0 đầu.
- Có trạng thái đang tải danh sách gợi ý, không có kết quả và lỗi tải.
- Cảnh báo khi rời màn hình đang có thay đổi chưa lưu.
- Không tự ghi dữ liệu cá nhân nhạy cảm vào bộ nhớ trình duyệt chỉ để giữ nháp. Nếu cần lưu nháp bền vững, lưu vào cơ sở dữ liệu sau thao tác có chủ đích.

### 4.5. Thao tác bàn phím

- Tab đi theo thứ tự công việc: người gửi → phòng ban → người nhận → thông tin gửi → cước → lưu.
- Danh sách gợi ý dùng được bằng phím mũi tên, Enter và Escape.
- Cửa sổ xác nhận quản lý tiêu điểm; đóng xong trả về đúng nút đã mở.
- Nút và liên kết có đường viền tiêu điểm dễ thấy bằng màu thương hiệu.
- Không gán Enter toàn trang thành “Ghi nhận phiếu” vì dễ lưu nhầm khi đang chọn danh bạ.
- Nếu bổ sung phím tắt lưu, phải hiển thị cách dùng và kiểm tra xung đột với trình duyệt.

### 4.6. Các trạng thái bắt buộc

Mỗi màn hình có đủ trường hợp: đang tải, có dữ liệu, chưa có dữ liệu, không tìm thấy theo bộ lọc, lỗi tải, đang lưu, lưu thành công, lưu thất bại và mất phiên đăng nhập.

Ví dụ nội dung:

- “Chưa có thư gửi trong tháng này.”
- “Không tìm thấy kết quả. Thử đổi mã vận đơn hoặc khoảng ngày.”
- “Chưa tải được danh sách. Thử lại.”
- “Đã lưu thư gửi.”
- “Phiếu đã được ghi nhận trước đó. Đang mở phiếu đã lưu.”

Thông báo có dữ liệu chi tiết trong app; mã kỹ thuật dùng để tra nhật ký, không hiện thẳng thông báo từ cơ sở dữ liệu.

## 5. Cấu trúc màn hình

### 5.1. Tổng quan

Hiển thị các thông tin phục vụ công việc trong kỳ đang chọn:

- Số bưu gửi đã ghi nhận và số thư còn nháp.
- Cước đã xác nhận; phần cước tạm tính và số thư chưa biết cước được ghi riêng.
- Thư đã gửi còn thiếu vận đơn hoặc hóa đơn.
- Vật tư dưới mức tồn tối thiểu đã thiết lập.
- Các phiếu gần đây và công việc còn cần hoàn thiện.

Nhấn vào số tổng hợp phải mở đúng danh sách đã lọc. Không tạo biểu đồ nếu một con số và đường dẫn vào danh sách đã trả lời đủ câu hỏi.

### 5.2. Thư gửi

Gồm danh sách, thêm mới, chi tiết/chỉnh sửa, hóa đơn và đối chiếu. Các bộ lọc chính: thời gian, người gửi, phòng ban, người nhận/công ty, mã vận đơn, trạng thái, loại bưu gửi, dịch vụ và tình trạng cước/hóa đơn.

Cột mặc định đề xuất: ngày gửi, người gửi, phòng ban, công ty/người nhận, mã vận đơn, cước, hóa đơn và trạng thái. Địa chỉ dài, khai báo hàng hóa và lịch sử xem trong chi tiết để bảng không quá rộng.

### 5.3. Kho

Gồm:

- Tồn kho hiện tại.
- Phiếu nhập.
- Phiếu cấp phát.
- Phiếu nhận lại.
- Kiểm kê và điều chỉnh.
- Lịch sử biến động của từng mặt hàng.
- Khóa kỳ kho.

Trang tồn kho có thể tìm theo mã/tên/nhóm vật tư, xem tồn, đơn vị tính, mức tối thiểu và mở lịch sử.

### 5.4. Báo cáo

Chia thành nhóm Thư gửi và Kho. Bộ lọc chung gồm kỳ, tháng/quý/năm hoặc khoảng ngày. Bộ lọc riêng chỉ xuất hiện khi báo cáo cần.

Mỗi báo cáo có bảng chi tiết, tổng hợp, giải thích ngắn về cách tính, thời điểm lấy dữ liệu và nút xuất Excel.

### 5.5. Danh mục và tài khoản

Danh mục gồm phòng ban, người gửi/người nhận vật tư, công ty nhận thư, người nhận thư, địa chỉ, mặt hàng, nhóm hàng và đơn vị tính.

Cài đặt tài khoản nằm trong menu tài khoản, gồm đổi mật khẩu, thiết lập bảo vệ đăng nhập và đăng xuất. Không xây màn hình ma trận phân quyền.

## 6. Nghiệp vụ thư gửi

### 6.1. Đơn vị ghi nhận

Một bản ghi thư gửi tương ứng một bưu gửi/vận đơn, có một bên nhận và một ngày gửi thực tế. Bưu gửi có thể chứa nhiều tài liệu nhưng vẫn tính một lượt gửi.

Nếu cùng một người nhận được gửi ba kiện có ba vận đơn, tạo ba bản ghi. Nếu sau này cần quản lý số lượng bì thư bên trong một vận đơn, đó là chỉ tiêu bổ sung, không được tự thay cách đếm hiện tại.

### 6.2. Các trường dữ liệu

| Nhóm | Trường | Điều kiện và cách xử lý |
|---|---|---|
| Nhận diện | Mã nội bộ | Hệ thống sinh; khác mã vận đơn của Vietnam Post |
| Người gửi | Người gửi | Chọn từ danh mục hoặc thêm tại chỗ; bắt buộc khi ghi nhận đã gửi |
| Người gửi | Phòng ban tại thời điểm gửi | Tự gợi ý theo người gửi, cho sửa theo thực tế; lưu vào lịch sử |
| Ngày gửi | Ngày gửi thực tế | Bắt buộc khi ghi nhận đã gửi; mặc định ngày hiện tại tại Việt Nam |
| Bên nhận | Tên công ty/đơn vị | Nhập được, dùng để tìm và tổng hợp |
| Bên nhận | Tên người nhận | Thông tin liên hệ cụ thể |
| Bên nhận | Số điện thoại | Giữ dạng chuỗi, hỗ trợ định dạng quốc tế |
| Bên nhận | Địa chỉ | Địa chỉ giao cụ thể; không buộc dò danh mục hành chính nếu không cần |
| Bên nhận | Quốc gia | Bắt buộc khi gửi nước ngoài; trong nước mặc định Việt Nam |
| Dịch vụ | Tốc độ gửi | Thường hoặc Hỏa tốc theo cách gọi nghiệp vụ đang dùng |
| Dịch vụ | Có báo phát | Bật/tắt riêng, kết hợp được với tốc độ gửi |
| Dịch vụ | Phạm vi gửi | Trong nước hoặc Nước ngoài |
| Bưu gửi | Loại | Thư từ hoặc Hàng hóa |
| Bưu gửi | Nội dung hàng hóa | Bắt buộc khi chọn Hàng hóa |
| Vận đơn | Mã vận đơn | Có thể bổ sung sau; phải duy nhất khi có giá trị |
| Cước | Số tiền | Số tiền cho bưu gửi, lưu bằng VND trong phạm vi đầu tiên |
| Cước | Tình trạng cước | Chưa có cước, Tạm tính, Đã xác nhận |
| Hóa đơn | Số hóa đơn và liên kết hóa đơn | Có thể bổ sung sau; một hóa đơn gắn được nhiều bưu gửi |
| Bổ sung | Ghi chú | Nội dung người dùng cần lưu thêm |
| Đính kèm | Tệp liên quan | Tệp vận đơn/hóa đơn khi cần; lưu riêng tư |
| Theo dõi | Trạng thái bản ghi | Nháp, Đã gửi, Đã hủy |
| Lịch sử | Người tạo, thời điểm tạo/sửa | Hệ thống ghi; khác với người gửi thư |

Đề xuất khi ghi nhận đã gửi: bắt buộc có người gửi, phòng ban, ngày gửi, địa chỉ, ít nhất tên công ty hoặc tên người nhận. Số điện thoại nên có; được để trống nếu thực tế không có và hiển thị cảnh báo nhẹ thay vì bịa số.

### 6.3. Tách các thuộc tính dịch vụ

Không gom “thường, hỏa tốc, báo phát, nước ngoài” thành một danh sách chỉ được chọn một giá trị. Một bưu gửi có thể vừa hỏa tốc, vừa báo phát, vừa gửi nước ngoài.

Tên gọi trong app phục vụ ghi nhận nội bộ. Không mặc định rằng chúng tương ứng chính xác với mọi gói dịch vụ đang được Vietnam Post cung cấp; chỉ ánh xạ sang mã dịch vụ chính thức khi có dữ liệu đối chiếu.

### 6.4. Trạng thái và điều kiện

| Trạng thái | Cách sử dụng | Tính vào báo cáo gửi |
|---|---|---|
| Nháp | Đang nhập, còn thiếu thông tin; chưa xác nhận gửi thực tế | Không |
| Đã gửi | Đã bàn giao gửi thực tế; còn có thể thiếu vận đơn hoặc cước đang chờ bổ sung | Có |
| Đã hủy | Bản ghi đã bị hủy, có lý do và người thực hiện | Không tính vào số bưu gửi hợp lệ |

Trạng thái “Đã gửi” trong app xác nhận công việc nội bộ. Không đồng nghĩa với “Đã phát thành công” của bưu điện.

- Ngày gửi thực tế không được nằm trong tương lai. Nếu có ngày dự kiến trong nháp, phải tách khỏi ngày gửi thực tế.
- Nháp có thể xóa nếu chưa tham gia nghiệp vụ; thao tác xóa vẫn được ghi lịch sử phù hợp.
- Bưu gửi đã ghi nhận không xóa cứng qua giao diện; dùng hủy hoặc sửa có lịch sử.
- Nếu khôi phục một bản ghi đã hủy, phải kiểm tra lại các điều kiện, ghi lý do và giữ lịch sử hủy.
- Chưa xây các trạng thái giao hàng tự động khi không có nguồn xác thực.

### 6.5. Luồng thêm thư gửi

1. Mở “Thêm thư gửi”.
2. Chọn người gửi; app điền phòng ban đang có trong danh mục.
3. Chọn bên nhận bằng vài ký tự tên, công ty hoặc số điện thoại.
4. App điền các thông tin liên hệ; người dùng sửa nếu lần gửi này khác.
5. Chọn ngày gửi, loại bưu gửi và các thuộc tính dịch vụ.
6. Nếu là hàng hóa, nhập nội dung bên trong.
7. Nhập vận đơn, cước và hóa đơn nếu đã có.
8. Chọn “Lưu nháp”, “Lưu thư” hoặc “Lưu và thêm tiếp”.
9. Máy chủ kiểm tra dữ liệu, mã trùng và quyền truy cập rồi mới lưu.
10. App hiển thị kết quả và mở đúng bản ghi đã lưu.

“Lưu và thêm tiếp” giữ lại các trường giúp nhập liên tiếp như người gửi, phòng ban và ngày gửi; xóa người nhận, vận đơn, cước và nội dung hàng hóa để tránh mang nhầm sang thư sau. Các trường được giữ phải thể hiện rõ trên màn hình.

### 6.6. Cước chưa có, tạm tính và đã xác nhận

- Chưa biết cước: lưu là chưa có giá trị, không thay bằng 0 đồng.
- Cước 0 đồng: là giá trị có ý nghĩa và phải được người dùng nhập/xác nhận.
- Tạm tính: có số tiền nhưng chưa đối chiếu cuối cùng.
- Đã xác nhận: số tiền dùng làm tổng chi phí đã xác nhận trong báo cáo.
- Chỉ cho nhập số tiền không âm. Khoản hoàn hoặc giảm cước được ghi thành điều chỉnh riêng, có lý do và liên kết bưu gửi.
- Khi thay đổi cước đã xác nhận, lưu giá trị trước/sau và người sửa.
- Không tự chuyển toàn bộ cước tạm tính sang xác nhận chỉ vì đã nhập số hóa đơn.

Đề xuất giai đoạn đầu ghi cước theo tổng tiền thực trả cho từng bưu gửi. Nếu cần tách tiền trước thuế, thuế và phụ phí, bổ sung rõ công thức đối chiếu trước khi dùng dữ liệu thật.

### 6.7. Hóa đơn

- Một hóa đơn có thể gồm nhiều vận đơn; số hóa đơn không phải khóa duy nhất của thư gửi.
- Thông tin hóa đơn gồm đơn vị phát hành, ký hiệu nếu có, số hóa đơn, ngày hóa đơn, tổng tiền chứng từ và tệp liên quan nếu có.
- Việc phát hiện hóa đơn trùng dựa trên bộ nhận diện phù hợp, không chỉ riêng số hóa đơn.
- Đề xuất một bưu gửi liên kết một hóa đơn cước chính trong giai đoạn đầu. Hóa đơn điều chỉnh/thay thế phải có liên kết và ghi chú riêng khi phát sinh.
- Màn hình đối chiếu liệt kê các vận đơn thuộc hóa đơn, tổng cước đã phân bổ, tổng tiền trên chứng từ và phần chênh lệch.
- Nếu chênh lệch, người dùng cần bổ sung/phân bổ cước hoặc ghi rõ nguyên nhân; app không tự chia đều nếu chưa có quy tắc.
- Không cộng tổng tiền hóa đơn vào tổng cước vận đơn thêm một lần nữa.

### 6.8. Sửa dữ liệu và giữ lịch sử

Khi một người chuyển phòng ban, báo cáo cũ vẫn ghi phòng ban tại lúc gửi. Khi bên nhận đổi địa chỉ, thư cũ vẫn giữ địa chỉ đã dùng.

Mỗi bản ghi lưu đồng thời liên kết danh mục và bản chụp thông tin tại thời điểm nghiệp vụ. Sửa danh mục chỉ ảnh hưởng gợi ý cho lần nhập sau. Sửa lịch sử thư là thao tác riêng, ghi rõ thay đổi và cập nhật báo cáo tương ứng.

### 6.9. Hủy thư và xử lý cước

- Hủy phải có lý do, người hủy và thời điểm hủy.
- Thư hủy không tính vào số lượng thư hợp lệ hoặc tỉ lệ phòng ban.
- Nếu đã phát sinh cước thật, không tự xóa chi phí chỉ vì hủy bản ghi. Ghi nhận phần cước phát sinh/hoàn lại và thể hiện riêng trong báo cáo.
- Trường hợp nhập trùng nhưng chưa có nghiệp vụ thật được đánh dấu nguyên nhân khác với bưu gửi đã phát sinh chi phí.
- Mã vận đơn của bản ghi đã hủy vẫn được bảo vệ khỏi sử dụng lại ngoài ý muốn. Nếu hủy do nhập sai mã, việc sửa/giải phóng mã cần được ghi lịch sử.

### 6.10. Phạm vi theo dõi Vietnam Post

Bản đầu quản lý sổ gửi và đối chiếu cước. Có thể lưu đường dẫn tra cứu chính thức nếu xác minh được cách dùng khi triển khai. Không lấy giao diện tra cứu công khai để cam kết tích hợp tự động.

Tích hợp sau này cần đối chiếu tối thiểu: tài liệu API, thông tin truy cập, dữ liệu trả về, hạn mức, mã trạng thái, cách xử lý lỗi và chi phí sử dụng. Đây là công việc riêng, không chặn bản quản lý nội bộ.

## 7. Danh bạ và tự điền thông tin

### 7.1. Tách danh mục theo đúng đối tượng

- Nhân sự nội bộ: họ tên, mã nhân sự nếu có, phòng ban hiện tại, tình trạng còn sử dụng.
- Phòng ban: mã viết tắt, tên đầy đủ, tình trạng còn sử dụng.
- Công ty/đơn vị nhận: tên, mã nhận diện nếu có, ghi chú.
- Người nhận thư: tên, điện thoại, công ty/đơn vị liên quan.
- Địa chỉ: một hoặc nhiều địa chỉ của cùng bên nhận; có thể chọn địa chỉ thường dùng.

Không dùng một bảng tên duy nhất để vừa làm người gửi, vừa làm công ty, vừa làm địa chỉ.

### 7.2. Cách gợi ý khi nhập

- Tìm không phân biệt hoa/thường và hỗ trợ tiếng Việt không dấu, ví dụ “nguyen” vẫn tìm được “Nguyễn”.
- Tìm được theo tên người, tên công ty, số điện thoại và mã nội bộ nếu có.
- Kết quả hiện đủ dấu hiệu để phân biệt người trùng tên: công ty, phòng ban, số điện thoại rút gọn hoặc địa chỉ.
- Ưu tiên mục dùng gần đây và thường dùng; thứ tự không được thay đổi bất ngờ khi đang chọn bằng bàn phím.
- Giới hạn số gợi ý ban đầu, có cách tìm tiếp; không tải toàn bộ danh bạ xuống trình duyệt chỉ để mở ô chọn.
- Có độ trễ tìm kiếm ngắn, hủy hoặc bỏ qua phản hồi cũ để kết quả gõ trước không ghi đè kết quả gõ sau.

### 7.3. Ghi nhớ giống cách chọn người nhận trong email

Sau khi người dùng lưu thành công một thư có thông tin mới, app có thể thêm thông tin đó vào danh bạ dùng chung theo lựa chọn hiển thị trên biểu mẫu. Không lưu một phần tên/số điện thoại đang gõ dở thành mục danh bạ.

Khi sửa thông tin vừa được tự điền, có hai ý nghĩa cần tách:

- “Chỉ dùng cho lần gửi này”: giữ danh bạ cũ, lưu dữ liệu riêng trên thư.
- “Cập nhật danh bạ”: thay thông tin mặc định cho những lần sau, không sửa các thư đã gửi trước đó.

Đề xuất mặc định khi sửa người nhận đã có là chỉ dùng cho lần gửi này; người dùng chủ động chọn cập nhật danh bạ nếu muốn.

### 7.4. Thêm tại chỗ và tránh trùng

- Nếu không tìm thấy, có “Thêm người gửi”, “Thêm phòng ban” hoặc “Thêm người nhận” ngay trong luồng nhập.
- Thêm xong quay lại biểu mẫu với mục mới được chọn và giữ nguyên phần đã nhập.
- Cảnh báo gần trùng dựa trên tên kết hợp điện thoại/công ty/địa chỉ.
- Không chặn hai người cùng tên và không tự gộp chỉ vì tên giống nhau.
- Nếu cần hợp nhất danh bạ, phải xem trước các mục liên quan và giữ nguyên bản chụp trên giao dịch cũ.
- Mục danh bạ đã được dùng sẽ chuyển sang ngừng sử dụng thay vì xóa làm mất liên kết.

### 7.5. Nạp danh mục số lượng lớn

Cho nhập Excel danh sách phòng ban, nhân sự, công ty/người nhận, mặt hàng và đơn vị tính. Quy trình có tệp mẫu, xem trước, phát hiện trùng, thông báo lỗi từng dòng và xác nhận số lượng trước khi ghi.

## 8. Nghiệp vụ kho

### 8.1. Phương án đề xuất

Khởi đầu bằng một kho vật tư dùng nội bộ, phù hợp văn phòng phẩm và các mặt hàng cấp phát. Mục tiêu chính là quản lý số lượng và lịch sử cấp phát, chưa mặc định triển khai kế toán giá trị hàng tồn.

Mọi thay đổi số tồn phải có chứng từ nguồn. Không có ô cho sửa trực tiếp số tồn hiện tại mà không tạo phiếu.

### 8.2. Danh mục vật tư

| Trường | Ý nghĩa |
|---|---|
| Mã vật tư | Duy nhất sau chuẩn hóa; hệ thống sinh hoặc nhập theo mã sẵn có |
| Tên vật tư | Tên dễ nhận biết khi tìm kiếm |
| Nhóm vật tư | Ví dụ giấy, bút, vật dụng văn phòng; đây là dữ liệu mẫu ban đầu |
| Đơn vị cơ sở | Đơn vị dùng để lưu và tính tồn |
| Quy cách | Thông tin phân biệt loại, cỡ, chất liệu khi cần |
| Mức tồn tối thiểu | Tùy chọn, dùng để nhắc nhập thêm |
| Trạng thái | Đang dùng hoặc Ngừng dùng |
| Ghi chú | Thông tin bổ sung |

Đề xuất mỗi mã đại diện một mặt hàng có thể cấp phát và thống kê riêng. Hai quy cách khác nhau không dùng chung mã chỉ vì cùng tên tổng quát.

### 8.3. Đơn vị tính và quy đổi

- Một mặt hàng có đúng một đơn vị cơ sở để tính tồn.
- Có thể nhập theo đóng gói nếu đã khai báo quy đổi cho chính mặt hàng đó.
- Ví dụ mẫu: một thùng bằng năm ram; nhập hai thùng làm tăng mười ram. Không áp dụng hệ số này cho mọi loại giấy.
- Hệ số quy đổi dùng trên phiếu phải được lưu lại, tránh việc sửa quy cách sau này làm đổi giao dịch cũ.
- Mặt hàng chỉ cấp nguyên chiếc phải chặn số lẻ. Mặt hàng cho phép số lẻ dùng số thập phân chính xác và giới hạn độ lẻ theo cấu hình.
- Không thay đơn vị cơ sở tùy ý khi đã có giao dịch; cần quy trình chuyển đổi có kiểm tra hoặc tạo mã mới.

### 8.4. Các loại phiếu

| Loại phiếu | Tác động | Nội dung chính |
|---|---|---|
| Tồn đầu kỳ | Thiết lập số lượng ban đầu | Ngày bắt đầu quản lý, mặt hàng, số lượng |
| Nhập kho | Tăng tồn | Nguồn nhập/nhà cung cấp, ngày nhập, các dòng vật tư |
| Cấp phát | Giảm tồn | Người nhận, phòng ban, thời điểm cấp, mục đích, các dòng vật tư |
| Nhận lại | Tăng tồn sử dụng được nếu đủ điều kiện | Phiếu cấp nguồn, người trả, số lượng còn được trả |
| Điều chỉnh tăng | Tăng tồn | Lý do, liên kết kiểm kê hoặc căn cứ |
| Điều chỉnh giảm | Giảm tồn | Lý do, liên kết kiểm kê hoặc căn cứ |
| Đảo phiếu | Bù lại tác động của phiếu sai | Liên kết phiếu gốc, lý do, kiểm tra điều kiện |

Một phiếu có nhiều dòng vật tư. Đề xuất một phiếu cấp phát chỉ có một người nhận và một phòng ban; nếu cấp cho nhiều người, lập các phiếu riêng để tra cứu và ký nhận dễ hơn.

### 8.5. Thông tin chung của phiếu

- Số phiếu nội bộ duy nhất.
- Loại phiếu.
- Ngày nghiệp vụ và thời điểm thực tế nếu có.
- Người giao/nhận phù hợp loại phiếu.
- Người nhập dữ liệu và thời điểm ghi nhận do hệ thống lưu riêng.
- Phòng ban tại thời điểm cấp phát.
- Danh sách vật tư, số lượng, đơn vị nhập và số lượng quy đổi.
- Ghi chú, căn cứ và tệp đính kèm nếu có.
- Trạng thái phiếu, phiên bản chỉnh sửa và liên kết phiếu sửa/đảo.

Nếu dữ liệu cũ chỉ có ngày, không tự tạo giờ như thể đã biết thời điểm thực tế. Có thể đánh dấu giờ chưa xác định; thời điểm nhập vào hệ thống vẫn được lưu chính xác.

### 8.6. Trạng thái phiếu

| Trạng thái | Có làm thay đổi tồn? | Có sửa trực tiếp dòng hàng? |
|---|---|---|
| Nháp | Không | Có |
| Đã ghi nhận | Có | Không sửa trực tiếp số lượng |
| Đã hủy khi còn nháp | Không | Không |
| Đã đảo | Phiếu gốc và phiếu bù vẫn còn lịch sử | Không |

“Ghi nhận” là xác nhận hoàn tất nghiệp vụ, không phải bước duyệt của cấp quản lý. Hai tài khoản có cùng quyền thao tác trong phạm vi app.

### 8.7. Luồng nhập kho

1. Chọn “Nhập kho”.
2. Nhập ngày và nguồn nhập.
3. Thêm mặt hàng bằng mã hoặc tên.
4. Nhập số lượng, đơn vị và ghi chú từng dòng nếu cần.
5. App hiển thị số lượng quy đổi và tổng số dòng.
6. Lưu nháp hoặc ghi nhận.
7. Khi ghi nhận, máy chủ kiểm tra tất cả các dòng và ghi phiếu cùng sổ biến động trong một giao dịch dữ liệu.
8. Tồn kho tăng sau khi toàn bộ phiếu đã ghi nhận thành công.

Không ghi được hai dòng nhưng bỏ qua dòng thứ ba rồi vẫn báo hoàn tất.

### 8.8. Luồng cấp phát

1. Chọn “Cấp phát”.
2. Chọn người nhận; tự điền phòng ban.
3. Chọn thời điểm cấp và mục đích nếu có.
4. Thêm các loại vật tư cùng số lượng.
5. Hiển thị số tồn tham khảo và lượng còn lại sau cấp.
6. Khi ghi nhận, máy chủ kiểm tra số tồn mới nhất, khóa dữ liệu liên quan và ghi toàn bộ phiếu.
7. Nếu thiếu bất kỳ mặt hàng nào, không trừ kho dòng nào; thông báo rõ mặt hàng thiếu.

Ví dụ mẫu: còn 12 ram giấy. Hai người cùng mở màn hình đều thấy 12, mỗi người cấp 8. Sau khi phiếu đầu được ghi nhận, phiếu còn lại phải được kiểm tra lại và báo chỉ còn 4 ram.

### 8.9. Nhận lại vật tư

- Liên kết đến phiếu cấp phát gốc và đúng dòng vật tư.
- Tổng số nhận lại không vượt số đã cấp còn chưa trả của dòng đó.
- Lưu người trả, ngày trả, tình trạng và ghi chú.
- Chỉ vật tư đủ điều kiện dùng tiếp mới cộng vào tồn có thể cấp.
- Hàng hỏng không được cộng vào tồn dùng được. Đề xuất ghi vào biên bản nhận lại với cách xử lý riêng, không gộp thành một phiếu nhập bình thường.
- Báo cáo tách “Đã cấp”, “Đã nhận lại” và “Cấp ròng”; không làm mất dấu lượng cấp ban đầu.

### 8.10. Kiểm kê

1. Chọn ngày kiểm kê và danh sách vật tư.
2. App lưu số lượng theo sổ tại thời điểm kiểm kê.
3. Người dùng nhập số lượng thực tế.
4. App tính chênh lệch từng mặt hàng.
5. Người dùng giải thích chênh lệch.
6. Ghi nhận phiếu điều chỉnh có liên kết biên bản kiểm kê.

Trong lúc lập bản kiểm kê, nếu có biến động kho mới ảnh hưởng mốc kiểm kê, phải đối chiếu lại trước khi ghi nhận. Không dùng số tồn cũ đang mở trên màn hình để điều chỉnh mù.

### 8.11. Sửa sai sau ghi nhận

- Phiếu đã ghi nhận giữ nguyên dòng và số lượng gốc.
- Sai số lượng hoặc sai mặt hàng: tạo phiếu đảo/điều chỉnh liên kết và phiếu đúng khi cần.
- Sửa ghi chú hoặc thông tin không làm đổi tồn có thể thực hiện với lịch sử trước/sau; không biến thao tác này thành cách đổi người nhận hoặc ngày một cách âm thầm.
- Đảo phiếu nhập có thể làm âm tồn nếu hàng đã được cấp; khi đó phải chặn và yêu cầu xử lý các giao dịch liên quan theo thực tế.
- Không cho đảo cùng một phiếu hai lần.
- Trường hợp phiếu có nhận lại hoặc các liên kết sau đó phải kiểm tra phụ thuộc trước khi đảo.

### 8.12. Ghi lùi ngày và khóa kỳ

Cho phép ghi lùi ngày trong kỳ còn mở, nhưng phải kiểm tra tồn theo trình tự lịch sử. Số tồn hiện tại không âm chưa đủ để kết luận một phiếu quá khứ hợp lệ.

Ví dụ: nhập 10 chiếc ngày 10, sau đó muốn cấp 5 chiếc vào ngày 5. Nếu trước ngày 5 không có tồn, phải chặn dù hiện tại đang còn 10 chiếc.

- Khi thêm hoặc đảo phiếu lùi ngày, kiểm tra cả số dư tại mốc đó và các mốc sau.
- Quy định thứ tự ổn định khi giao dịch cùng thời điểm, dùng thời điểm nghiệp vụ và thứ tự ghi nhận để tránh kết quả tùy cách sắp xếp.
- Đề xuất khóa kỳ theo tháng sau khi đã đối chiếu.
- Kỳ đã khóa chặn tạo/sửa/đảo nghiệp vụ làm đổi số liệu trong kỳ.
- Hai tài khoản đều có thể mở lại kỳ trong phạm vi không phân quyền, nhưng phải nhập lý do và xem cảnh báo ảnh hưởng.
- Nếu sửa kỳ trước làm đổi tồn đầu kỳ đã khóa phía sau, phải chặn cho đến khi mở lại các kỳ bị ảnh hưởng hoặc chọn cách điều chỉnh ở kỳ hiện tại.

### 8.13. Tồn đầu kỳ

- Tồn đầu kỳ thật chỉ nhập khi người dùng cung cấp dữ liệu và chốt ngày bắt đầu quản lý.
- Không nhập cả số tồn khởi đầu và toàn bộ giao dịch trước đó vào cùng một phạm vi rồi cộng hai lần.
- Dữ liệu mở sổ có phiên nhập riêng, xem trước và đối chiếu theo từng mã vật tư.
- Không đặt lại tồn đầu kỳ vào mỗi tháng. Tồn đầu tháng sau được tính từ cuối tháng trước.

### 8.14. Giá trị kho

Bản đầu bắt buộc chính xác về số lượng. Đơn giá nhập có thể được bổ sung nếu dữ liệu thực tế có, nhưng không tự gọi tổng giá mua là giá trị tồn kho kế toán.

Muốn báo cáo giá trị tồn cần chốt phương pháp tính giá, chi phí liên quan, xử lý trả hàng và điều chỉnh. Phần này được đánh giá riêng trước khi đưa vào báo cáo chính thức.

## 9. Báo cáo và công thức tính

### 9.1. Nguyên tắc chung

- Kỳ báo cáo theo lịch Việt Nam; quý I là tháng 1–3, quý II là 4–6, quý III là 7–9, quý IV là 10–12.
- Ngày đầu và ngày cuối kỳ được hiển thị rõ. Truy vấn thời gian dùng cận đầu kỳ đến trước đầu kỳ kế tiếp để không bỏ sót cuối ngày.
- Mặc định năm báo cáo là năm dương lịch, chưa giả định năm tài chính khác.
- Tổng hợp và chi tiết lấy từ cùng điều kiện lọc, không tính hai công thức độc lập dễ lệch.
- Chưa có dữ liệu, chưa biết giá trị và giá trị bằng 0 được thể hiện khác nhau.
- Các dòng điều chỉnh, hủy, đảo được xử lý theo quy tắc nghiệp vụ; không chỉ ẩn bằng giao diện.

### 9.2. Báo cáo thư gửi cả năm

Cột xuất đề xuất:

- Số thứ tự và mã nội bộ.
- Ngày gửi.
- Người gửi và phòng ban tại thời điểm gửi.
- Công ty nhận, người nhận, điện thoại và địa chỉ.
- Loại bưu gửi, tốc độ, báo phát, trong nước/nước ngoài.
- Nội dung hàng hóa nếu có.
- Mã vận đơn.
- Cước, tình trạng cước và khoản điều chỉnh liên quan.
- Số hóa đơn, ngày hóa đơn.
- Trạng thái và ghi chú.

Mặc định xuất bưu gửi hợp lệ; có tùy chọn kèm nháp/hủy nhưng phải phân biệt và không cộng vào tổng hợp hợp lệ.

### 9.3. Số lượng theo người gửi và phòng ban

Quy ước “số thư” trên báo cáo tổng hợp là số bưu gửi hợp lệ, mỗi bản ghi đã gửi tính một. Có thể lọc riêng Thư từ hoặc Hàng hóa và tên chỉ tiêu phải thể hiện bộ lọc này.

```text
Số bưu gửi của một người trong năm
  = Số bản ghi Đã gửi có ngày gửi trong năm và đúng người đó

Số bưu gửi của một phòng ban trong kỳ
  = Số bản ghi Đã gửi có ngày gửi trong kỳ
    và phòng ban tại thời điểm gửi thuộc phòng ban đó

Tỉ lệ phòng ban (%)
  = Số bưu gửi hợp lệ của phòng ban trong phạm vi so sánh
    / Tổng bưu gửi hợp lệ của công ty trong cùng phạm vi so sánh
    × 100
```

- Chọn một phòng ban để xem không được làm mẫu số tự đổi thành chính phòng ban đó.
- Các bộ lọc chung như kỳ, loại bưu gửi và phạm vi trong/nước ngoài phải áp dụng nhất quán cho cả tử số và mẫu số.
- Nếu người dùng lọc một nhóm đặc thù như riêng một người gửi, phải ghi rõ cơ sở so sánh hoặc tắt chỉ tiêu “so với công ty” nếu không còn đúng ý nghĩa.
- Tổng bằng 0 thì hiển thị “Chưa có dữ liệu”, không chia cho 0.
- Tỉ lệ có thể làm tròn hai chữ số; tổng phần trăm hiển thị có thể lệch nhẹ do làm tròn, không sửa dữ liệu gốc để ép đủ 100%.

### 9.4. Báo cáo tiền cước

Tách các chỉ tiêu:

| Chỉ tiêu | Ý nghĩa |
|---|---|
| Cước đã xác nhận | Tổng tiền bưu gửi đã xác nhận theo kỳ ngày gửi |
| Cước tạm tính | Tổng giá trị đang chờ xác nhận |
| Chưa có cước | Số bưu gửi chưa có số tiền |
| Điều chỉnh cước | Khoản tăng/giảm có căn cứ, liên kết bưu gửi |
| Cước phát sinh liên quan bản ghi hủy | Khoản thật còn phải theo dõi dù không tính số bưu gửi hợp lệ |

Đề xuất báo cáo “Chi phí gửi theo tháng/năm” dùng ngày gửi làm kỳ phân bổ, gắn các điều chỉnh về bưu gửi liên quan. Nếu bổ sung cước muộn, báo cáo kỳ gửi cũ có thể thay đổi; phải hiển thị thời điểm cập nhật/xuất.

Báo cáo hóa đơn dùng ngày hóa đơn để tổng hợp chứng từ và đối chiếu. Đây là góc nhìn khác, không cộng chồng với chi phí theo ngày gửi.

Nếu sau này cần chốt bất biến báo cáo cước theo tháng, bổ sung khóa kỳ cước hoặc lưu bản báo cáo đã chốt. Không nhầm chức năng khóa kỳ kho với khóa sổ chi phí thư.

### 9.5. Báo cáo kho

| Báo cáo | Bộ lọc chính | Nội dung |
|---|---|---|
| Tồn hiện tại | Mặt hàng, nhóm | Tồn dùng được, đơn vị, mức tối thiểu |
| Nhập, xuất, tồn | Tháng/quý/năm, mặt hàng | Tồn đầu, nhập, cấp, nhận lại, điều chỉnh, tồn cuối |
| Cấp phát theo người | Người, phòng ban, kỳ | Mặt hàng, đã cấp, nhận lại, cấp ròng |
| Cấp phát theo mặt hàng | Mặt hàng, kỳ | Ai nhận, phòng ban, thời điểm, số lượng, số phiếu |
| Biến động một mặt hàng | Mặt hàng, khoảng thời gian | Từng phiếu và số dư sau biến động |
| Kiểm kê | Đợt kiểm kê | Sổ sách, thực tế, chênh lệch, phiếu xử lý |

Công thức theo từng mặt hàng và đơn vị cơ sở:

```text
Tồn cuối kỳ
  = Tồn đầu kỳ
    + Nhập kho
    + Nhận lại đủ điều kiện sử dụng
    + Điều chỉnh tăng
    - Cấp phát
    - Điều chỉnh giảm
    + Tác động tăng/giảm từ phiếu đảo

Cấp ròng
  = Đã cấp - Đã nhận lại hợp lệ
```

Phiếu đảo được trình bày hoặc thành cột riêng, hoặc trong nhóm biến động tương ứng có dấu; chỉ dùng một cách trong toàn hệ thống để tránh cộng hai lần.

- Không cộng 100 chiếc bút và 20 ram giấy thành “120 tồn kho”.
- Tổng hợp theo nhóm chỉ cộng được các lượng cùng đơn vị có ý nghĩa; nếu không, báo số mã vật tư và bảng theo từng loại.
- Tồn cuối tháng trước bằng tồn đầu tháng sau với cùng dữ liệu và thời điểm tính.
- Báo cáo theo người giữ phòng ban tại thời điểm cấp, kể cả người đó đã chuyển bộ phận.

### 9.6. Truy ngược số liệu

Mỗi số tổng hợp mở được danh sách nguồn. Từ dòng nguồn mở được chi tiết thư hoặc phiếu kho và lịch sử liên quan.

Khi xuất báo cáo nhiều trang, dữ liệu phải lấy theo cùng một mốc nhất quán, tránh trang đầu đọc trước một giao dịch và trang cuối đọc sau giao dịch đó rồi làm tổng sai.

## 10. Nhập và xuất Excel

### 10.1. Các loại dữ liệu hỗ trợ nhập

- Phòng ban và nhân sự.
- Công ty/người nhận/địa chỉ.
- Mặt hàng, đơn vị và quy đổi.
- Tồn đầu kỳ.
- Sổ thư cũ nếu sau này người dùng cung cấp.
- Giao dịch kho cũ chỉ khi đã chốt phạm vi mở sổ và cách đối chiếu; không coi mọi tệp Excel là có thể nhập trực tiếp.

### 10.2. Quy trình nhập

1. Tải tệp mẫu đúng loại dữ liệu.
2. Chọn tệp cần nhập.
3. App kiểm tra loại tệp, dung lượng, cấu trúc cột và giới hạn dòng.
4. Hiển thị bản xem trước, tổng số dòng hợp lệ, lỗi, nghi trùng và dòng sẽ bỏ qua.
5. Người dùng sửa tệp hoặc chọn cách xử lý hợp lệ.
6. Xác nhận nội dung và số lượng sẽ ghi.
7. Máy chủ thực hiện phiên nhập có mã riêng.
8. Hiển thị kết quả, cho tải danh sách lỗi khi có.

Mặc định đề xuất không ghi khi còn lỗi bắt buộc. Nhập danh mục có thể tách thành lô có kết quả từng dòng khi dung lượng lớn. Nhập tồn đầu kỳ/giao dịch phải giữ nguyên tính toàn vẹn theo đợt hoặc theo chứng từ đã công bố; không ghi một phần phiếu kho.

### 10.3. Chống nhập lại

- Phiên nhập có mã yêu cầu để bấm lại không tạo thêm dữ liệu.
- Lưu dấu nhận diện tệp và loại dữ liệu để cảnh báo cùng tệp đã nhập.
- Không chỉ dựa vào tên tệp; đổi tên không làm tệp thành dữ liệu mới.
- Kiểm tra khóa nghiệp vụ từng dòng như mã nhân sự, mã vật tư, mã vận đơn.
- Với thư cũ chưa có vận đơn, dùng mã nguồn hoặc tổ hợp thông tin để cảnh báo; không chặn cứng hai thư hợp lệ giống ngày/người nhận.
- Cho xem lại kết quả phiên nhập trước khi quyết định nhập bổ sung.

### 10.4. Định dạng xuất

- Có tiêu đề, kỳ báo cáo, bộ lọc, thời điểm xuất và đơn vị tiền tệ/số lượng.
- Dùng tên cột tiếng Việt dễ hiểu.
- Số tiền và số lượng là ô số; số điện thoại, mã vật tư, mã vận đơn và số hóa đơn giữ dạng văn bản khi cần.
- Có hàng tiêu đề cố định và bộ lọc phù hợp.
- Tổng hợp khớp màn hình cùng bộ lọc và mốc dữ liệu.
- Văn bản do người dùng nhập không được biến thành công thức độc hại trong Excel/CSV. Chỉ công thức do ứng dụng chủ động tạo mới được xem là công thức.
- Tên tệp rõ kỳ, ví dụ `Thu_gui_2026.xlsx` và `Nhap_xuat_ton_2026_Q1.xlsx`.

### 10.5. Bảo vệ khi xử lý tệp

- Giới hạn kích thước, số dòng, số trang tính và độ dài ô.
- Không chạy macro hoặc công thức trong tệp nhập.
- Không chỉ tin phần mở rộng hay loại tệp trình duyệt khai báo.
- Tệp không hợp lệ được từ chối với thông báo người dùng hiểu được.
- Tệp tạm được xóa theo thời hạn; không để mọi bản nhập/xuất tồn tại công khai trên đường dẫn đoán được.

## 11. Kiến trúc và công nghệ

### 11.1. Bộ công nghệ đề xuất

Chưa có ứng dụng hiện hữu để kế thừa. Ngoài Supabase và Vercel đã được người dùng chỉ định, các lựa chọn dưới đây là đề xuất triển khai; kiểm tra phiên bản ổn định và tương thích tại thời điểm khởi tạo, sau đó khóa phiên bản bằng tệp quản lý phụ thuộc.

| Thành phần | Đề xuất | Mục đích |
|---|---|---|
| Web và xử lý phía máy chủ | Next.js, TypeScript | Dùng chung dự án cho giao diện và các điểm xử lý dữ liệu |
| Giao diện | Tailwind CSS, thành phần shadcn/ui tùy chỉnh | Xây bộ giao diện thống nhất theo VFC |
| Biểu mẫu | React Hook Form, Zod | Quản lý nhập liệu và kiểm tra dữ liệu rõ ràng |
| Bảng dữ liệu | TanStack Table | Sắp xếp, lọc và tổ chức bảng; truy vấn lớn xử lý phía máy chủ |
| Biểu đồ | Chọn một thư viện phù hợp khi có màn hình báo cáo | Chỉ dùng khi giúp so sánh số liệu |
| Dữ liệu | PostgreSQL trong Supabase | Ràng buộc dữ liệu, giao dịch và tổng hợp báo cáo |
| Đăng nhập | Supabase Auth | Xác thực tài khoản và quản lý phiên |
| Tệp | Supabase Storage | Tệp đính kèm riêng tư |
| Chạy dịch vụ local | Supabase CLI và môi trường container tương thích | Chạy cơ sở dữ liệu, đăng nhập và lưu tệp tại máy |
| Kiểm tra logic | Vitest hoặc công cụ tương đương phù hợp | Công thức, chuẩn hóa, quy tắc trạng thái |
| Kiểm tra người dùng | Playwright | Thử luồng web thật |
| Kiểm tra cơ sở dữ liệu | SQL/pgTAP hoặc bộ kiểm tra phù hợp | Ràng buộc, truy cập và ghi nhận đồng thời |
| Triển khai sau này | Vercel và Supabase Cloud | Web và dịch vụ dữ liệu thật |

**Bổ sung v2.0 (chi tiết ở chương 32):** trình quản lý gói pnpm; `@supabase/supabase-js` và `@supabase/ssr` cho truy cập dữ liệu/phiên; thư viện đọc/ghi `.xlsx` chạy phía máy chủ (ví dụ ExcelJS); `date-fns` hoặc `Intl` cho ngày; thư viện biểu đồ nhẹ tùy chỉnh theo màu VFC; bộ biểu tượng nét thống nhất; `next/font` cho Encode Sans; pgTAP và fast-check cho kiểm thử kho; công cụ nhận thư thử có sẵn của Supabase local; công cụ quét bí mật.

Không đưa thêm dịch vụ chỉ để dùng cho đủ công nghệ. Giai đoạn đầu chưa cần máy chủ backend riêng, bộ nhớ đệm phân tán hoặc công cụ tìm kiếm độc lập.

### 11.2. Luồng xử lý

```text
Trình duyệt máy tính
  → Giao diện Next.js
  → Điểm xử lý phía máy chủ: xác thực + kiểm tra dữ liệu
  → Hàm nghiệp vụ / giao dịch PostgreSQL
  → Cơ sở dữ liệu Supabase và kho tệp riêng tư
```

- Trình duyệt hỗ trợ nhập liệu và hiển thị; không được tự quyết định số tồn hoặc kết quả báo cáo chính thức.
- Máy chủ kiểm tra phiên và quyền truy cập dùng chung trước mỗi thao tác.
- Cơ sở dữ liệu giữ các ràng buộc cuối cùng về mã trùng, trạng thái, quan hệ và giao dịch kho.
- Những thao tác quan trọng phải an toàn ngay cả khi ai đó gọi trực tiếp điểm xử lý, bỏ qua giao diện.

### 11.3. Tách các phần mã nguồn

Đề xuất chia theo nghiệp vụ: thư gửi, danh bạ, kho, báo cáo, nhập/xuất, xác thực và thành phần dùng chung.

- Thành phần giao diện không chứa toàn bộ câu truy vấn hoặc quy tắc kho.
- Quy tắc kiểm tra đơn giản có thể dùng chung giữa giao diện và máy chủ, nhưng máy chủ vẫn kiểm tra lại.
- Hàm ghi nhận kho, hoàn tác và chống âm nằm ở lớp dữ liệu/giao dịch.
- Không sao chép công thức báo cáo riêng cho màn hình và Excel.
- Có hướng dẫn chạy dự án, cấu hình mẫu và lịch sử thay đổi cấu trúc dữ liệu.

### 11.4. Điều chỉnh cơ sở dữ liệu

Mỗi thay đổi cấu trúc có tệp migration được lưu cùng mã nguồn. Dữ liệu mẫu có tệp seed riêng và có thể dựng lại từ đầu trên cơ sở dữ liệu kiểm thử.

Không sửa cơ sở dữ liệu thật bằng tay rồi bỏ quên thay đổi trong dự án. Các sửa khẩn cấp phải được ghi lại và đưa về quy trình migration.

### 11.5. Lưu ý khi chuyển lên Vercel

- Không dùng ổ đĩa cục bộ của tiến trình web làm nơi lưu tệp lâu dài; dùng Storage.
- Các tác vụ xuất lớn phải được thiết kế theo giới hạn thời gian/bộ nhớ thực tế của gói triển khai.
- Chọn cách kết nối cơ sở dữ liệu phù hợp môi trường chạy; không tạo quá nhiều kết nối cho mỗi yêu cầu.
- Dữ liệu phiên và kiểm tra đăng nhập phải hoạt động đúng ở phía máy chủ.
- Không chốt hạn mức hoặc chi phí nhà cung cấp trong kế hoạch này; kiểm tra lại trước khi triển khai thật.

## 12. Thiết kế dữ liệu

### 12.1. Nhóm bảng đề xuất

Tên kỹ thuật dưới đây chỉ dùng trong triển khai, không hiện thành nhãn cho người sử dụng.

| Nhóm | Bảng/đối tượng dự kiến | Nội dung |
|---|---|---|
| Truy cập | `app_members`, hồ sơ liên kết Auth | Hai tài khoản được phép dùng app, tình trạng hoạt động |
| Nội bộ | `departments`, `employees` | Phòng ban, nhân sự |
| Bên nhận | `recipient_organizations`, `recipient_contacts`, `recipient_addresses` | Công ty, người nhận, địa chỉ |
| Thư | `shipments`, lịch sử thay đổi vận đơn nếu cần | Bưu gửi và thông tin tại thời điểm gửi |
| Cước | `shipment_cost_adjustments` | Khoản điều chỉnh cước có căn cứ |
| Hóa đơn | `postal_invoices`, liên kết bưu gửi | Chứng từ và phạm vi đối chiếu |
| Tệp | `attachments` | Đường dẫn Storage, đối tượng liên quan, loại, kích thước |
| Vật tư | `items`, `item_groups`, `units`, `item_unit_conversions` | Mặt hàng và cách quy đổi |
| Phiếu kho | `stock_documents`, `stock_document_lines` | Thông tin phiếu và các dòng hàng |
| Biến động | `stock_ledger` | Từng lần tăng/giảm và chứng từ nguồn |
| Số dư phục vụ ghi nhận | `stock_balances` nếu cần | Số dư kiểm soát đồng thời, phải đối chiếu được sổ |
| Kiểm kê | `stock_counts`, `stock_count_lines` | Số sổ, số thực tế, chênh lệch |
| Khóa kỳ | `stock_periods` | Trạng thái kỳ và lịch sử mở lại |
| Nhập dữ liệu | `import_batches`, `import_rows` khi cần | Phiên nhập, kết quả và lỗi |
| Chống lặp | `operation_requests` | Mã thao tác và kết quả đã xử lý |
| Lịch sử | `audit_events` | Ai thay đổi gì, khi nào, trước/sau |

Danh sách này là mô hình định hướng; khi tạo migration có thể gộp/tách hợp lý nhưng không bỏ mất nghiệp vụ.

### 12.2. Quan hệ chính

```text
Phòng ban → Nhân sự
Nhân sự → Nhiều bưu gửi / nhiều phiếu nhận vật tư
Công ty nhận → Nhiều người liên hệ → Nhiều địa chỉ
Hóa đơn → Nhiều bưu gửi
Bưu gửi → Nhiều điều chỉnh cước / tệp liên quan
Phiếu kho → Nhiều dòng → Các biến động kho
Dòng cấp phát → Các dòng nhận lại liên quan
Kiểm kê → Phiếu điều chỉnh
Phiếu gốc → Phiếu đảo
Tài khoản → Thao tác tạo/sửa và lịch sử
```

### 12.3. Kiểu dữ liệu

- Khóa nội bộ dùng định danh ổn định như UUID; số phiếu dễ đọc là mã hiển thị riêng.
- Ngày nghiệp vụ thuần ngày dùng kiểu ngày, tránh chuyển múi giờ làm lùi/sang ngày.
- Thời điểm tạo/sửa/ghi nhận dùng dấu thời gian có múi giờ, hiển thị theo `Asia/Ho_Chi_Minh`.
- Tiền VND dùng số nguyên hoặc kiểu số chính xác có ràng buộc; không dùng số thực dấu phẩy động.
- Số lượng dùng kiểu số chính xác; độ lẻ phụ thuộc mặt hàng.
- Số điện thoại, vận đơn, số hóa đơn và mã có số 0 đầu dùng văn bản.
- Giá trị chưa biết lưu khác 0; không dùng chuỗi rỗng hoặc 0 để đại diện mọi trường hợp thiếu.
- Các trạng thái và quan hệ có ràng buộc hợp lệ ở cơ sở dữ liệu.

### 12.4. Ràng buộc quan trọng

- Mã vật tư, mã phòng ban, số phiếu và mã vận đơn chuẩn hóa có quy tắc duy nhất phù hợp.
- Vận đơn chưa có được phép để trống; nhiều bản ghi thiếu vận đơn không bị coi là trùng.
- Dòng kho có số lượng dương, hệ số quy đổi dương và mặt hàng đang được phép sử dụng.
- Không có dòng kho mồ côi hoặc phiếu nhận lại tham chiếu sai dòng cấp.
- Một phiếu chỉ được ghi nhận hoặc đảo theo đúng số lần cho phép.
- Khóa ngoại không tự xóa dây chuyền lịch sử nghiệp vụ chỉ vì xóa danh mục.
- Cặp mã yêu cầu và loại thao tác bảo vệ việc thực hiện lặp.
- Bản ghi có phiên bản sửa để phát hiện hai người lưu chồng nhau.

### 12.5. Lịch sử dữ liệu

Phân biệt ba lớp:

1. Danh mục hiện tại dùng để gợi ý.
2. Thông tin đã dùng trên từng nghiệp vụ.
3. Nhật ký ghi lại ai sửa nghiệp vụ hoặc danh mục.

Không thay lớp thứ hai bằng cách đọc trực tiếp danh mục hiện tại trong mọi báo cáo. Nếu tên phòng ban được đổi cách viết, vẫn có thể tổng hợp theo định danh ổn định trong khi hiển thị thông tin lịch sử phù hợp.

### 12.6. Sổ biến động và số dư

Sổ biến động là nguồn đối chiếu nghiệp vụ. Nếu dùng bảng số dư để ghi nhận nhanh, bảng này được cập nhật trong cùng giao dịch với phiếu và sổ, không có API sửa số dư riêng.

Có kiểm tra đối chiếu:

```text
Số dư phục vụ vận hành của từng mặt hàng
  = Tổng tác động hợp lệ trong sổ biến động của mặt hàng đó
```

Nếu không khớp, không tự sửa âm thầm; xác định nguyên nhân và ghi lại cách khôi phục.

### 12.7. Tệp và dữ liệu cá nhân

- Tệp lưu ngoài bảng nghiệp vụ; bảng chỉ giữ thông tin quản lý và liên kết.
- Quyền xem tệp đi theo đối tượng liên quan và tư cách thành viên hợp lệ.
- Không dùng tên/điện thoại người nhận trong đường dẫn công khai hoặc nhật ký kỹ thuật không cần thiết.
- Thời hạn giữ dữ liệu, tệp tạm và bản xuất phải được xác định trước khi dùng dữ liệu thật; không tự đặt thời hạn pháp lý trong kế hoạch kỹ thuật.

## 13. Bảo mật và bảo vệ dữ liệu

### 13.1. Hai tài khoản, dữ liệu dùng chung

- Mỗi người dùng một tài khoản riêng; không chia sẻ mật khẩu.
- Tắt đăng ký công khai, chỉ hai tài khoản được chỉ định là thành viên hoạt động.
- Hai tài khoản có quyền nghiệp vụ như nhau; không có vai trò quản lý/nhân viên trong app.
- Tư cách thành viên là điều kiện được vào ứng dụng, không phải hệ thống phân quyền nhiều cấp.
- Kiểm tra thành viên đang hoạt động ở cả điểm xử lý và cơ sở dữ liệu để tài khoản đã bị thu hồi không tiếp tục truy cập chỉ vì còn phiên cũ.
- Thay danh sách thành viên qua thao tác vận hành được kiểm soát; người dùng thông thường không thể tự thêm người vào bảng thành viên bằng API.

### 13.2. Đăng nhập và phiên

- Dùng Supabase Auth, không tự lưu mật khẩu trong bảng ứng dụng.
- Cấu hình mật khẩu, giới hạn thử sai và cơ chế khôi phục phù hợp khi triển khai.
- Đề xuất bật xác thực hai bước cho cả hai tài khoản trước khi đưa lên mạng thật; chuẩn bị cách khôi phục để tránh tự khóa tài khoản.
- Tài khoản quản trị dịch vụ Supabase/Vercel của người xây dựng cũng cần được bảo vệ riêng.
- Kiểm tra phiên trên máy chủ bằng cơ chế được hỗ trợ, không tin cờ “đã đăng nhập” do trình duyệt gửi.
- Đăng xuất làm mất khả năng xem lại dữ liệu bảo vệ bằng nút quay lại hoặc cache không phù hợp.
- Khi hết phiên lúc đang nhập, thông báo rõ và giữ dữ liệu tạm trong phạm vi an toàn; không tự gửi lại sau khi đăng nhập nếu người dùng chưa thấy trạng thái lưu.

### 13.3. Kiểm tra mọi điểm truy cập

Mọi thao tác đọc, tạo, sửa, ghi nhận, hủy, nhập, xuất, tải tệp và xem báo cáo đều kiểm tra truy cập. Ẩn nút hoặc chuyển hướng trang chỉ là trải nghiệm giao diện, không đủ để bảo vệ dữ liệu.

Next.js cũng hướng dẫn kiểm tra truy cập tại các điểm xử lý dữ liệu và thao tác phía máy chủ; áp dụng theo [hướng dẫn xác thực chính thức](https://nextjs.org/docs/app/guides/authentication).

### 13.4. Bảo vệ trực tiếp trong Supabase

- Bật Row Level Security cho các bảng được tiếp cận qua API và thiết kế chính sách cho thành viên đang hoạt động.
- Dữ liệu nghiệp vụ dùng chung cho cả hai người, không áp quy tắc “chỉ xem dòng do mình tạo”.
- Chặn tài khoản chưa đăng nhập và tài khoản Auth không nằm trong danh sách cho phép.
- Rà soát quyền của view, hàm và schema; không giả định có RLS ở bảng là mọi view/hàm tự an toàn.
- Không cho trình duyệt ghi trực tiếp vào sổ biến động, bảng số dư, lịch sử hoặc trạng thái ghi nhận để né kiểm tra.
- Các thao tác kho đi qua điểm ghi nhận/hàm được kiểm soát.

Cơ chế chính sách ở cấp dòng được mô tả tại [Supabase Row Level Security](https://supabase.com/docs/guides/database/postgres/row-level-security). Chính sách cụ thể của app phải được kiểm thử bằng các danh tính khác nhau.

### 13.5. Hàm nghiệp vụ có quyền nâng cao

Nếu hàm cơ sở dữ liệu cần quyền vượt quyền ghi bảng thông thường để ghi nhận phiếu:

- Chỉ cấp quyền tối thiểu cần thiết.
- Kiểm tra danh tính và tư cách thành viên bên trong hàm.
- Không nhận người thao tác từ một tham số tùy ý rồi tin rằng đó là người đã đăng nhập.
- Cố định đường tìm đối tượng của hàm và tham chiếu bảng/schema rõ ràng.
- Thu hồi quyền thực thi công khai hoặc cho người chưa đăng nhập.
- Không dùng câu lệnh động từ chuỗi đầu vào nếu không có xử lý chặt chẽ.
- Kiểm thử gọi trực tiếp hàm và thử ghi thẳng các bảng bị bảo vệ.

### 13.6. Khóa bí mật và cấu hình

- Khóa có quyền cao chỉ ở máy chủ hoặc môi trường vận hành; không đưa vào mã chạy ở trình duyệt.
- Khóa công khai dành cho client không thay thế chính sách bảo vệ dữ liệu.
- Tệp môi trường chứa bí mật không đưa lên kho mã nguồn; tệp mẫu chỉ có tên biến và giá trị minh họa.
- Không ghi mật khẩu, token hoặc khóa dịch vụ vào console, báo cáo lỗi và tệp xuất.
- Tách cấu hình local, kiểm thử và dữ liệu thật; kiểm tra đích kết nối trước khi chạy migration/seed.

### 13.7. Dữ liệu đầu vào và nội dung hiển thị

- Kiểm tra kiểu, độ dài, giá trị và quan hệ dữ liệu ở máy chủ.
- Truy vấn có tham số, không nối trực tiếp nội dung người dùng thành SQL.
- Hiển thị tên, địa chỉ và ghi chú dưới dạng văn bản an toàn; không tự chèn HTML do người dùng nhập.
- Bảo vệ thao tác thay đổi dữ liệu trước yêu cầu giả mạo theo cách xác thực được chọn; rà soát cookie, nguồn yêu cầu và chính sách trình duyệt phù hợp.
- Cấu hình các tiêu đề bảo mật cần thiết và kiểm tra không làm hỏng đăng nhập/tải tệp.
- Giới hạn tần suất các thao tác dễ bị lạm dụng như đăng nhập, nhập tệp và xuất lớn.

### 13.8. Tệp đính kèm

- Dùng kho tệp riêng tư và chính sách truy cập theo thành viên.
- Tải tệp sau khi xác thực; nếu dùng đường dẫn ký tạm thời, đặt thời hạn ngắn phù hợp và hiểu rằng đường dẫn đó dùng được trong thời gian còn hiệu lực.
- Không cho chạy tệp HTML/script được tải lên như một trang cùng miền ứng dụng.
- Giới hạn loại và kích thước; không cho phép mặc định mọi định dạng.
- Khi tải lên thành công nhưng lưu liên kết thất bại, có cơ chế dọn tệp mồ côi.
- Bản sao lưu phải bao gồm cả tệp và thông tin liên kết, không chỉ cơ sở dữ liệu.

### 13.9. Nhật ký thao tác

Ghi lại tối thiểu: đăng nhập thất bại đáng chú ý theo khả năng hệ thống, tạo/sửa/hủy thư, thay cước, ghi nhận/đảo phiếu kho, mở khóa kỳ, nhập dữ liệu và xuất báo cáo nhạy cảm.

- Có người thao tác, thời điểm, đối tượng, loại hành động và nội dung thay đổi cần thiết.
- Người dùng app không sửa/xóa lịch sử trực tiếp.
- Không tuyên bố nhật ký bất biến tuyệt đối trước người có toàn quyền quản trị cơ sở dữ liệu.
- Chỉ ghi dữ liệu cá nhân đủ để truy vết; tránh nhân bản toàn bộ thông tin vào mọi nhật ký kỹ thuật.

### 13.10. Sao lưu và khôi phục

Đề xuất trước vận hành thật:

- Có lịch sao lưu dữ liệu và tệp, tách khỏi môi trường đang chạy.
- Đặt mục tiêu ban đầu là mất tối đa một ngày dữ liệu nếu dùng sao lưu hằng ngày; nếu cần chặt hơn phải đổi giải pháp.
- Xác định thời gian khôi phục có thể chấp nhận sau khi thử trên khối lượng thực tế; không cam kết số giờ khi chưa đo.
- Thử khôi phục vào môi trường riêng, kiểm tra đăng nhập, số lượng bản ghi, sổ kho, báo cáo và mở tệp.
- Giới hạn người có thể lấy bản sao lưu vì chứa thông tin liên hệ và lịch sử nội bộ.

## 14. Chống trùng và xử lý thao tác đồng thời

### 14.1. Chống trùng theo từng lớp

| Lớp | Việc cần làm |
|---|---|
| Giao diện | Chặn bấm lặp khi đang lưu, hiện trạng thái rõ |
| Yêu cầu máy chủ | Một thao tác có mã riêng; gửi lại nhận kết quả cũ |
| Cơ sở dữ liệu | Khóa duy nhất và ràng buộc nghiệp vụ |
| Giao dịch kho | Khóa dữ liệu liên quan, kiểm tra lại và ghi tất cả hoặc không ghi |
| Nhập tệp | Nhận diện phiên/tệp và khóa dữ liệu từng dòng |

Chỉ vô hiệu hóa nút lưu không đủ, vì người dùng có thể mở hai tab hoặc trình duyệt gửi lại yêu cầu sau lỗi mạng.

### 14.2. Chuẩn hóa mã

- Giữ giá trị gốc để đối chiếu, có giá trị chuẩn hóa để tìm và kiểm tra duy nhất.
- Cắt khoảng trắng ngoài, thống nhất chữ hoa/thường khi mã không phân biệt; xử lý ký tự Unicode theo quy tắc rõ ràng.
- Không tự bỏ mọi dấu gạch hoặc ký tự bên trong nếu chưa xác minh chúng không có ý nghĩa.
- Không ép vận đơn thành số và không áp một độ dài cứng cho mọi loại bưu gửi.
- Quy tắc chuẩn hóa có kiểm tra bằng dữ liệu mẫu, sau đó đối chiếu dữ liệu thật trước khi nhập hàng loạt.

### 14.3. Gửi lại cùng thao tác

Một mã thao tác gắn với người dùng, loại công việc và nội dung cần xử lý.

- Cùng mã và cùng nội dung: trả kết quả đã lưu, không tạo thêm bản ghi.
- Cùng mã nhưng nội dung khác: từ chối để tránh dùng nhầm mã cho một lần lưu mới.
- Chưa rõ máy chủ đã lưu hay chưa do mất mạng: tra lại trạng thái thao tác trước khi tạo yêu cầu mới.
- Thao tác hoàn tất được ghi cùng giao dịch dữ liệu để không có tình huống đã trừ kho nhưng chưa đánh dấu đã xử lý.

### 14.4. Hai người cùng sửa

Mỗi bản ghi có phiên bản. Khi lưu, máy chủ chỉ nhận thay đổi nếu phiên bản vẫn đúng bản người dùng đã mở.

Nếu đã có người lưu trước, người lưu sau được xem bản mới và phần thay đổi của mình. Không ghi đè âm thầm. Biểu mẫu đang nhập vẫn được giữ để người dùng đối chiếu.

### 14.5. Hai người cùng ghi nhận kho

- Khóa các mặt hàng theo thứ tự ổn định để giảm nguy cơ hai giao dịch chờ chéo.
- Kiểm tra tồn, quy đổi, kỳ mở và trạng thái phiếu trong cùng giao dịch.
- Chỉ một lần ghi nhận thành công cho một phiếu.
- Nếu một dòng không hợp lệ, hoàn tác toàn bộ giao dịch.
- Xử lý trường hợp xung đột/khóa bằng thông báo và thử lại có giới hạn; không thử vô hạn.
- Kiểm tra cả nhận lại, đảo phiếu, kiểm kê và ghi lùi ngày, không chỉ cấp phát hiện tại.

### 14.6. Sinh số phiếu

Sinh ở cơ sở dữ liệu bằng cơ chế chịu được đồng thời. Không dùng cách đọc số lớn nhất rồi cộng một ở trình duyệt.

Đề xuất mã dễ đọc như `XK-2026-000123`; hình thức cuối cùng được thống nhất khi làm biểu mẫu. Không hứa dãy số luôn liền tuyệt đối vì giao dịch lỗi có thể để lại khoảng trống mà không làm sai nghiệp vụ.

## 15. Hiệu năng và độ ổn định

### 15.1. Truy vấn và bảng dữ liệu

- Phân trang, lọc và sắp xếp phía máy chủ khi danh sách lớn.
- Lập chỉ mục theo ngày gửi, vận đơn, người gửi, phòng ban, ngày phiếu, mặt hàng và liên kết thường tra cứu.
- Tìm không dấu có chiến lược chỉ mục phù hợp, không quét mọi dòng theo mỗi lần gõ khi dữ liệu tăng.
- Không lấy toàn bộ tệp đính kèm cùng danh sách; chỉ tải khi mở chi tiết.
- Tránh truy vấn lặp từng dòng để lấy tên người/phòng ban.
- Chỉ lưu đệm dữ liệu theo cách không làm hai tài khoản thấy thông tin cũ sau khi ghi nhận nghiệp vụ.

### 15.2. Mục tiêu kiểm tra ban đầu

Đây là mục tiêu thiết kế để đo khi có bản chạy, chưa phải kết quả đạt được:

| Công việc | Mục tiêu tham khảo trên local |
|---|---|
| Mở danh sách phân trang | Khoảng 2 giây hoặc nhanh hơn với dữ liệu kiểm tra |
| Gợi ý danh bạ | Có kết quả sớm sau khi ngừng gõ, thường dưới 500 ms sau thời gian chờ tìm kiếm |
| Lưu một thư/phiếu thông thường | Khoảng 2 giây hoặc nhanh hơn, có phản hồi ngay khi bắt đầu |
| Xuất dữ liệu lớn | Có thông báo xử lý và giới hạn rõ; không treo trang |

Ghi cấu hình máy và khối lượng dữ liệu trong báo cáo đo. Nếu mục tiêu không đạt, xem truy vấn và cách tải trước khi thêm công nghệ mới.

### 15.3. Mất mạng và lỗi dịch vụ

- Giữ phần đã nhập trong màn hình còn mở khi lưu thất bại.
- Không báo thành công trước khi máy chủ xác nhận.
- Không tự trừ tồn ở trình duyệt rồi coi đó là kết quả chính thức.
- Nếu trạng thái lưu chưa rõ, kiểm tra mã thao tác như mục 14.3.
- Lỗi đọc có thể thử lại; lỗi ghi cần nhận diện thao tác để không ghi lặp.
- Không có chế độ nhập nghiệp vụ ngoại tuyến trong phạm vi đầu tiên.

## 16. Môi trường localhost và dữ liệu mẫu

### 16.1. Cấu hình local

- Chạy web bằng môi trường phát triển của Next.js.
- Chạy Supabase local để có cơ sở dữ liệu, Auth và Storage tại máy, theo [hướng dẫn Supabase local](https://supabase.com/docs/guides/local-development).
- Kiểm tra môi trường container tương thích trên Windows khi bắt đầu; chưa tự cài hoặc thay đổi hệ thống trong giai đoạn lập kế hoạch.
- Chỉ kết nối địa chỉ dịch vụ local trong giai đoạn phát triển đầu.
- Tài khoản và mật khẩu mẫu chỉ dùng ở local, không tái sử dụng cho môi trường thật.
- Kiểm thử khôi phục mật khẩu bằng công cụ nhận thư thử của môi trường local nếu cấu hình hỗ trợ; không gửi thư thử tới người thật.
- Không công khai cổng local ra Internet hoặc mạng ngoài nếu không có yêu cầu riêng.

### 16.2. Bộ dữ liệu mẫu

Đề xuất có dữ liệu đủ đa dạng để phát hiện lỗi công thức:

- Phòng ban NSHC, TCKT, QTRR và một số phòng ban mẫu bổ sung.
- Người gửi và người nhận vật tư có trường hợp trùng tên, chuyển phòng ban, ngừng sử dụng.
- Công ty nhận có nhiều người liên hệ và nhiều địa chỉ.
- Thư trong ít nhất hai năm dương lịch, nhiều tháng và mốc giao năm.
- Thư thường, hỏa tốc, có/không báo phát, trong/nước ngoài, thư từ/hàng hóa.
- Thư nháp, đã gửi, hủy, thiếu vận đơn, chưa có cước, tạm tính và đã xác nhận.
- Hóa đơn một vận đơn, nhiều vận đơn, thiếu phân bổ và có chênh lệch.
- Vật tư có đơn vị nguyên, đơn vị cho phép số lẻ và đóng gói có quy đổi.
- Tồn đầu, nhập, cấp, nhận lại một phần, kiểm kê, đảo phiếu và kỳ khóa.
- Trường hợp đủ hàng sát ngưỡng, thiếu hàng và ghi lùi ngày không hợp lệ.

Đề xuất bộ kiểm tra hiệu năng riêng khoảng 10.000 bưu gửi, 1.000 mục danh bạ, 200 mặt hàng và 20.000 dòng biến động kho. Các con số này là tải mẫu để đo, không phải hạn mức của ứng dụng hay dự báo dữ liệu thật.

Dùng tên, điện thoại và địa chỉ giả lập; đánh dấu rõ là dữ liệu thử. Không lấy danh bạ thật để làm dữ liệu seed.

### 16.3. Dựng lại và đặt lại dữ liệu

- Có cách dựng mới cơ sở dữ liệu từ migration và seed.
- Lệnh đặt lại chỉ chạy cho môi trường local/kiểm thử, có kiểm tra đích trước thao tác phá dữ liệu.
- Không có nút “xóa tất cả” dành cho môi trường thật trong giao diện thông thường.
- Bộ kiểm thử tự động dùng cơ sở dữ liệu riêng, không tác động phiên local người dùng đang xem.

### 16.4. Chuyển sang dữ liệu thật sau này

1. Hoàn tất kiểm thử bằng dữ liệu mẫu.
2. Nhận tệp người dùng cung cấp.
3. Kiểm tra mã hàng, đơn vị, quy đổi, số lượng và thông tin người nhận.
4. Chốt ngày bắt đầu quản lý và phạm vi dữ liệu cũ.
5. Nhập thử vào môi trường riêng, xuất lại để đối chiếu.
6. Người dùng kiểm tra số liệu mở sổ.
7. Chuẩn bị môi trường thật và sao lưu trước khi nạp.
8. Nạp dữ liệu đã chốt, xác nhận số lượng và báo cáo đầu kỳ.

Không mang dữ liệu mẫu sang môi trường thật và để lẫn với số liệu mở sổ.

## 17. Kế hoạch kiểm thử

### 17.1. Cách tổ chức

Kiểm thử theo rủi ro nghiệp vụ. Ưu tiên sự đúng đắn của số liệu, truy cập và thao tác đồng thời trước các chi tiết trang trí.

- Kiểm tra logic riêng cho công thức và chuẩn hóa quan trọng.
- Kiểm tra tích hợp cho cơ sở dữ liệu, giao dịch và chính sách truy cập.
- Kiểm tra trên trình duyệt cho luồng nhập, báo cáo và xử lý lỗi.
- Kiểm tra thủ công bằng bàn phím và ảnh chụp màn hình cho giao diện VFC.
- Báo cáo độc lập bằng skill QA khi có bản chạy; không coi việc viết kế hoạch kiểm thử là đã kiểm thử.

### 17.2. Nhóm kiểm tra thư gửi

| Mã | Tình huống | Kết quả cần đạt |
|---|---|---|
| TH-01 | Lưu nháp thiếu vận đơn/cước | Lưu được, không tính số thư đã gửi |
| TH-02 | Ghi nhận đã gửi thiếu thông tin bắt buộc | Chặn đúng trường, giữ nội dung đã nhập |
| TH-03 | Chọn Hàng hóa nhưng không khai nội dung | Chặn và hướng dẫn bổ sung |
| TH-04 | Chọn hỏa tốc + báo phát + nước ngoài | Lưu được đồng thời ba thuộc tính |
| TH-05 | Mã vận đơn trùng ở hai tab | Chỉ một bản ghi hợp lệ được tạo |
| TH-06 | Hai thư chưa có vận đơn | Cả hai hợp lệ, không coi giá trị trống là mã trùng |
| TH-07 | Chưa có cước và cước 0 đồng | Báo cáo phân biệt được |
| TH-08 | Một hóa đơn gồm nhiều vận đơn | Không bị chặn vì số hóa đơn lặp trên các thư |
| TH-09 | Sửa phòng ban hiện tại của người gửi | Báo cáo thư cũ giữ phòng ban đã lưu |
| TH-10 | Hủy thư đã phát sinh cước | Số lượng loại khỏi thư hợp lệ; cước không biến mất âm thầm |
| TH-11 | Sửa cước sau khi đã xuất báo cáo | Lưu lịch sử và báo cáo mới phản ánh giá trị cập nhật |
| TH-12 | Nhập cùng vận đơn khác hoa/thường/khoảng ngoài | Bắt trùng theo quy tắc chuẩn hóa |

### 17.3. Nhóm kiểm tra kho

| Mã | Tình huống | Kết quả cần đạt |
|---|---|---|
| KH-01 | Lưu phiếu nháp | Không thay đổi tồn |
| KH-02 | Nhập nhiều dòng hợp lệ | Toàn bộ phiếu, sổ và số dư cùng cập nhật |
| KH-03 | Một dòng phiếu cấp bị thiếu hàng | Không trừ bất kỳ dòng nào |
| KH-04 | Hai tài khoản cùng cấp lượng gần hết | Không phát sinh tồn âm |
| KH-05 | Bấm ghi nhận hai lần | Chỉ một lần tác động tồn |
| KH-06 | Gửi lại yêu cầu sau mất mạng | Trả kết quả cũ, không tạo phiếu mới |
| KH-07 | Nhận lại vượt lượng đã cấp còn lại | Bị chặn |
| KH-08 | Nhận lại hàng không dùng được | Không cộng vào tồn có thể cấp |
| KH-09 | Ghi lùi trước lần nhập đầu | Bị chặn nếu làm âm lịch sử |
| KH-10 | Đảo phiếu nhập sau khi hàng đã cấp | Kiểm tra lại và chặn nếu làm âm |
| KH-11 | Đảo cùng phiếu hai lần | Chỉ một phiếu đảo hợp lệ |
| KH-12 | Sửa số lượng phiếu đã ghi nhận trực tiếp | Bị chặn ở máy chủ/cơ sở dữ liệu |
| KH-13 | Ghi phiếu vào kỳ khóa | Bị chặn |
| KH-14 | Sửa kỳ trước ảnh hưởng kỳ khóa sau | Bị chặn hoặc yêu cầu mở lại đúng phạm vi |
| KH-15 | Đổi hệ số đóng gói sau giao dịch | Giao dịch cũ không đổi |
| KH-16 | Hai thao tác đồng thời trên kiểm kê | Không ghi điều chỉnh dựa số sổ đã lỗi thời |

### 17.4. Nhóm báo cáo và tệp

| Mã | Tình huống | Kết quả cần đạt |
|---|---|---|
| BC-01 | Báo cáo tháng và năm | Tổng các tháng khớp năm theo cùng quy tắc |
| BC-02 | Tỉ lệ một phòng ban | Mẫu số là công ty cùng phạm vi so sánh |
| BC-03 | Không có thư hợp lệ | Không chia 0, không hiện phần trăm sai |
| BC-04 | Kho qua ranh giới tháng/quý/năm | Cuối kỳ trước khớp đầu kỳ sau |
| BC-05 | Xuất Excel khi đang có bộ lọc | Dòng và tổng khớp báo cáo tương ứng |
| BC-06 | Số điện thoại/mã có 0 đầu | Giữ nguyên trong tệp xuất và nhập lại |
| BC-07 | Ô bắt đầu bằng ký tự công thức | Không thực thi nội dung người dùng như công thức |
| BC-08 | Nhập lại cùng tệp/phiên | Cảnh báo hoặc trả kết quả trước, không nhân đôi |
| BC-09 | Tệp sai định dạng/quá giới hạn | Từ chối an toàn, không ghi dở dữ liệu |
| BC-10 | Xuất nhiều trang khi có giao dịch mới | Tổng và chi tiết nhất quán tại mốc xuất |

### 17.5. Nhóm bảo mật

- Không đăng nhập vẫn gọi thẳng API đọc/sửa/xuất: phải bị từ chối.
- Có tài khoản Auth nhưng không phải thành viên app: phải bị từ chối.
- Thành viên đã bị ngừng hoạt động với phiên còn tồn tại: không tiếp tục đọc/ghi được.
- Thử gọi trực tiếp hàm ghi nhận, ghi sổ kho, sửa số dư và sửa lịch sử.
- Thử thay người thao tác bằng giá trị giả trong yêu cầu.
- Thử tải tệp khi chưa đăng nhập và thử đường dẫn tệp hết hạn.
- Kiểm tra khóa bí mật không nằm trong mã client hoặc tệp được công khai.
- Nhập ký tự HTML/script vào tên/ghi chú: hiển thị như văn bản, không chạy mã.
- Kiểm tra yêu cầu giả mạo và thao tác không đúng trạng thái.
- Kiểm tra cấu hình cache không làm lộ dữ liệu qua đăng xuất hoặc tài khoản không hợp lệ.
- Kiểm tra khôi phục mật khẩu và giới hạn thử đăng nhập trong môi trường phù hợp.

### 17.6. Nhóm giao diện VFC

- Không có màu mặc định ngoài quy chuẩn trong nút, lỗi, biểu đồ, liên kết và tiêu điểm.
- Logo đúng tỉ lệ, rõ, có khoảng thở; nền đăng nhập đúng ảnh.
- Thử độ tương phản ở trạng thái thường, chọn, focus và hover.
- Dùng được luồng chính chỉ bằng bàn phím.
- Không che nút lưu ở màn hình laptop thấp; cửa sổ xác nhận không vượt vùng hiển thị.
- Địa chỉ và tên dài không làm vỡ bảng.
- Thông báo lỗi nói được cần sửa gì, không có tên biến hoặc lỗi SQL.
- Zoom trình duyệt và cài đặt giảm chuyển động không làm luồng chính hỏng.

### 17.7. Bằng chứng và kết quả

Báo cáo kiểm thử ghi phiên bản mã nguồn, môi trường, dữ liệu mẫu, trường hợp thử, kết quả, ảnh/chỉ dấu lỗi và mức ảnh hưởng.

Lỗi làm sai tồn, lặp giao dịch, rò rỉ dữ liệu hoặc sai tổng báo cáo là lỗi chặn sử dụng thật. Sau khi sửa phải thử lại trường hợp lỗi và các luồng liên quan. Không đánh dấu đạt chỉ vì trang mở được.

## 18. Lộ trình triển khai

Không gán số ngày cố định khi chưa chạy thử môi trường và chưa có dữ liệu kho thật. Mỗi chặng có đầu ra và điều kiện chuyển tiếp cụ thể.

### Chặng 0. Chuẩn bị môi trường (mới ở v2.0)

Công việc: chọn đường dẫn mã nguồn ASCII (ADR-16); cài/kiểm tra Node, pnpm, Git, Docker (hoặc WSL2) và Supabase CLI; chạy thử `supabase start` và một trang Next.js rỗng; kiểm tra phông Encode Sans và tài sản VFC; tạo repo, `.gitignore`, `.env.example`, quét bí mật; ghi phiên bản vào `docs/van-hanh/moi-truong.md`.

Đầu ra: lệnh `db:start → dev → test` chạy được trên máy. Điều kiện chuyển tiếp: nếu Supabase local không ổn định, quyết định dùng dự án Supabase cloud riêng cho phát triển với dữ liệu mẫu (R-03).

### Chặng 1. Chốt đặc tả và bộ giao diện

Công việc:

- Dùng tài liệu này làm căn cứ; phân biệt yêu cầu đã chốt với đề xuất.
- Chuẩn hóa tên trường, trạng thái và công thức báo cáo.
- Tạo bộ màu, chữ, khoảng cách, nút, ô nhập, bảng và thông báo dùng chung.
- Dựng màn hình đăng nhập, danh sách thư, thêm thư, tồn kho và cấp phát bằng dữ liệu mẫu.
- Xem trên laptop và màn hình lớn; rà soát thương hiệu và câu chữ.

Bổ sung v2.0: dựng design token (24.3), thư viện thành phần (24.4), khung `PrintSheet`, tệp thông điệp tiếng Việt. Đầu ra: đặc tả làm việc, bộ thành phần và các màn hình mẫu chạy được. Điều kiện chuyển tiếp: luồng chính rõ và không còn xung đột về màu, cách đếm hoặc trạng thái.

### Chặng 2. Nền tảng local và dữ liệu

Công việc:

- Khởi tạo dự án và khóa bộ phiên bản tương thích.
- Dựng Supabase local, migration và seed.
- Tạo hai tài khoản mẫu, kiểm tra thành viên và chính sách cơ sở dữ liệu.
- Thiết lập lưu tệp riêng tư, lịch sử và cơ chế nhận diện thao tác lặp.
- Tạo bộ kiểm tra dữ liệu nền tảng.

Bổ sung v2.0: toàn bộ DDL 27.1–27.7, trigger bảo vệ, RLS, hàm `private.*`, `operation_requests`, pgTAP cho 4 danh tính. Đầu ra: chạy được từ hướng dẫn, đăng nhập local, dữ liệu mẫu dựng lại được. Điều kiện chuyển tiếp: người không hợp lệ không đọc/ghi được bằng truy cập trực tiếp.

### Chặng 3. Hoàn thiện thư gửi và danh bạ

Công việc:

- Thêm/sửa/nháp/hủy thư, các thuộc tính dịch vụ và hàng hóa.
- Tự điền người gửi/người nhận, thêm danh mục tại chỗ.
- Chống trùng vận đơn và sửa chồng phiên bản.
- Quản lý cước, hóa đơn gộp, điều chỉnh và tệp liên quan.
- Bộ lọc, chi tiết và lịch sử.

Bổ sung v2.0: nhân bản thư, nghi trùng mềm, ma trận sửa theo trạng thái (25.4), nhập vận đơn hàng loạt (F-05), in thư. Đầu ra: nhập liên tiếp được, có dữ liệu thật trong cơ sở dữ liệu local từ thao tác ứng dụng nhưng toàn bộ nội dung vẫn là mẫu. Điều kiện chuyển tiếp: các tình huống thư, danh bạ và trùng mã quan trọng đạt kiểm tra.

### Chặng 4. Hoàn thiện kho

Công việc:

- Danh mục hàng, đơn vị, quy đổi và tồn đầu.
- Nhập, cấp phát, nhận lại và kiểm kê.
- Ghi nhận nguyên phiếu, chống âm và chống tác động hai lần.
- Đảo phiếu, ghi lùi ngày và khóa kỳ.
- Tra cứu theo người, mặt hàng và chứng từ.

Bổ sung v2.0: thuật toán chương 28 (kiểm tra theo lịch sử, nhận lại, đảo, kiểm kê có watermark, khóa/mở kỳ), property test INV-1…9, in phiếu cấp phát/nhập. Đầu ra: sổ kho nhất quán, trả lời được ai nhận gì/bao nhiêu/khi nào. Điều kiện chuyển tiếp: kiểm tra đồng thời, lùi ngày, nhận lại và đảo phiếu đạt; sổ khớp số dư.

### Chặng 5. Báo cáo, nhập và xuất

Công việc:

- Báo cáo thư năm, tiền cước tháng/năm, theo người/phòng ban và tỉ lệ.
- Báo cáo kho tháng/quý/năm, cấp phát và biến động.
- Truy ngược số liệu nguồn.
- Tệp mẫu nhập, xem trước, báo lỗi và chống nhập lại.
- Excel xuất nhất quán với màn hình.

Bổ sung v2.0: nhập bảng kê cước (30.4), xuất qua Storage + URL ký (30.5), bộ dữ liệu vàng, tìm toàn cục, việc cần làm, kiểm tra toàn vẹn hằng đêm. Đầu ra: đối chiếu được bằng bộ dữ liệu mẫu đã biết trước kết quả. Điều kiện chuyển tiếp: không còn lệch công thức giữa chi tiết, tổng hợp và tệp.

### Chặng 6. Kiểm thử tổng thể và sửa lỗi

Công việc:

- Chạy kiểm thử nghiệp vụ, API, cơ sở dữ liệu, bảo mật và trình duyệt.
- Đo hiệu năng bằng bộ dữ liệu lớn hơn.
- Thử lỗi mạng và phiên hết hạn.
- Thử sao lưu và khôi phục gồm cả tệp.
- Rà soát giao diện VFC, bàn phím và nội dung tiếng Việt.
- Sửa lỗi rồi kiểm tra lại; lập báo cáo đạt/chưa đạt có bằng chứng.

Đầu ra: bản local đủ điều kiện cho người dùng dùng thử công việc bằng dữ liệu mẫu. Điều kiện chuyển tiếp: không còn lỗi chặn sử dụng hoặc dữ liệu.

### Chặng 7. Tiếp nhận dữ liệu kho thật

Chỉ bắt đầu khi người dùng cung cấp dữ liệu và cần chuyển sang giai đoạn này.

Công việc:

- Đối chiếu mã hàng, đơn vị, số tồn và ngày mở sổ.
- Chuẩn hóa, nhập thử, xuất lại và kiểm tra chênh lệch.
- Điều chỉnh phạm vi nếu thực tế có hàng theo lô/hạn dùng hoặc nhiều kho.
- Chốt bộ dữ liệu mở sổ và hướng dẫn người nhập.

Đầu ra: dữ liệu đã kiểm tra, tách khỏi môi trường mẫu. Điều kiện chuyển tiếp: số liệu mở sổ được đối chiếu xong, có bản sao lưu.

### Chặng 8. Chuẩn bị triển khai Vercel và Supabase Cloud

Đây là giai đoạn sau, không tự thực hiện trong lúc còn được yêu cầu chỉ thử localhost.

Công việc:

- Tạo môi trường thật tách local/kiểm thử.
- Cấu hình tên miền nếu có, HTTPS, khóa bí mật, địa chỉ quay về sau đăng nhập và gửi thư khôi phục.
- Đưa cấu trúc dữ liệu qua migration, tạo hai tài khoản thật và thiết lập bảo vệ đăng nhập.
- Kiểm tra chính sách cơ sở dữ liệu/tệp trên môi trường thật.
- Cấu hình sao lưu, nhật ký, cách phục hồi và theo dõi lỗi.
- Đối chiếu chi phí và hạn mức thực tế trước khi dùng.

Đầu ra: bản triển khai kiểm tra được, kế hoạch quay lại phiên bản trước và dữ liệu mở sổ phù hợp. Chỉ bắt đầu dùng thật sau khi hoàn tất các điều kiện nghiệm thu liên quan.

## 19. Điều kiện nghiệm thu

### 19.1. Thư gửi

- [ ] Có đủ trường thông tin được yêu cầu và quy tắc hàng hóa.
- [ ] Kết hợp được tốc độ, báo phát và phạm vi gửi.
- [ ] Nhập nhanh bằng gợi ý, có thêm mục tại chỗ.
- [ ] Lưu nháp, ghi nhận, sửa và hủy có lịch sử.
- [ ] Chống trùng vận đơn ở cơ sở dữ liệu, kể cả hai yêu cầu đồng thời.
- [ ] Phân biệt chưa có cước, tạm tính và đã xác nhận.
- [ ] Một hóa đơn gắn được nhiều vận đơn, không tính tiền hai lần.
- [ ] Thay danh bạ không làm đổi dữ liệu thư cũ.

### 19.2. Kho

- [ ] Xác định được người nhận, phòng ban, loại, lượng và thời điểm cấp.
- [ ] Phiếu nhiều dòng ghi tất cả hoặc không ghi.
- [ ] Không âm tồn khi hai người cùng thao tác hoặc khi ghi lùi ngày.
- [ ] Ghi nhận lặp không tác động tồn thêm lần nữa.
- [ ] Nhận lại có liên kết, không vượt số lượng và không nhập hàng hỏng vào tồn dùng được.
- [ ] Phiếu đã ghi nhận sửa sai qua cơ chế có dấu vết.
- [ ] Khóa kỳ và xử lý ảnh hưởng kỳ sau đúng quy tắc.
- [ ] Tồn theo sổ và số dư phục vụ vận hành khớp nhau.

### 19.3. Báo cáo và dữ liệu

- [ ] Xuất được sổ thư cả năm và tổng tiền tháng/năm.
- [ ] Thống kê đúng số bưu gửi theo cá nhân, phòng ban và tỉ lệ công ty.
- [ ] Có nhập, xuất, tồn tháng/quý/năm theo từng loại hàng.
- [ ] Báo cáo truy ngược được đến chứng từ nguồn.
- [ ] Excel khớp bộ lọc và không làm mất số 0 đầu của mã.
- [ ] Nhập lại cùng dữ liệu được nhận diện phù hợp.
- [ ] Dựng lại môi trường mẫu và khôi phục bản sao lưu thành công.

### 19.4. Bảo mật

- [ ] Chỉ hai tài khoản được chỉ định truy cập được dữ liệu dùng chung.
- [ ] Tắt đăng ký công khai và chặn tài khoản không phải thành viên.
- [ ] Mọi API, hàm, view và tệp liên quan đã được kiểm tra truy cập.
- [ ] Không lộ khóa quyền cao ở client hoặc kho mã nguồn.
- [ ] Không sửa trực tiếp sổ kho, số dư và nhật ký để né quy tắc.
- [ ] Có lịch sử thao tác quan trọng và phương án sao lưu/khôi phục.
- [ ] Bảo vệ đăng nhập thật và cấu hình môi trường thật được hoàn thiện trước khi vận hành trực tuyến.

### 19.5. Giao diện và phạm vi

- [ ] Dùng tài sản VFC, đúng tỉ lệ logo và nền đăng nhập.
- [ ] Các nút, trường nhập, thông báo và biểu đồ theo cùng bộ màu.
- [ ] Luồng chính dễ dùng bằng chuột và bàn phím trên máy tính.
- [ ] Câu chữ tiếng Việt rõ nghĩa, không lộ thuật ngữ triển khai.
- [ ] Không có lỗi bố cục chặn thao tác ở các màn hình máy tính đã chọn.
- [ ] Giai đoạn local chỉ dùng dữ liệu mẫu, không tự kết nối dữ liệu thật.
- [ ] Chưa mở rộng sang điện thoại khi chưa có yêu cầu.

Các ô trên là danh sách cần hoàn thành trong tương lai, không phải các kiểm tra đã đạt ở thời điểm lập tài liệu.

### 19.6. Chức năng bổ sung và quy trình (v2.0)

- [ ] In được phiếu cấp phát, phiếu nhập, biên bản kiểm kê, bảng kê thư tháng đúng mẫu 31.1.
- [ ] Tìm toàn cục, việc cần làm, nhân bản thư, nhập vận đơn hàng loạt, nhập bảng kê cước hoạt động theo đặc tả.
- [ ] Mọi mã lỗi ở 26.4 có test và có thông báo tiếng Việt qua tệp thông điệp.
- [ ] Chín bất biến INV-1…9 đạt trên bộ dữ liệu mẫu, bộ dữ liệu lớn và property test.
- [ ] Kiểm tra toàn vẹn hằng đêm chạy được và báo lên Tổng quan khi lệch.
- [ ] Không có khóa service role trong cấu hình web; RPC chỉ cấp quyền cho `authenticated`.
- [ ] Bộ dữ liệu vàng khớp từng con số tính tay.
- [ ] Ghi nhận số đo hiệu năng (PERF-01) cùng cấu hình máy.
- [ ] Tài liệu vận hành: thành viên, khôi phục đăng nhập, diễn tập khôi phục, xử lý lệch sổ (33.4).
- [ ] Các quyết định D-01…D-13 đã được xác nhận hoặc ghi rõ mặc định đang dùng.

## 20. Bàn giao và vận hành

### 20.1. Hồ sơ cần bàn giao khi hoàn tất build

- Mã nguồn và tệp khóa phiên bản phụ thuộc.
- Hướng dẫn cài môi trường và chạy localhost trên Windows.
- Tệp cấu hình mẫu không chứa bí mật.
- Migration, seed mẫu và cách dựng lại cơ sở dữ liệu kiểm thử.
- Tài liệu cấu trúc dữ liệu và các quy tắc nghiệp vụ quan trọng.
- Bộ quy chuẩn giao diện VFC và tài sản dùng cho web.
- Tệp Excel mẫu và hướng dẫn nhập/xuất.
- Hướng dẫn nghiệp vụ thư gửi, cấp phát, nhận lại, kiểm kê và sửa sai.
- Báo cáo kiểm thử, lỗi còn tồn tại và giới hạn đã biết.
- Hướng dẫn sao lưu, khôi phục và triển khai khi đến giai đoạn cloud.

### 20.2. Công việc định kỳ đề xuất

- Đối chiếu cước chưa xác nhận và thư chưa gắn hóa đơn.
- Kiểm tra vật tư dưới mức tối thiểu.
- Đối chiếu và khóa kỳ kho sau khi hoàn tất tháng.
- Kiểm tra kết quả sao lưu, thử khôi phục theo lịch phù hợp.
- Rà soát cập nhật bảo mật thư viện, Supabase và cấu hình triển khai.
- Ngừng kích hoạt tài khoản không còn sử dụng và rà soát liên kết/tệp còn được chia sẻ.

Không tự tạo lịch nhắc hoặc tác vụ gửi thông báo trong app chỉ từ danh sách đề xuất này.

### 20.3. Cập nhật ứng dụng

Trước khi nâng cấp có dữ liệu thật:

1. Sao lưu và xác nhận khả năng khôi phục.
2. Chạy migration trên môi trường thử.
3. Kiểm tra các luồng bị ảnh hưởng.
4. Triển khai theo thời điểm phù hợp.
5. Kiểm tra nhanh đăng nhập, thư, kho và báo cáo.
6. Nếu có sự cố, áp dụng phương án phục hồi đã chuẩn bị; thay mã nguồn không đồng nghĩa tự đảo được mọi migration dữ liệu.

## 21. Các giả định và điểm cần đối chiếu

Các điểm sau giúp bắt đầu với dữ liệu mẫu mà không trì hoãn công việc. Chỉ cần làm rõ trước khi triển khai phần phụ thuộc hoặc tiếp nhận dữ liệu thật.

| Nội dung | Phương án ban đầu | Khi nào cần đối chiếu |
|---|---|---|
| Số kho | Một kho | Khi nhận danh mục/tồn đầu thật |
| Loại hàng | Vật tư tiêu hao và đồ dùng cấp nội bộ | Trước khi đưa hàng cần lô/hạn dùng/serial vào quản lý |
| Đơn vị tiền | VND | Trước khi nhập hóa đơn/cước có ngoại tệ |
| Kỳ báo cáo | Lịch tháng/quý/năm dương lịch | Trước khi cần năm tài chính khác |
| Cách đếm thư | Một bưu gửi hợp lệ = một lượt | Trước nghiệm thu báo cáo |
| Cước mỗi vận đơn | Tổng tiền thực trả, tách tình trạng xác nhận | Khi đối chiếu mẫu hóa đơn thật |
| Hóa đơn chính | Một bưu gửi gắn một hóa đơn cước chính | Nếu có hóa đơn thay thế/điều chỉnh phức tạp |
| Giá trị tồn kho | Chưa là phạm vi bắt buộc | Khi người dùng cần theo dõi tiền tồn kho |
| Phòng ban | Tự gợi ý, lưu theo thời điểm nghiệp vụ | Khi nhập danh mục nhân sự thật |
| Nhận diện VFC | Mã màu lấy từ hai ảnh đã cung cấp | Khi có cẩm nang thương hiệu chính thức |
| Phông chữ | Một họ chữ Việt phù hợp, đề xuất Encode Sans | Khi dựng mẫu giao diện và kiểm tra tài sản/font |
| API Vietnam Post | Chưa tích hợp | Khi có nhu cầu và thông tin truy cập phù hợp |
| Tài khoản thật | Hai người, quyền nghiệp vụ như nhau | Trước triển khai cloud |
| Địa chỉ/mật khẩu local | Dữ liệu giả lập | Khi dựng môi trường; tuyệt đối không tái dùng làm tài khoản thật |
| Dữ liệu kho mở sổ | Người dùng cung cấp sau khi build | Sau kiểm thử local |

Không biến toàn bộ các điểm trên thành một vòng xin xác nhận trước khi làm. Các phần đã có thể thực hiện bằng dữ liệu mẫu tiếp tục theo kế hoạch.

## 22. Thứ tự bắt đầu build

Khi bắt đầu triển khai, thực hiện theo thứ tự:

0. Chặng 0: chốt đường dẫn ASCII, kiểm tra Docker/Supabase CLI/Node/pnpm, tạo repo và `.env.example`.
1. Kiểm tra thư mục dự án, hướng dẫn trong dự án, công cụ local và tài sản VFC.
2. Tạo cấu trúc dự án cùng cấu hình chạy local.
3. Dựng bộ giao diện VFC và màn hình đăng nhập trên máy tính.
4. Dựng cơ sở dữ liệu local, hai tài khoản mẫu và lớp bảo vệ truy cập.
5. Xây danh mục, danh bạ và toàn bộ luồng thư gửi.
6. Xây danh mục kho, nhập và cấp phát với giao dịch an toàn.
7. Bổ sung nhận lại, kiểm kê, đảo phiếu và khóa kỳ.
8. Hoàn thiện báo cáo, nhập/xuất và đối chiếu số liệu.
9. Kiểm thử độc lập, sửa lỗi và bàn giao bản local dùng dữ liệu mẫu.
10. Chuyển sang dữ liệu thật và triển khai cloud ở giai đoạn được yêu cầu tiếp theo.

Tài liệu này là căn cứ build và nghiệm thu. Mọi thay đổi phạm vi sau này cần cập nhật vào kế hoạch để giao diện, dữ liệu và kiểm thử tiếp tục dùng cùng một quy tắc.

---

# PHẦN B — ĐẶC TẢ KỸ THUẬT CHI TIẾT (BỔ SUNG TRONG PHIÊN BẢN 2.0)

Phần A (chương 1–22) giữ nguyên vai trò là đặc tả nghiệp vụ và phạm vi. Phần B biến các quy tắc đó thành thiết kế đủ chi tiết để bắt tay vào làm: quyết định kiến trúc, cấu trúc frontend, từng màn hình, hợp đồng backend, lược đồ cơ sở dữ liệu, thuật toán kho, báo cáo, nhập/xuất, chức năng bổ sung, quy trình phát triển và vận hành.

Quy ước: **[Chốt]** là quyết định thiết kế dùng để build, **[Đề xuất]** có thể đổi khi gặp dữ liệu thật, **[Cần xác nhận]** liệt kê ở chương 34 kèm phương án mặc định để không chặn công việc.

## 23. Quyết định kiến trúc (ADR rút gọn)

| Mã | Quyết định | Lý do | Hệ quả |
|---|---|---|---|
| ADR-01 | **RLS-first**: mọi truy cập dữ liệu trong luồng yêu cầu thông thường chạy bằng danh tính (JWT) của người dùng; **không dùng khóa service role** trong luồng này | Nếu mã máy chủ có lỗi, cơ sở dữ liệu vẫn chặn người không hợp lệ | Khóa service role chỉ có trong script vận hành (seed, thêm/thu hồi thành viên), không có trong biến môi trường của web |
| ADR-02 | Nghiệp vụ có giao dịch (thư gửi: ghi nhận/hủy; kho: mọi phiếu; nhập dữ liệu) chạy bằng **hàm PostgreSQL (RPC)**; TypeScript chỉ kiểm tra đầu vào, gọi hàm và dịch lỗi | Chống âm tồn, chống lặp và khóa kỳ phải nằm cùng giao dịch với dữ liệu | Logic kho được kiểm thử bằng pgTAP/SQL, không phụ thuộc giao diện |
| ADR-03 | Danh mục đơn giản (phòng ban, nhân sự, công ty, người nhận, địa chỉ, mặt hàng, nhóm, đơn vị, quy đổi) ghi **trực tiếp qua bảng dưới RLS** cộng trigger chuẩn hóa/phiên bản/nhật ký | Tránh viết hàm cho mỗi thao tác CRUD | Quyền ghi chỉ cấp cho thành viên hoạt động; không cấp quyền xóa cứng |
| ADR-04 | Đọc dữ liệu bằng **Server Components + view `security_invoker`**; bộ lọc, sắp xếp, trang nằm trên URL | URL chia sẻ/khôi phục được, không cần kho trạng thái client lớn | Mỗi màn hình danh sách có schema `searchParams` kiểm tra bằng Zod |
| ADR-05 | Ghi dữ liệu từ biểu mẫu bằng **Server Actions**; tải/xuất tệp bằng **Route Handlers** | Server Actions có kiểm tra nguồn gốc yêu cầu sẵn; tải tệp cần phản hồi dạng luồng/URL | Mọi action đều bắt đầu bằng `requireMember()` |
| ADR-06 | Mỗi lần mở biểu mẫu tạo **mã yêu cầu (idempotency key)**; giữ nguyên khi thử lại, đổi khi người dùng bắt đầu bản ghi mới | Chống lặp khi bấm đúp, hai tab, mất mạng | Bảng `operation_requests`, xem 26.5 |
| ADR-07 | Sổ biến động kho **chỉ thêm, không sửa/xóa**; có `stock_balances` để khóa đồng thời và `stock_period_snapshots` cho kỳ đã khóa | Truy vết đầy đủ và báo cáo nhanh | Trigger chặn UPDATE/DELETE trên sổ |
| ADR-08 | Tiền: `bigint` VND. Số lượng: `numeric(18,3)` cùng `qty_scale` theo mặt hàng. Ngày nghiệp vụ: `date`. Thời điểm hệ thống: `timestamptz` | Không sai số làm tròn, không lệch ngày do múi giờ | Ngày hiện tại của Việt Nam do **cơ sở dữ liệu** tính, không lấy từ đồng hồ trình duyệt |
| ADR-09 | Tìm không dấu bằng cột `search_text` sinh sẵn + `pg_trgm` | Gợi ý nhanh khi gõ, không quét toàn bảng | Hàm chuẩn hóa `private.vn_search()` xử lý cả `đ/Đ` |
| ADR-10 | Mỗi chứng từ lưu **bản chụp** (snapshot) tên, phòng ban, địa chỉ, mã/tên mặt hàng, hệ số quy đổi tại thời điểm nghiệp vụ | Sửa danh mục không làm đổi lịch sử | Báo cáo dùng bản chụp, danh mục chỉ để gợi ý |
| ADR-11 | Xuất Excel dựng ở máy chủ bằng một thư viện ghi `.xlsx`, **ghi tệp vào kho riêng tư rồi trả đường dẫn ký tạm thời** | Tránh giới hạn kích thước phản hồi của môi trường serverless và cho phép tải lại | Tệp xuất tự xóa sau thời hạn ngắn (đề xuất 24 giờ) |
| ADR-12 | In ấn bằng **CSS in (`@page`)** trên trình duyệt, không dựng PDF phía máy chủ ở giai đoạn đầu | Ít phụ thuộc, đủ cho phiếu A4/A5 | Mỗi phiếu in có route riêng `/print` |
| ADR-13 | Không lưu dữ liệu nghiệp vụ/cá nhân vào localStorage, sessionStorage hay IndexedDB. Sở thích giao diện (cột hiển thị, mật độ hàng) lưu ở bảng `user_preferences` | Phù hợp mục 4.4, dùng được trên nhiều máy | Không có chế độ ngoại tuyến |
| ADR-14 | Hợp đồng lỗi thống nhất `{ ok:false, code, message, fieldErrors?, details? }`; hàm SQL ném lỗi với **mã chữ in hoa** trong `message` và JSON trong `detail` | Giao diện dịch lỗi ổn định, không lộ lỗi SQL | Danh mục mã lỗi ở 26.4 |
| ADR-15 | Kim tự tháp kiểm thử: nhiều test SQL/đơn vị cho logic kho và báo cáo, ít test trình duyệt cho luồng chính | Lỗi đắt nhất nằm ở số liệu, không ở giao diện | Xem chương 32 |
| ADR-16 | Thư mục mã nguồn dùng **đường dẫn ASCII không dấu, không khoảng trắng** (ví dụ `D:\Projects\vfc-kho-van-thu`); thư mục hiện tại `D:\1. Gia Huy\2. Cá nhân\...` chỉ giữ làm nơi lưu tài liệu | Đường dẫn có dấu tiếng Việt/khoảng trắng dễ làm hỏng Docker bind mount, script và một số công cụ build trên Windows | Nếu vẫn muốn giữ đường dẫn cũ, thử toàn bộ chuỗi `db:start → dev → test` ở chặng 0 trước khi tiếp tục |

## 24. Frontend chi tiết

### 24.1. Cấu trúc thư mục dự án [Đề xuất]

```text
vfc-kho-van-thu/
├─ app/                                  # Next.js App Router
│  ├─ (auth)/login/ · reset-password/ · mfa/
│  ├─ (app)/                             # khu vực sau đăng nhập, layout có thanh bên
│  │  ├─ layout.tsx                      # kiểm tra thành viên, nạp cài đặt, thanh bên
│  │  ├─ page.tsx                        # Tổng quan
│  │  ├─ thu-gui/
│  │  │  ├─ page.tsx                     # danh sách
│  │  │  ├─ moi/page.tsx                 # thêm thư
│  │  │  ├─ [id]/page.tsx · sua/ · in/
│  │  │  ├─ hoa-don/ · hoa-don/[id]/
│  │  │  └─ nhap-bang-ke/page.tsx
│  │  ├─ kho/
│  │  │  ├─ ton-kho/ · the-kho/[itemId]/
│  │  │  ├─ nhap/ · cap-phat/ · nhan-lai/ · kiem-ke/ · khoa-ky/
│  │  │  └─ [loai]/[id]/in/              # in phiếu
│  │  ├─ bao-cao/thu-gui/ · kho/
│  │  ├─ danh-muc/[loai]/ · nhap-excel/
│  │  └─ cai-dat/ (tài khoản, hệ thống, nhật ký, sao lưu)
│  └─ api/ export/ · upload/ · health/   # Route Handlers
├─ components/ui/                        # thành phần nền (nút, ô nhập, hộp thoại)
├─ components/patterns/                  # DataTable, EntityPicker, LineItemsEditor...
├─ features/thu-gui/ · kho/ · danh-ba/ · bao-cao/ · nhap-xuat/
│  ├─ actions.ts      # Server Actions
│  ├─ queries.ts      # đọc dữ liệu (server)
│  ├─ schemas.ts      # Zod dùng chung client/server
│  └─ components/
├─ lib/ supabase/ (server.ts, client.ts) · auth/ · errors/ · format/ · idempotency/
├─ styles/ tokens.css · print.css
├─ supabase/ migrations/ · seed/ · tests/ (pgTAP)
├─ scripts/ (db-reset-guard, seed-perf, create-members, integrity-check)
├─ docs/ adr/ · nghiep-vu/ · van-hanh/
└─ tests/ unit/ · e2e/ · fixtures/
```

Tên route bằng tiếng Việt không dấu giúp địa chỉ trang dễ đọc với người dùng; tên thư mục kỹ thuật bằng tiếng Anh.

### 24.2. Bản đồ route

| Route | Màn hình | Kiểu | Ghi chú |
|---|---|---|---|
| `/login` | S-00 Đăng nhập | Client + Server Action | Không có đăng ký |
| `/` | S-02 Tổng quan | Server | Số liệu theo kỳ chọn |
| `/thu-gui` | S-10 Danh sách thư | Server + bộ lọc URL | Phân trang phía máy chủ |
| `/thu-gui/moi` | S-11 Thêm thư | Client form | Nhận `?nhanban=<id>` để nhân bản |
| `/thu-gui/[id]` | S-12 Chi tiết thư | Server | Có dòng thời gian lịch sử |
| `/thu-gui/hoa-don` · `/[id]` | S-13/S-14 | Server | Đối chiếu |
| `/thu-gui/nhap-bang-ke` | S-15 Nhập bảng kê cước | Client wizard | |
| `/kho/ton-kho` | S-20 Tồn kho | Server | |
| `/kho/the-kho/[itemId]` | S-21 Thẻ kho | Server | Số dư chạy |
| `/kho/nhap` · `/cap-phat` · `/nhan-lai` | S-22/23/24 | Danh sách + form | Form dùng `LineItemsEditor` |
| `/kho/kiem-ke` | S-25 | Client form | Có mốc `ledger_watermark` |
| `/kho/khoa-ky` | S-27 | Server | |
| `/bao-cao/thu-gui` · `/kho` | S-30/S-31 | Server | Xuất Excel qua `/api/export` |
| `/danh-muc/[loai]` | S-40 | Server + dialog | `loai` ∈ phong-ban, nhan-su, cong-ty, nguoi-nhan, dia-chi, mat-hang, nhom-hang, don-vi, dich-vu |
| `/nhap-excel` | S-41 | Client wizard | |
| `/cai-dat/*` | S-50…S-52 | Server | |

### 24.3. Mã thiết kế (design tokens) theo VFC

```css
:root {
  /* màu gốc — chỉ hai màu thương hiệu và trắng */
  --vfc-green: #14695C;
  --vfc-yellow: #FCAF17;
  --white: #FFFFFF;

  /* biến thể độ đậm/độ trong suốt của chính các màu trên (không phải màu mới) */
  --green-strong: color-mix(in srgb, var(--vfc-green) 75%, black);  /* chữ chính, tiêu đề */
  --green-tint-08: color-mix(in srgb, var(--vfc-green) 8%,  white); /* nền hàng xen kẽ, hover */
  --green-tint-14: color-mix(in srgb, var(--vfc-green) 14%, white); /* nền được chọn */
  --green-line:    color-mix(in srgb, var(--vfc-green) 28%, white); /* đường viền nhẹ */
  --yellow-tint:   color-mix(in srgb, var(--vfc-yellow) 18%, white);/* nền cảnh báo */

  --text: var(--green-strong);
  --text-muted: color-mix(in srgb, var(--vfc-green) 80%, white 0%); /* phải kiểm tra ≥ 4,5:1 */
  --focus-ring: 3px solid var(--vfc-yellow);   /* viền focus: vàng + đường trong xanh đậm để đủ tương phản trên nền trắng */
  --focus-ring-inner: 1px solid var(--green-strong);

  --space-1:4px; --space-2:8px; --space-3:12px; --space-4:16px; --space-6:24px; --space-8:32px;
  --radius: 6px;
  --control-h: 40px; --row-h: 44px; --row-h-compact: 36px;
  --font: "Encode Sans", system-ui, "Segoe UI", sans-serif;
}
@media (prefers-reduced-motion: reduce) { * { animation: none !important; transition: none !important; } }
```

Quy tắc dùng màu và trạng thái khi chỉ có xanh, vàng và trắng:

| Trạng thái | Biểu tượng | Nhãn chữ | Khung/nền | Ví dụ |
|---|---|---|---|---|
| Thành công | Dấu tích trong vòng tròn | “Đã…” | Nền `--green-tint-08`, viền xanh | “Đã lưu thư gửi.” |
| Thông tin | Chữ “i” trong vòng tròn | Không bắt buộc | Nền trắng, viền `--green-line` | Gợi ý nhập nhanh |
| Cảnh báo | Tam giác chấm than | “Lưu ý:” | Nền `--yellow-tint`, **viền vàng 2 px**, chữ xanh đậm (không chữ vàng) | Thư chưa có số điện thoại |
| Lỗi/bị chặn | Hình bát giác có dấu ✕ | “Chưa thực hiện được:” | Nền trắng, **viền xanh đậm 2 px kèm thanh vàng bên trái**, tiêu đề đậm | Không đủ tồn |
| Thao tác hủy/đảo | Biểu tượng thùng/mũi tên ngược + nhãn rõ việc | “Hủy thư”, “Đảo phiếu” | Nút phụ, đặt tách nút lưu, **luôn qua hộp xác nhận có lý do** | |
| Ngừng sử dụng | Biểu tượng gạch ngang | “Ngừng dùng” | Chữ nhạt hơn nhưng vẫn ≥ 4,5:1 | Mục danh bạ cũ |

Biểu đồ: tối đa 4 chuỗi; phân biệt bằng **sắc độ xanh, vàng, kiểu nét/ký hiệu điểm và nhãn trực tiếp**, luôn có bảng số liệu bên dưới hoặc nút “Xem dạng bảng”.

Không làm chế độ tối ở giai đoạn đầu. Mọi tổ hợp màu hiển thị cuối cùng phải được kiểm tra tỉ lệ tương phản và ghi vào `docs/van-hanh/kiem-tra-tuong-phan.md`.

### 24.4. Thư viện thành phần

**Thành phần nền (`components/ui`)**: Button (primary, secondary, ghost, danger-action theo bảng 3.5), IconButton (bắt buộc `aria-label`), TextField, TextArea, MoneyField, QuantityField, PhoneField, DateField, Select, Checkbox, Switch, RadioGroup, Dialog, Drawer, Tooltip, Toast, InlineAlert, Badge, Tabs, Pagination, Skeleton, Spinner, Breadcrumb.

**Thành phần mẫu (`components/patterns`)**:

| Thành phần | Hành vi bắt buộc |
|---|---|
| `MoneyField` | Nhập số nguyên VND, hiển thị phân cách nghìn `1.250.000`, không nhận số âm (trừ ô điều chỉnh có cờ riêng), phân biệt **trống** với **0** bằng nút “Chưa có cước” |
| `QuantityField` | Chặn số lẻ khi `qty_scale = 0`; số thập phân dùng dấu phẩy khi hiển thị, chấp nhận cả `,` và `.` khi gõ, chuẩn hóa trước khi gửi |
| `PhoneField` | Giữ nguyên chuỗi, cho `+`, khoảng trắng, dấu chấm; chuẩn hóa chỉ để tìm/so trùng |
| `DateField` | Gõ trực tiếp `dd/MM/yyyy` hoặc chọn lịch; mặc định “hôm nay (Việt Nam)” lấy từ máy chủ; chặn ngày tương lai theo trường |
| `Combobox` | Chuẩn WAI-ARIA combobox; mũi tên/Enter/Esc; tải gợi ý bất đồng bộ có hủy yêu cầu cũ; trạng thái đang tải/không kết quả/lỗi; không đổi thứ tự trong lúc người dùng đang di chuyển bằng phím |
| `EntityPicker` | `Combobox` cho Người gửi / Phòng ban / Công ty / Người nhận / Địa chỉ / Mặt hàng; mỗi dòng có chú thích phân biệt (phòng ban, công ty, điện thoại rút gọn); mục cuối luôn là “＋ Thêm …” mở hộp thoại thêm nhanh rồi quay lại với mục mới được chọn |
| `DataTable` | Chế độ thủ công (phân trang/lọc/sắp xếp phía máy chủ), tiêu đề dính, cột nhận diện dính, chọn cột hiển thị, mật độ hàng, hàng tổng do máy chủ tính, di chuyển hàng bằng phím, nhấn hàng mở ngăn chi tiết |
| `FilterBar` | Chip bộ lọc đang áp dụng, nút “Xóa bộ lọc”, “Lưu bộ lọc” (bảng `saved_views`), đồng bộ URL |
| `PeriodPicker` | Tháng / Quý / Năm / Khoảng ngày; hiển thị ngày đầu–cuối cụ thể |
| `StatusBadge` | Luôn gồm biểu tượng + chữ; ánh xạ trạng thái nghiệp vụ → kiểu hiển thị ở 24.3 |
| `ConfirmDialog` | Tiêu đề nêu việc, mô tả **tác động** (“Phiếu sẽ bị đảo, tồn tăng 10 ram”), ô lý do khi bắt buộc, nút xác nhận mang đúng tên việc, tiêu điểm đầu vào nút an toàn |
| `LineItemsEditor` | Bảng dòng vật tư nhập bằng bàn phím: Enter ở ô cuối thêm dòng mới, Ctrl+Backspace xóa dòng, dán nhiều dòng từ Excel, hiển thị tồn tham khảo và “còn lại sau cấp”, cảnh báo dòng trùng mặt hàng |
| `AttachmentUploader` | Chọn/kéo thả, kiểm tra loại và dung lượng trước khi gửi, thanh tiến trình, thử lại, quy trình `prepare → upload → confirm` (26.10) |
| `AuditTimeline` | Danh sách sự kiện “Ai · làm gì · khi nào · trước → sau”, gom theo ngày |
| `ImportWizard` | 5 bước: Chọn loại & tải mẫu → Tải tệp → Xem trước & lỗi → Xác nhận → Kết quả |
| `PrintSheet` | Khung A4/A5, đầu trang VFC, vùng chữ ký, số trang, không có thanh điều hướng khi in |
| `KpiLink` | Con số lớn + nhãn + đường dẫn tới danh sách đã lọc đúng điều kiện tính ra số đó |

### 24.5. Quản lý dữ liệu và biểu mẫu

- **Nguồn sự thật là máy chủ.** Không cập nhật lạc quan (optimistic UI) cho thư gửi, kho và tiền; chỉ hiện trạng thái “Đang lưu…” rồi cập nhật sau khi máy chủ xác nhận.
- **Biểu mẫu** dùng React Hook Form + Zod; schema đặt ở `features/*/schemas.ts` và được máy chủ chạy lại. Lỗi từ máy chủ ánh xạ ngược vào đúng trường qua `fieldErrors`.
- **Mã yêu cầu**: tạo khi biểu mẫu được mở (`crypto.randomUUID()` trong state của form), gửi kèm mọi lần bấm lưu. Khi lưu thành công hoặc người dùng chọn “Lưu và thêm tiếp”, tạo mã mới.
- **Tra cứu client** (combobox, tồn tham khảo) dùng TanStack Query với `staleTime` ngắn, hủy yêu cầu cũ bằng `AbortSignal`; không dùng để quyết định tính hợp lệ.
- **Lưu và thêm tiếp** (liên hệ WCAG 3.3.7 “nhập lại thông tin”): giữ người gửi, phòng ban, ngày gửi, loại bưu gửi và dịch vụ; xóa người nhận, vận đơn, cước, nội dung hàng. Các trường được giữ có nhãn “Giữ từ lần trước” kèm nút “Bỏ giữ”.
- **Thay đổi chưa lưu**: `beforeunload` + chặn điều hướng nội bộ bằng hộp thoại “Rời trang mà chưa lưu?”.
- **Hết phiên**: Server Action trả `AUTH_REQUIRED`; biểu mẫu mở hộp thoại đăng nhập lại **không rời trang**, giữ nguyên dữ liệu trong bộ nhớ trang; sau khi đăng nhập lại người dùng tự bấm lưu lại (không tự gửi).
- **Tự lưu nháp**: mặc định **tắt** ở giai đoạn đầu; chỉ có nút “Lưu nháp” (lưu vào cơ sở dữ liệu). Bật tự lưu là quyết định D-04 (chương 34).
- **Lỗi mạng**: giữ dữ liệu, hiện “Chưa lưu được. Thông tin bạn đã nhập vẫn được giữ lại.”, nút “Thử lại” dùng **cùng mã yêu cầu**.
- **Tab trùng lặp**: khi phát hiện phiên bản mới (`STALE_VERSION`), mở ngăn so sánh “Bản đang lưu ↔ Bản bạn sửa” theo từng trường để chọn.

### 24.6. Phím tắt

Chỉ bật phím tắt khi con trỏ không nằm trong ô nhập (trừ các tổ hợp có Ctrl), luôn có bảng “Phím tắt” mở bằng `?`.

| Phím | Tác dụng | Phạm vi |
|---|---|---|
| `/` | Đưa con trỏ vào ô tìm trong trang | Danh sách |
| `Ctrl+K` | Tìm toàn cục (thư theo vận đơn/người nhận, phiếu theo số, mặt hàng theo mã/tên, danh bạ) | Mọi trang |
| `Ctrl+S` | Lưu nháp (chặn lưu trang của trình duyệt chỉ trong biểu mẫu) | Biểu mẫu thư/phiếu |
| `Ctrl+Enter` | Lưu thư (thao tác lưu thông thường). **Không** áp dụng cho Ghi nhận phiếu kho: luôn qua hộp xác nhận | Biểu mẫu thư |
| `Esc` | Đóng hộp thoại/ngăn, đóng danh sách gợi ý | Mọi nơi |
| `↑ ↓ Enter` | Di chuyển/chọn trong danh sách gợi ý và hàng bảng | Combobox, bảng |
| `Alt+←` | Giữ nguyên là “quay lại” của trình duyệt, không gán lại | — |
| `?` | Mở bảng phím tắt | Mọi trang |

### 24.7. Bảng dữ liệu: hành vi chi tiết

- Cỡ trang 25/50/100; mặc định 50. Tổng số dòng và tổng tiền/số lượng **theo bộ lọc hiện tại** luôn hiển thị ở chân bảng.
- Sắp xếp mặc định: thư theo ngày gửi giảm dần rồi thời điểm tạo; phiếu theo ngày nghiệp vụ giảm dần.
- Cột có thể ẩn/hiện và đổi thứ tự; lưu vào `user_preferences`. Cột nhận diện (ngày + mã) luôn dính.
- Bộ lọc đã lưu (“Thư thiếu vận đơn”, “Cước tạm tính quá 30 ngày”…) có sẵn vài bộ mặc định tạo bằng seed.
- Hành động hàng loạt (chỉ khi đã chọn hàng): Xuất Excel dòng đã chọn, Gắn hóa đơn, Đặt tình trạng cước (Tạm tính → Đã xác nhận), Nhập vận đơn hàng loạt. **Không** có hủy/ghi nhận hàng loạt cho phiếu kho.
- Chọn “tất cả kết quả” (không chỉ trang hiện tại) có số đếm rõ ràng và xác nhận tác động.
- Trạng thái rỗng có hướng dẫn: “Chưa có thư gửi trong tháng này. Chọn Thêm thư gửi hoặc đổi khoảng thời gian.”

### 24.8. Định dạng hiển thị (vi-VN)

| Loại | Hiển thị | Ghi chú |
|---|---|---|
| Ngày | `25/11/2026` | Giờ dùng 24 giờ `14:30`, múi giờ `Asia/Ho_Chi_Minh` |
| Tiền | `1.250.000 ₫` | Cột tiền căn phải; không có phần lẻ |
| Số lượng | `12` hoặc `12,5` | Số chữ số lẻ theo `qty_scale` của mặt hàng |
| Phần trăm | `23,45%` | Hai chữ số lẻ; tổng 0 → “Chưa có dữ liệu” |
| Chưa biết / bằng 0 | “Chưa có” / `0 ₫` | Không dùng cùng một dấu cho hai trường hợp |
| Mã (vận đơn, điện thoại, hóa đơn) | Chuỗi, phông đơn cách (monospace) khi cần so mắt | Không định dạng thành số |

Dùng `Intl.NumberFormat('vi-VN')` và `Intl.DateTimeFormat('vi-VN', { timeZone: 'Asia/Ho_Chi_Minh' })`; thẻ `<html lang="vi">`.

### 24.9. Khả năng tiếp cận (WCAG 2.2 mức AA, áp dụng cho máy tính)

- Tương phản chữ ≥ 4,5:1, chữ lớn và thành phần giao diện ≥ 3:1 (đã có ở 3.6).
- **Focus không bị che** (2.4.11): tiêu đề dính và thanh hành động dính không được che ô đang focus; dùng `scroll-padding-top`.
- **Kích thước vùng bấm** (2.5.8): tối thiểu 24×24 px, thực tế dùng ≥ 32 px cho biểu tượng, 40 px cho nút.
- **Xác thực dễ tiếp cận** (3.3.8): cho dán mật khẩu, hỗ trợ trình quản lý mật khẩu, không dùng câu đố nhận thức.
- Mọi hộp thoại có `role="dialog"`, tiêu đề, bẫy tiêu điểm và trả tiêu điểm khi đóng.
- Thông báo lưu/lỗi dùng vùng `aria-live` (`polite` cho thành công, `assertive` cho lỗi chặn).
- Bảng dùng `<th scope>`; không dùng bảng để bố cục biểu mẫu.
- Không có nội dung chỉ hiện khi rê chuột.

### 24.10. Hiệu năng frontend

- Chủ yếu Server Components; chỉ biểu mẫu, combobox, hộp thoại, bảng có tương tác là Client Components.
- Biểu đồ nạp theo yêu cầu (`dynamic import`), chỉ ở trang Tổng quan/Báo cáo.
- Không đưa thư viện ghi Excel xuống trình duyệt.
- Phông Encode Sans nạp bằng `next/font` (tự lưu cùng ứng dụng, tập con Latin + Vietnamese), kiểm tra giấy phép khi dựng.
- Danh sách phân trang nên không cần cuộn ảo; riêng `LineItemsEditor` giới hạn 200 dòng/phiếu.
- Ngân sách tham khảo để đo: JS ban đầu của trang danh sách dưới ~200 KB nén; thời gian tương tác sau khi mở trang dưới 2 giây trên laptop thông thường với dữ liệu kiểm tra.

### 24.11. Xử lý lỗi và trạng thái chung

- `error.tsx` theo từng nhóm route: thông báo thân thiện + nút “Thử lại” + mã tham chiếu (request id) để tra nhật ký.
- `not-found.tsx` cho bản ghi không tồn tại hoặc không truy cập được (không phân biệt hai trường hợp để tránh lộ thông tin).
- Biểu ngữ trên cùng khi mất mạng: “Mất kết nối. Dữ liệu chưa lưu vẫn được giữ trên màn hình.”
- Skeleton cho danh sách và chi tiết; không dùng spinner toàn trang.

## 25. Đặc tả từng màn hình

Mỗi màn hình có đủ các trạng thái ở mục 4.6. Phần dưới chỉ nêu những gì riêng của màn hình.

### 25.1. S-00 Đăng nhập · S-01 Mật khẩu và bảo vệ đăng nhập

- Bố cục theo mục 3.4. Trường: Email, Mật khẩu (nút hiện/ẩn), liên kết “Quên mật khẩu?”.
- Sai thông tin: thông báo chung “Email hoặc mật khẩu chưa đúng.” (không cho biết email có tồn tại hay không). Quá số lần thử: “Thử lại sau ít phút.”
- Có tài khoản Auth nhưng **không phải thành viên hoạt động**: đăng xuất ngay và báo “Tài khoản này chưa được cấp quyền dùng ứng dụng.”
- Bước xác thực hai bước (khi bật): nhập mã 6 số, cho nhập mã khôi phục.
- Đổi mật khẩu: nhập mật khẩu hiện tại, mật khẩu mới (hiện quy tắc độ dài), xác nhận; đăng xuất các phiên khác sau khi đổi.
- Trang thiết lập xác thực hai bước: quét mã QR, nhập mã thử, **hiển thị mã khôi phục một lần** và yêu cầu xác nhận đã lưu.

### 25.2. S-02 Tổng quan

| Khối | Nội dung | Mở ra |
|---|---|---|
| Bộ chọn kỳ | Tháng này (mặc định) / Quý / Năm / Khoảng ngày | — |
| Thư gửi trong kỳ | Số bưu gửi hợp lệ; số nháp | S-10 đã lọc |
| Cước trong kỳ | Cước đã xác nhận; cước tạm tính; số thư chưa có cước | S-10 lọc theo tình trạng cước |
| **Việc cần làm** | Danh sách có số đếm: thư đã gửi quá N ngày chưa có vận đơn · cước tạm tính quá M ngày · thư chưa gắn hóa đơn · hóa đơn còn chênh lệch · phiếu kho nháp quá K ngày · kiểm kê dang dở · tháng kho chưa khóa · vật tư dưới mức tối thiểu | Danh sách đã lọc tương ứng |
| Xu hướng 12 tháng | Cột số thư và đường cước đã xác nhận (chỉ khi dữ liệu đủ ≥ 3 tháng); kèm “Xem dạng bảng” | S-30 |
| Hoạt động gần đây | 10 thư/phiếu mới nhất | Chi tiết |
| Cảnh báo toàn vẹn | Chỉ hiện khi kiểm tra đối chiếu sổ ↔ số dư phát hiện lệch (31.3) | Nhật ký kiểm tra |

Ngưỡng N, M, K nằm trong Cài đặt hệ thống (mặc định đề xuất: 3 ngày, 30 ngày, 14 ngày).

### 25.3. S-10 Danh sách thư gửi

- **Bộ lọc**: kỳ (theo ngày gửi), người gửi, phòng ban, công ty/người nhận (tìm không dấu), mã vận đơn (khớp chính xác hoặc chứa), trạng thái, loại bưu gửi, tốc độ, báo phát, trong/ngoài nước, tình trạng cước, tình trạng hóa đơn (chưa gắn / đã gắn / chênh lệch), “Chưa có vận đơn”.
- **Cột mặc định**: Ngày gửi · Người gửi · Phòng ban · Công ty/Người nhận · Mã vận đơn · Cước (kèm nhãn tình trạng) · Hóa đơn · Trạng thái. **Cột tùy chọn**: Loại, Tốc độ, Báo phát, Phạm vi, Địa chỉ, Ghi chú, Người tạo, Ngày tạo.
- **Chân bảng**: tổng số bưu gửi; tổng cước đã xác nhận; tổng cước tạm tính; số dòng chưa có cước.
- **Thao tác**: Thêm thư gửi · Xuất Excel (theo bộ lọc) · Nhập vận đơn hàng loạt · Gắn hóa đơn (dòng đã chọn) · Đặt tình trạng cước.
- **Hàng**: nhấn mở ngăn chi tiết bên phải (S-12 dạng rút gọn); menu “⋯”: Xem chi tiết, Sửa, Nhân bản, In, Hủy.
- Tìm nhanh trên ô duy nhất “Tìm vận đơn, người nhận, công ty…” (bộ gợi ý nhận dạng chuỗi giống mã vận đơn và chuyển sang khớp chính xác).

### 25.4. S-11 Thêm / Sửa thư gửi

Bố cục hai cột trên màn hình rộng, một cột khi hẹp; bên phải có khung **“Tóm tắt & kiểm tra”** luôn thấy được (danh sách trường còn thiếu, cảnh báo nghi trùng, trạng thái cước).

| Nhóm | Trường | Điều khiển | Bắt buộc khi “Lưu thư” | Mặc định / hành vi |
|---|---|---|---|---|
| Người gửi | Người gửi | `EntityPicker` nhân sự | Có | Gợi ý gần dùng; chọn xong tự điền phòng ban |
| | Phòng ban lúc gửi | `EntityPicker` phòng ban | Có | Từ nhân sự; sửa được; sửa không đổi danh mục |
| | Ngày gửi | `DateField` | Có | Hôm nay (giờ Việt Nam, lấy từ máy chủ); không tương lai |
| Bên nhận | Công ty/đơn vị | `EntityPicker` công ty (cho nhập tự do) | Một trong hai: công ty hoặc người nhận | Chọn công ty gợi ý người liên hệ và địa chỉ thường dùng |
| | Người nhận | `EntityPicker` người nhận | | Chọn xong điền điện thoại + địa chỉ |
| | Số điện thoại | `PhoneField` | Nên có (cảnh báo nhẹ) | Có thể để trống |
| | Địa chỉ | TextArea + chọn địa chỉ đã lưu | Có | Cho nhiều địa chỉ của cùng bên nhận |
| | Quốc gia | Select | Có | Việt Nam; bắt buộc ≠ Việt Nam khi “Nước ngoài” |
| | Khi đã sửa thông tin tự điền | Nút chọn: **Chỉ dùng cho lần gửi này** (mặc định) / **Cập nhật danh bạ** | | Theo 7.3 |
| Dịch vụ | Tốc độ | Nhóm chọn: Thường / Hỏa tốc | Có | Thường |
| | Có báo phát | Công tắc | | Tắt |
| | Phạm vi | Nhóm chọn: Trong nước / Nước ngoài | Có | Trong nước |
| | Loại bưu gửi | Nhóm chọn: Thư từ / Hàng hóa | Có | Thư từ |
| | Nội dung hàng hóa | TextArea | Có nếu Hàng hóa | Ẩn khi Thư từ |
| Vận đơn & cước | Mã vận đơn | Ô văn bản | Không | Kiểm tra trùng khi rời ô (gọi tra cứu), báo lỗi trùng kèm liên kết mở thư đã có |
| | Cước | `MoneyField` + “Chưa có cước” | Không | Chưa có cước |
| | Tình trạng cước | Nhóm chọn: Tạm tính / Đã xác nhận | Có nếu có số tiền | Tạm tính |
| | Hóa đơn | Chọn hóa đơn có sẵn hoặc “＋ Thêm hóa đơn” | Không | |
| Bổ sung | Ghi chú | TextArea | Không | |
| | Tệp đính kèm | `AttachmentUploader` | Không | Ảnh/PDF, giới hạn ở 26.10 |

**Nút cuối biểu mẫu** theo thứ tự Tab: `Lưu thư` (chính) · `Lưu và thêm tiếp` · `Lưu nháp` · `Hủy`.

**Kiểm tra nghi trùng mềm khi chưa có vận đơn** (không chặn): cùng người gửi + cùng ngày gửi + cùng người/công ty nhận + cùng loại bưu gửi. Hiện hộp “Có thể đã nhập thư này” kèm danh sách thư giống để người dùng chọn “Vẫn lưu” hoặc “Mở thư đã có”. Có vận đơn thì chặn cứng theo cơ sở dữ liệu.

**Ma trận được sửa theo trạng thái** (áp dụng cho S-11 và máy chủ):

| Nhóm trường | Nháp | Đã gửi | Đã hủy |
|---|---|---|---|
| Vận đơn, cước, tình trạng cước, hóa đơn, ghi chú, tệp | Sửa tự do | Sửa được; lưu lịch sử trước/sau; sửa cước đã xác nhận bắt buộc lý do | Chỉ ghi chú |
| Người gửi, phòng ban, ngày gửi, bên nhận, địa chỉ, loại/tốc độ/báo phát/phạm vi, nội dung hàng | Sửa tự do | **Chỉ qua “Sửa thông tin đã gửi”**: nhập lý do, cảnh báo ảnh hưởng báo cáo kỳ cũ, lưu trước/sau | Không |
| Trạng thái | Nháp → Đã gửi (“Lưu thư”) · Xóa nháp | Đã gửi → Đã hủy (có lý do) | Đã hủy → Đã gửi (khôi phục, có lý do, kiểm tra lại mọi điều kiện và trùng vận đơn) |

### 25.5. S-12 Chi tiết thư gửi

Đầu trang: mã nội bộ, mã vận đơn (nút sao chép), trạng thái, cước + tình trạng. Thân: các nhóm thông tin theo S-11 (chỉ đọc), khu **Hóa đơn** (liên kết S-14), khu **Điều chỉnh cước** (thêm khoản tăng/giảm có lý do), **Tệp đính kèm**, **Lịch sử** (`AuditTimeline`). Nút: Sửa · Sửa thông tin đã gửi · Nhân bản · In · Hủy thư.

### 25.6. S-13 Danh sách hóa đơn · S-14 Chi tiết và đối chiếu hóa đơn · S-15 Nhập bảng kê cước

- **S-13**: cột Đơn vị phát hành, Ký hiệu, Số hóa đơn, Ngày, Tổng tiền chứng từ, Số vận đơn gắn, Tổng cước đã phân bổ, **Chênh lệch**, Trạng thái. Lọc theo kỳ hóa đơn, còn chênh lệch, số hóa đơn.
- **S-14**: thông tin hóa đơn, bảng vận đơn thuộc hóa đơn, hàng tổng: *Tổng chứng từ − Tổng cước phân bổ = Chênh lệch*. Thao tác: Thêm vận đơn vào hóa đơn (tìm theo mã), Gỡ vận đơn, Ghi nguyên nhân chênh lệch (bắt buộc khi đánh dấu “Đã đối chiếu” mà còn lệch), Đánh dấu đã đối chiếu.
- **S-15** (xem 30.4): tải bảng kê Excel của Vietnam Post hoặc của người dùng, ánh xạ cột, xem trước khớp theo mã vận đơn, quyết định xử lý xung đột, ghi cước và gắn hóa đơn.

### 25.7. S-20 Tồn kho · S-21 Thẻ kho

- **S-20** cột: Mã · Tên · Nhóm · Quy cách · Đơn vị · **Tồn dùng được** · Mức tối thiểu · Cảnh báo (“Dưới mức tối thiểu”) · Mức dùng bình quân tháng (3 tháng) · Số ngày đủ dùng ước tính. Lọc: nhóm, dưới mức tối thiểu, đang dùng/ngừng dùng, “Có tồn = 0”. Hàng tổng **không** cộng khác đơn vị. Nút: Xuất Excel, Nhập kho, Cấp phát (đi thẳng với mặt hàng đã chọn).
- **S-21**: đầu trang thông tin mặt hàng; bảng theo thời gian: Ngày · Số phiếu · Loại · Đối tượng (người/phòng ban/nguồn) · Nhập · Xuất · **Số dư sau** · Ghi chú; lọc khoảng ngày; số dư đầu kỳ hiển thị ở dòng đầu. Nhấn số phiếu mở phiếu.

### 25.8. S-22 Phiếu nhập · S-23 Phiếu cấp phát · S-24 Nhận lại

**Khung chung của phiếu (S-22/23/24)**: thông tin chung (bảng dưới) + `LineItemsEditor`. Nút: `Ghi nhận phiếu` (chính, mở `ConfirmDialog` tóm tắt tác động) · `Lưu nháp` · `Hủy nháp`. Sau khi ghi nhận: phiếu chỉ đọc, có `In phiếu`, `Tạo phiếu đảo`, (cấp phát) `Nhận lại`.

| Trường (cấp phát S-23) | Điều khiển | Bắt buộc | Ghi chú |
|---|---|---|---|
| Số phiếu | Chỉ đọc | — | Sinh khi lưu nháp/ghi nhận (14.6) |
| Người nhận | `EntityPicker` nhân sự | Có | Tự điền phòng ban |
| Phòng ban lúc cấp | `EntityPicker` | Có | Bản chụp lưu vào phiếu |
| Ngày cấp | `DateField` | Có | Hôm nay; cho lùi trong kỳ mở |
| Giờ cấp | Ô giờ | Không | Có công tắc “Chưa rõ giờ” |
| Mục đích | Ô văn bản + gợi ý gần dùng | Không | |
| Ghi chú / tệp | | Không | |

| Cột dòng vật tư | Ghi chú |
|---|---|
| Mặt hàng | `EntityPicker` theo mã/tên; chỉ mặt hàng đang dùng |
| Số lượng nhập | Theo `qty_scale`; |
| Đơn vị nhập | Mặc định đơn vị cơ sở; có đóng gói nếu đã khai báo quy đổi |
| Quy đổi ra đơn vị cơ sở | Chỉ đọc, hiển thị “= 10 ram” (máy chủ tính lại khi ghi nhận) |
| Tồn tham khảo · Còn lại sau cấp | Chỉ đọc (S-23); đổi màu/biểu tượng cảnh báo khi < 0, **không chặn ở giao diện** vì máy chủ mới là nơi kiểm tra cuối |
| Ghi chú dòng | Tùy chọn |

Khác biệt riêng:
- **S-22 Nhập kho**: thay “Người nhận” bằng **Nguồn nhập/Nhà cung cấp** (văn bản tự do + gợi ý), thêm **Số chứng từ gốc** (tùy chọn); không có “tồn sau”.
- **S-24 Nhận lại**: chọn **người trả** → hệ thống liệt kê các dòng cấp phát còn lượng chưa trả; mỗi dòng nhập số lượng trả, **tình trạng (Dùng được / Không dùng được)**, cách xử lý khi không dùng được (Hủy bỏ / Sửa chữa / Giữ chờ xử lý) và ghi chú. Mỗi dòng hiển thị “Đã cấp · Đã trả · Còn lại”.

### 25.9. S-25 Kiểm kê · S-26 Điều chỉnh và đảo phiếu · S-27 Khóa kỳ

- **S-25**: Bước 1 chọn ngày và phạm vi (toàn kho / nhóm / danh sách mặt hàng); Bước 2 “Chụp số sổ” (lưu `book_qty` và mốc `ledger_watermark`); Bước 3 nhập số thực tế (bàn phím nhập nhanh, mỗi dòng Enter xuống dòng); Bước 4 xem chênh lệch, **bắt buộc lý do với dòng lệch**; Bước 5 “Ghi nhận điều chỉnh”. Nếu từ lúc chụp có biến động mới của các mặt hàng liên quan, máy chủ trả `COUNT_OUTDATED` và giao diện đề xuất “Chụp lại số sổ cho X mặt hàng” (giữ số thực tế đã nhập).
- **S-26 Đảo phiếu**: mở từ phiếu đã ghi nhận. Hiển thị phụ thuộc (nhận lại, phiếu sau phụ thuộc), kiểm tra trước **“Sau khi đảo, tồn của … sẽ còn …”**, nhập lý do, xác nhận. Nếu bị chặn, nêu cụ thể phiếu cần xử lý trước (liên kết).
- **S-27 Khóa kỳ**: danh sách tháng, trạng thái Mở/Đã khóa, nút **Khóa tháng** (kiểm tra: tháng trước đã khóa, không còn nháp trong tháng, đối chiếu sổ ↔ số dư đạt) và **Mở lại** (chỉ tháng khóa gần nhất, lý do bắt buộc, hiển thị các kỳ/báo cáo bị ảnh hưởng).

### 25.10. S-30 Báo cáo thư gửi · S-31 Báo cáo kho

Mỗi báo cáo có: `PeriodPicker`, bộ lọc riêng, bảng, hàng tổng, dòng “Cách tính” (mở/đóng) nêu công thức, dòng “Dữ liệu lấy lúc hh:mm dd/MM/yyyy”, nút `Xuất Excel`, và **mọi con số tổng hợp là liên kết** sang danh sách nguồn (9.6).

| Mã | Báo cáo | Dạng hiển thị |
|---|---|---|
| BC-T1 | Sổ thư gửi cả năm | Bảng chi tiết theo 9.2 |
| BC-T2 | Chi phí gửi theo tháng/năm | Bảng 12 tháng × (số thư, cước đã xác nhận, tạm tính, chưa có cước, điều chỉnh) + biểu đồ cột |
| BC-T3 | Thư theo người gửi | Bảng + xếp hạng; chọn một người để xem từng thư |
| BC-T4 | Thư theo phòng ban và tỉ lệ công ty | Bảng (số thư, %, cước) + biểu đồ cột ngang; mẫu số theo 9.3 |
| BC-T5 | Theo công ty/nơi nhận | Số thư và cước theo công ty nhận, 20 công ty đầu |
| BC-T6 | Đối chiếu hóa đơn | Theo 25.6 |
| BC-T7 | Thư thiếu vận đơn/cước/hóa đơn | Bộ lọc đã định sẵn của S-10 |
| BC-T8 | Cước phát sinh từ bản ghi đã hủy | Bảng riêng, không cộng vào số thư hợp lệ |
| BC-K1 | Tồn hiện tại | 9.5 |
| BC-K2 | Nhập – Xuất – Tồn (tháng/quý/năm) | Theo từng mặt hàng; tồn đầu, nhập, cấp, nhận lại, điều chỉnh, tồn cuối |
| BC-K3 | Cấp phát theo người/phòng ban | Đã cấp, nhận lại (dùng được/không), cấp ròng |
| BC-K4 | Cấp phát theo mặt hàng | Ai nhận, khi nào, bao nhiêu, số phiếu |
| BC-K5 | Thẻ kho một mặt hàng | S-21 |
| BC-K6 | Kiểm kê | Số sổ – thực tế – chênh lệch – phiếu xử lý |
| BC-K7 | Mức dùng và cảnh báo hết hàng | Mức dùng bình quân, số ngày đủ dùng, danh sách dưới tối thiểu |
| BC-K8 | Hàng nhận lại không dùng được | Tình trạng xử lý |

### 25.11. S-40 Danh mục

Một khung dùng chung cho các loại danh mục: bảng + ô tìm + lọc “Đang dùng/Ngừng dùng”; thêm/sửa trong `Drawer`; không có nút xóa cứng, chỉ **Ngừng dùng** (khi đã có tham chiếu) hoặc **Xóa** (khi chưa từng được dùng, có xác nhận). Mỗi loại có đủ trường ở chương 7 và 8.2. Riêng:
- **Nhân sự**: lịch sử phòng ban (ngày hiệu lực); đổi phòng ban tạo dòng lịch sử mới, **không** đổi thư/phiếu cũ.
- **Công ty/người nhận/địa chỉ**: xem được “Số thư đã gửi” và 5 thư gần nhất; nút **Hợp nhất** (31.9).
- **Mặt hàng**: tab Quy đổi (đóng gói), tab Thẻ kho, cờ cho số lẻ + số chữ số lẻ, nút “Ngừng dùng”. Khóa đổi đơn vị cơ sở khi đã có giao dịch (8.3).
- **Dịch vụ (thư gửi)**: danh sách giá trị cho Tốc độ, Phạm vi, Loại bưu gửi với nhãn hiển thị có thể đổi mà **không đổi mã lưu**; chỗ để sau này ánh xạ sang mã dịch vụ chính thức của Vietnam Post (6.3).

### 25.12. S-41 Nhập Excel · S-50 Cài đặt và tài khoản · S-51 Nhật ký thao tác · S-52 Sao lưu và xuất dữ liệu

- **S-41**: `ImportWizard` theo chương 30.
- **S-50**: *Tài khoản* (đổi mật khẩu, bảo vệ đăng nhập, đăng xuất mọi nơi), *Hệ thống* (ngày bắt đầu quản lý kho, tiền tố số phiếu, ngưỡng cảnh báo của “Việc cần làm”, số dòng mặc định/trang, định dạng hiển thị), *Giao diện* (mật độ hàng, cột mặc định). Không có màn hình thêm/xóa thành viên (làm bằng script vận hành, 33.4).
- **S-51**: bảng nhật ký lọc theo thời gian, người thao tác, loại đối tượng, hành động; mở một dòng xem trước/sau.
- **S-52**: nút “Xuất toàn bộ dữ liệu (nhiều trang tính)” và “Xuất sổ kho + sổ thư” để người dùng giữ một bản đối chiếu độc lập; hiển thị kết quả kiểm tra đối chiếu gần nhất; hướng dẫn sao lưu/khôi phục dạng liên kết tới tài liệu vận hành.

## 26. Backend chi tiết

### 26.1. Các lớp và luồng một yêu cầu ghi

```text
Trình duyệt ── (Server Action + mã yêu cầu) ──▶ Next.js máy chủ
   1. requireMember(): xác thực phiên bằng Auth (getUser/getClaims), kiểm tra thành viên hoạt động
   2. Zod: kiểm tra và chuẩn hóa đầu vào
   3. Gọi RPC bằng client mang JWT người dùng (KHÔNG dùng service role)
        ──▶ PostgreSQL: rpc_*()  [một giao dịch]
              a. private.assert_member()
              b. operation_requests: nhận diện lặp (26.5)
              c. khóa hàng, kiểm tra điều kiện, ghi dữ liệu + nhật ký
              d. trả { ok, data } hoặc ném lỗi có mã
   4. Dịch lỗi → { ok:false, code, message, fieldErrors }
   5. revalidatePath/Tag cho trang liên quan
```

Ba lớp kiểm tra có chủ ý trùng lặp: Zod (phản hồi nhanh, thông báo thân thiện) → RPC (quy tắc nghiệp vụ, khóa dữ liệu) → ràng buộc bảng (CHECK, UNIQUE, FK, trigger — lớp cuối cùng không thể vượt qua).

### 26.2. Xác thực, thành viên và CSRF

- Client Supabase phía máy chủ dùng `@supabase/ssr`, cookie `httpOnly`, `secure` khi chạy HTTPS, `SameSite=Lax`.
- Trên máy chủ dùng `getUser()` hoặc `getClaims()` để xác thực; **không** dựa vào `getSession()` làm căn cứ bảo vệ.
- Tệp `middleware`/`proxy` (tên tùy phiên bản Next.js) chỉ để **làm mới phiên** và chuyển hướng trải nghiệm; **không** là lớp kiểm tra truy cập duy nhất. Kiểm tra thực sự nằm ở `requireMember()` trong từng Server Action/Route Handler/trang dữ liệu và ở RLS.
- `requireMember()` trả về `{ userId, displayName }` hoặc ném `AUTH_REQUIRED` / `NOT_MEMBER`; cache theo yêu cầu (React `cache`) để không gọi lặp.
- Server Actions đã kiểm tra nguồn gốc yêu cầu; **Route Handlers POST** phải tự kiểm tra tiêu đề `Origin` khớp miền ứng dụng và dùng cookie `SameSite`.
- Tiêu đề bảo mật: CSP chặt (chỉ cho nguồn của ứng dụng, Supabase và phông tự lưu), `X-Content-Type-Options: nosniff`, `Referrer-Policy: strict-origin-when-cross-origin`, `frame-ancestors 'none'`, `Permissions-Policy` rỗng cho tính năng không dùng. Kiểm tra CSP không làm hỏng đăng nhập, tải tệp và in.

### 26.3. Danh mục hàm nghiệp vụ (hợp đồng RPC)

Tên hàm trong cơ sở dữ liệu có tiền tố `rpc_` ở schema `public`, `revoke execute … from public, anon`, chỉ `grant … to authenticated`; bên trong luôn gọi `private.assert_member()`.

| Hàm | Đầu vào chính | Kết quả | Mã lỗi có thể có | Lặp an toàn | Nhật ký |
|---|---|---|---|---|---|
| `rpc_shipment_save_draft` | dữ liệu thư, `request_key`, `version?` | `{id, code, version}` | VALIDATION, STALE_VERSION, DUPLICATE_TRACKING | Có | Có |
| `rpc_shipment_post` | `id`, `version`, dữ liệu cuối | thư đã ghi nhận | VALIDATION, DUPLICATE_TRACKING, STALE_VERSION, FUTURE_DATE | Có | Có |
| `rpc_shipment_update_sent` | `id`, `version`, thay đổi, `reason` | bản mới | STALE_VERSION, VALIDATION, REASON_REQUIRED | Có | Có (trước/sau) |
| `rpc_shipment_set_logistics` | `id`, `version`, vận đơn, cước, tình trạng cước, hóa đơn | bản mới | DUPLICATE_TRACKING, COST_INVALID, REASON_REQUIRED | Có | Có |
| `rpc_shipment_bulk_set_tracking` | danh sách `{id, tracking}` | kết quả từng dòng | DUPLICATE_TRACKING | Có | Có |
| `rpc_shipment_cancel` | `id`, `version`, `reason`, `kind` | thư đã hủy | ALREADY_CANCELLED, REASON_REQUIRED | Có | Có |
| `rpc_shipment_restore` | `id`, `reason` | thư đã khôi phục | DUPLICATE_TRACKING, VALIDATION | Có | Có |
| `rpc_shipment_delete_draft` | `id` | — | NOT_DRAFT | Có | Có |
| `rpc_shipment_add_adjustment` | `id`, số tiền có dấu, lý do, loại | khoản điều chỉnh | VALIDATION | Có | Có |
| `rpc_invoice_save` | dữ liệu hóa đơn | hóa đơn | DUPLICATE_INVOICE, STALE_VERSION | Có | Có |
| `rpc_invoice_link_shipments` | `invoice_id`, danh sách thư | số thư gắn | SHIPMENT_NOT_SENT, ALREADY_LINKED | Có | Có |
| `rpc_invoice_reconcile` | `invoice_id`, `note` | trạng thái | DIFFERENCE_NOTE_REQUIRED | Có | Có |
| `rpc_stock_save_draft` | loại phiếu, thông tin, các dòng | `{id, doc_no, version}` | VALIDATION, ITEM_INACTIVE, QTY_SCALE_INVALID, UNIT_NOT_CONVERTIBLE | Có | Có |
| `rpc_stock_post` | `id`, `version` | phiếu đã ghi nhận + tồn sau | INSUFFICIENT_STOCK, NEGATIVE_HISTORY, PERIOD_LOCKED, DOC_NOT_DRAFT, BEFORE_START_DATE | Có | Có |
| `rpc_stock_cancel_draft` | `id` | — | DOC_NOT_DRAFT | Có | Có |
| `rpc_stock_reverse` | `id`, `reason` | phiếu đảo | DOC_ALREADY_REVERSED, REVERSE_BLOCKED_DEPENDENCY, NEGATIVE_HISTORY, PERIOD_LOCKED | Có | Có |
| `rpc_stock_return_post` | người trả, các dòng trả | phiếu nhận lại | RETURN_EXCEEDS_ISSUED, PERIOD_LOCKED | Có | Có |
| `rpc_count_create` | ngày, phạm vi | kiểm kê + số sổ + `watermark` | PERIOD_LOCKED | Có | Có |
| `rpc_count_save_lines` | `id`, số thực tế, lý do | — | — | Có | Có |
| `rpc_count_refresh_book` | `id`, danh sách mặt hàng | số sổ mới | — | Có | Có |
| `rpc_count_post` | `id`, `version` | phiếu điều chỉnh | COUNT_OUTDATED, REASON_REQUIRED, PERIOD_LOCKED, NEGATIVE_HISTORY | Có | Có |
| `rpc_period_close` | `period_month` | kết quả đối chiếu | PREV_PERIOD_OPEN, DRAFTS_IN_PERIOD, INTEGRITY_MISMATCH | Có | Có |
| `rpc_period_reopen` | `period_month`, `reason` | — | NOT_LATEST_CLOSED, REASON_REQUIRED | Có | Có |
| `rpc_import_stage` | loại, tệp đã tải lên, `request_key` | `batch_id`, tóm tắt | FILE_REJECTED, IMPORT_INVALID | Có | Có |
| `rpc_import_commit` | `batch_id`, tùy chọn xử lý | kết quả | IMPORT_INVALID, BATCH_ALREADY_COMMITTED | Có | Có |
| `rpc_merge_contacts_preview` / `rpc_merge_contacts` | nguồn, đích | danh sách bị ảnh hưởng / kết quả | — | Có | Có |
| `rpc_report_*` | kỳ, bộ lọc | một `jsonb` hoặc tập dòng có giới hạn | — | — | Không |
| `rpc_export_*` | kỳ, bộ lọc | một `jsonb` nhất quán một mốc | EXPORT_TOO_LARGE | — | Có (xuất nhạy cảm) |
| `rpc_search_global` | chuỗi, giới hạn | nhóm kết quả | — | — | Không |

Việc **thêm/xóa thành viên** và **đặt lại dữ liệu mẫu** không có RPC; làm bằng script vận hành với khóa riêng (33.4).

### 26.4. Danh mục mã lỗi và cách hiển thị

Hàm SQL ném lỗi dạng: `raise exception 'INSUFFICIENT_STOCK' using detail = '{"item_code":"A4","available":8,"requested":10,"unit":"ram"}'`. Lớp TypeScript dựng thông báo tiếng Việt từ mã và `detail`.

| Mã | Thông báo hiển thị (mẫu) | Giao diện xử lý |
|---|---|---|
| AUTH_REQUIRED | “Phiên đăng nhập đã hết. Hãy đăng nhập lại; thông tin đang nhập vẫn được giữ.” | Hộp thoại đăng nhập lại |
| NOT_MEMBER | “Tài khoản này chưa được cấp quyền dùng ứng dụng.” | Đăng xuất |
| VALIDATION | Theo từng trường | Gắn vào ô, focus lỗi đầu tiên |
| DUPLICATE_TRACKING | “Mã vận đơn này đã có trong danh sách.” + liên kết mở thư | Lỗi ở ô vận đơn |
| DUPLICATE_INVOICE | “Hóa đơn này đã được nhập (số …, ngày …).” | Mở hóa đơn đã có |
| STALE_VERSION | “Thông tin này vừa được cập nhật ở nơi khác. Hãy xem bản mới trước khi lưu.” | Ngăn so sánh |
| IDEMPOTENCY_CONFLICT | “Yêu cầu này đã được dùng cho nội dung khác. Hãy mở lại biểu mẫu và thử lại.” | Tạo mã mới sau xác nhận |
| FUTURE_DATE | “Ngày gửi không thể sau hôm nay.” | Lỗi ở ô ngày |
| REASON_REQUIRED | “Hãy ghi lý do.” | Ô lý do trong hộp xác nhận |
| INSUFFICIENT_STOCK | “Chỉ còn 8 ram giấy A4; bạn đang cấp 10 ram.” (liệt kê từng mặt hàng thiếu) | Đánh dấu dòng, không trừ dòng nào |
| NEGATIVE_HISTORY | “Không thể ghi vào ngày 05/11: tới ngày đó chưa đủ tồn (thiếu 5 chiếc từ 05/11 đến 09/11).” | Gợi ý đổi ngày |
| PERIOD_LOCKED | “Tháng 10/2026 đã khóa. Mở lại tháng này hoặc ghi vào kỳ hiện tại.” | Nút tới S-27 |
| BEFORE_START_DATE | “Ngày này trước ngày bắt đầu quản lý kho (…).” | Lỗi ở ô ngày |
| DOC_NOT_DRAFT | “Phiếu này đã được ghi nhận trước đó. Đang mở phiếu đã lưu.” | Chuyển tới phiếu |
| DOC_ALREADY_REVERSED | “Phiếu này đã được đảo bằng phiếu …” | Liên kết |
| REVERSE_BLOCKED_DEPENDENCY | “Cần xử lý trước các phiếu: … (nhận lại / cấp phát đã dùng hàng nhập).” | Danh sách liên kết |
| RETURN_EXCEEDS_ISSUED | “Chỉ còn nhận lại được tối đa 3 cái cho dòng này.” | Lỗi ở dòng |
| QTY_SCALE_INVALID | “Mặt hàng này chỉ cấp nguyên chiếc.” | Lỗi ở dòng |
| UNIT_NOT_CONVERTIBLE | “Đơn vị này chưa khai báo quy đổi cho mặt hàng.” | Liên kết sang mặt hàng |
| ITEM_INACTIVE / CONTACT_INACTIVE | “… đã ngừng dùng.” | Chọn lại |
| COUNT_OUTDATED | “Có biến động mới sau lúc chụp số sổ cho N mặt hàng.” | Nút chụp lại |
| PREV_PERIOD_OPEN / DRAFTS_IN_PERIOD / INTEGRITY_MISMATCH | Nêu cụ thể | Danh sách việc cần xử lý |
| FILE_REJECTED | “Tệp không hợp lệ: … (loại, dung lượng hoặc cấu trúc).” | Chọn tệp khác |
| IMPORT_INVALID | “Còn N dòng lỗi; tải danh sách lỗi để sửa.” | Bước xem trước |
| EXPORT_TOO_LARGE | “Dữ liệu quá lớn cho một lần xuất. Hãy chọn khoảng ngắn hơn.” | |
| RATE_LIMITED | “Bạn thao tác hơi nhanh. Thử lại sau ít phút.” | |
| INTERNAL | “Có lỗi hệ thống. Mã tham chiếu: …” | Hiển thị request id |

Quy tắc: không bao giờ trả thẳng thông báo của PostgreSQL/Supabase ra giao diện; ghi bản gốc vào nhật ký máy chủ cùng request id.

### 26.5. Giao thức chống lặp (idempotency)

Bảng `operation_requests` (27.3). Trong **mỗi** RPC có tác động ghi:

1. Tính `payload_hash` (SHA-256 của dữ liệu đã chuẩn hóa, sắp khóa).
2. `insert … on conflict (user_id, op_type, request_key) do nothing`; nếu không chèn được thì đọc hàng đã có:
   - `status = 'done'` và cùng `payload_hash` → **trả lại `result` đã lưu**.
   - `status = 'done'` và khác `payload_hash` → ném `IDEMPOTENCY_CONFLICT`.
   - `status = 'processing'` (hiếm, giao dịch trước chưa xong) → chờ khóa hàng, rồi áp dụng lại hai nhánh trên.
3. Làm nghiệp vụ; **cùng giao dịch** cập nhật `status='done', result=…`.
4. Giao dịch bị hủy thì hàng `processing` cũng biến mất (cùng giao dịch), nên không có khóa treo.
5. Dọn hàng quá hạn (đề xuất 30 ngày) bằng tác vụ bảo trì (26.11).

Máy khách khi “chưa rõ đã lưu hay chưa” gọi `rpc_operation_status(op_type, request_key)` trước khi cho phép tạo yêu cầu mới.

### 26.6. Kiểm soát sửa chồng (khóa lạc quan)

Mọi bảng có `version int not null default 1`. RPC cập nhật theo mẫu: `update … set … where id = $1 and version = $2 returning …`; không có hàng trả về thì ném `STALE_VERSION` kèm bản hiện tại. Trigger tăng `version` và `updated_at/updated_by`.

### 26.7. Kiểm tra dữ liệu theo lớp

| Quy tắc | Zod | RPC | Ràng buộc bảng |
|---|---|---|---|
| Kiểu, độ dài, định dạng ngày/tiền | ✔ | ✔ | CHECK |
| Bắt buộc theo trạng thái (Đã gửi) | ✔ | ✔ | CHECK theo `status` |
| Hàng hóa phải có nội dung | ✔ | ✔ | CHECK |
| Nước ngoài phải có quốc gia ≠ VN | ✔ | ✔ | CHECK |
| Ngày gửi không tương lai | ✔ (gợi ý) | ✔ (quyết định) | — (không dùng CHECK vì phụ thuộc thời điểm) |
| Vận đơn duy nhất | Tra cứu khi rời ô (gợi ý) | ✔ | UNIQUE (chỉ mục từng phần) |
| Cước `unknown` ⇔ không có số tiền | ✔ | ✔ | CHECK |
| Tồn không âm theo thời gian | Cảnh báo | ✔ (quyết định) | CHECK `on_hand >= 0` |
| Số lượng quy đổi, độ lẻ | Hiển thị | ✔ (tính lại) | CHECK `qty_base > 0` |

### 26.8. Giới hạn tần suất và lạm dụng

- Đăng nhập: dùng giới hạn tích hợp của Supabase Auth, đặt giá trị phù hợp khi cấu hình; thêm CAPTCHA chỉ khi triển khai thật và thấy cần.
- Xuất/nhập tệp: mỗi người tối đa **1 phiên xuất/nhập đang chạy**; kiểm tra bằng hàng `operation_requests` hoặc khóa tư vấn (`pg_try_advisory_xact_lock`), vượt thì `RATE_LIMITED`.
- Tìm kiếm gợi ý: giới hạn 20 kết quả, độ trễ chờ gõ 200–300 ms, tối thiểu 2 ký tự.
- Truy vấn báo cáo: đặt `statement_timeout` hợp lý; nếu vượt, trả lỗi thân thiện và ghi nhật ký để tối ưu chỉ mục trước khi tăng giới hạn.

### 26.9. Ghi nhật ký ứng dụng

- Mỗi yêu cầu có `request_id` (sinh ở biên) gắn vào log máy chủ, vào `audit_events.request_id` và hiển thị trong thông báo lỗi `INTERNAL`.
- Log có cấu trúc (JSON): thời điểm, mức, `request_id`, `user_id`, tên hành động, mã lỗi, thời lượng. **Không ghi** nội dung thư, tên/điện thoại/địa chỉ người nhận, mật khẩu, token, khóa.
- Phân biệt: **nhật ký ứng dụng** (chẩn đoán, giữ ngắn hạn) và **`audit_events`** (nghiệp vụ, giữ lâu dài).

### 26.10. Tệp đính kèm: quy trình tải lên

```text
1. Client:  prepare_upload(object_type, object_id, file_name, mime, size)
   Server:  kiểm tra thành viên, loại/dung lượng cho phép, quyền với đối tượng
            → tạo hàng attachments(status='pending') và chữ ký tải lên (signed upload URL) cho
              đường dẫn  <object_type>/<yyyy>/<uuid>  (không chứa tên người/điện thoại)
2. Client:  tải trực tiếp lên Storage bằng URL ký (không đi qua máy chủ web)
3. Client:  confirm_upload(attachment_id)
   Server:  đọc vài KB đầu để nhận diện loại thật (magic bytes), kiểm tra dung lượng thực,
            tính sha256, đặt status='ready' — sai loại thì xóa tệp và trả FILE_REJECTED
4. Tệp 'pending' quá 24 giờ bị tác vụ bảo trì xóa (cả tệp lẫn hàng)
5. Tải xuống: Route Handler kiểm tra thành viên rồi tạo URL ký thời hạn ngắn (đề xuất 60 giây)
```

Loại cho phép: PDF, PNG, JPEG, WEBP, XLSX (cho bảng kê). Dung lượng đề xuất ≤ 10 MB/tệp. Bucket riêng tư; chính sách Storage cho phép đọc/ghi chỉ với thành viên hoạt động; phản hồi tải xuống có `Content-Disposition: attachment` và `X-Content-Type-Options: nosniff`.

### 26.11. Tác vụ bảo trì

Chạy bằng `pg_cron` (hoặc script định kỳ khi chạy local) và có thể gọi tay từ script vận hành:

| Tác vụ | Tần suất | Nội dung |
|---|---|---|
| Dọn tệp mồ côi | Hằng ngày | Xóa `attachments` ở trạng thái `pending` quá 24 giờ |
| Dọn tệp xuất | Hằng ngày | Xóa `exports/` quá thời hạn |
| Dọn dữ liệu nhập tạm | Hằng ngày | Xóa `import_rows` của lô đã hủy/quá 14 ngày (giữ `import_batches` làm lịch sử) |
| Dọn `operation_requests` | Hằng tuần | Quá 30 ngày |
| Kiểm tra toàn vẹn | Hằng đêm | 31.3 |
| Báo cáo tình trạng | Hằng tuần | Ghi số đếm, dung lượng, tăng trưởng vào bảng `system_stats` |

### 26.12. Biến môi trường

| Biến | Nơi dùng | Bí mật? | Ghi chú |
|---|---|---|---|
| `NEXT_PUBLIC_SUPABASE_URL` | Trình duyệt + máy chủ | Không | Địa chỉ dịch vụ |
| `NEXT_PUBLIC_SUPABASE_ANON_KEY` (hoặc khóa công khai tương đương) | Trình duyệt + máy chủ | Không (nhưng không thay RLS) | |
| `SUPABASE_SERVICE_ROLE_KEY` | **Chỉ script vận hành** | **Có** | Không đặt trong cấu hình triển khai web |
| `APP_ORIGIN` | Máy chủ | Không | Kiểm tra `Origin`, địa chỉ quay về |
| `APP_ENV` | Mọi nơi | Không | `local` / `test` / `staging` / `production`; script phá dữ liệu từ chối chạy khi khác `local`/`test` |
| `EXPORT_TTL_HOURS`, `UPLOAD_MAX_MB`, `IMPORT_MAX_ROWS` | Máy chủ | Không | Giá trị mặc định ở 30.5 |

Tệp `.env.example` chứa đủ tên biến, **không** có giá trị thật. Có kiểm tra khi khởi động: thiếu biến bắt buộc thì dừng và báo rõ.

## 27. Lược đồ cơ sở dữ liệu chi tiết

Đoạn SQL dưới đây là **bản thiết kế để viết migration**, chưa phải mã đã chạy thử. Khi viết migration thật, chia theo nhóm (`0001_extensions`, `0002_directory`, `0003_shipments`, `0004_inventory`, `0005_reports`, `0006_rls`, `0007_rpc`…) và kiểm thử từng tệp.

### 27.1. Nền tảng: schema, hàm chuẩn hóa, kiểu liệt kê

```sql
create extension if not exists unaccent;
create extension if not exists pg_trgm;
create schema if not exists private;          -- không đưa vào danh sách schema API

-- chuẩn hóa để tìm (không dấu, thường, xử lý đ/Đ) — bọc để dùng được trong cột sinh sẵn và chỉ mục
create or replace function private.vn_search(t text) returns text
language sql immutable parallel safe as $$
  select lower(public.unaccent('public.unaccent', translate(coalesce(t,''), 'đĐ', 'dD')))
$$;

-- chuẩn hóa mã (vận đơn, mã vật tư, số hóa đơn): bỏ mọi khoảng trắng, chữ hoa; rỗng → null
create or replace function private.norm_code(t text) returns text
language sql immutable parallel safe as $$
  select nullif(upper(regexp_replace(btrim(coalesce(t,'')), '\s+', '', 'g')), '')
$$;

create or replace function private.norm_phone(t text) returns text
language sql immutable parallel safe as $$
  select nullif(regexp_replace(coalesce(t,''), '[^0-9]', '', 'g'), '')
$$;

create type shipment_status   as enum ('draft','sent','cancelled');
create type cost_status       as enum ('unknown','estimated','confirmed');
create type speed_type        as enum ('standard','express');
create type scope_type        as enum ('domestic','international');
create type parcel_type       as enum ('mail','goods');
create type stock_doc_type    as enum ('opening','receipt','issue','return','adjust_in','adjust_out','reversal');
create type stock_doc_status  as enum ('draft','posted','cancelled','reversed');
create type stock_category    as enum ('opening','receipt','issue','return','adjust_in','adjust_out');
create type item_condition    as enum ('usable','unusable');
create type disposition_type  as enum ('scrap','repair','hold');
```

Kiểm tra khi viết migration: `unaccent` có xử lý `đ/Đ` trong phiên bản PostgreSQL đang dùng hay không (nếu đã xử lý thì `translate` vô hại); mọi hàm dùng trong cột sinh sẵn/chỉ mục phải ở trạng thái `immutable`.

### 27.2. Truy cập và danh mục

```sql
create table app_members (
  user_id uuid primary key references auth.users(id) on delete restrict,
  display_name text not null,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  deactivated_at timestamptz
);

create function private.is_member() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.app_members m
                 where m.user_id = (select auth.uid()) and m.is_active)
$$;

create table departments (
  id uuid primary key default gen_random_uuid(),
  code text not null, code_norm text generated always as (private.norm_code(code)) stored,
  name text not null,
  is_active boolean not null default true,
  version int not null default 1,
  created_at timestamptz not null default now(), created_by uuid default auth.uid(),
  updated_at timestamptz not null default now(), updated_by uuid
);
create unique index departments_code_uq on departments (code_norm);

create table employees (
  id uuid primary key default gen_random_uuid(),
  employee_code text, code_norm text generated always as (private.norm_code(employee_code)) stored,
  full_name text not null,
  department_id uuid references departments(id),
  search_text text generated always as (private.vn_search(full_name || ' ' || coalesce(employee_code,''))) stored,
  is_active boolean not null default true,
  version int not null default 1,
  created_at timestamptz not null default now(), created_by uuid default auth.uid(),
  updated_at timestamptz not null default now(), updated_by uuid
);
create unique index employees_code_uq on employees (code_norm) where code_norm is not null;  -- trùng tên vẫn được phép
create index employees_search_trgm on employees using gin (search_text gin_trgm_ops);

create table employee_department_history (       -- phục vụ gợi ý phòng ban khi ghi lùi ngày
  id uuid primary key default gen_random_uuid(),
  employee_id uuid not null references employees(id),
  department_id uuid not null references departments(id),
  valid_from date not null, valid_to date,
  check (valid_to is null or valid_to >= valid_from)
);

create table recipient_organizations (
  id uuid primary key default gen_random_uuid(),
  name text not null, note text,
  search_text text generated always as (private.vn_search(name)) stored,
  is_active boolean not null default true, version int not null default 1,
  created_at timestamptz not null default now(), created_by uuid default auth.uid(),
  updated_at timestamptz not null default now(), updated_by uuid
);
create table recipient_contacts (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid references recipient_organizations(id),
  full_name text not null, phone text, phone_norm text generated always as (private.norm_phone(phone)) stored,
  search_text text generated always as (private.vn_search(full_name || ' ' || coalesce(phone,''))) stored,
  is_active boolean not null default true, version int not null default 1,
  created_at timestamptz not null default now(), created_by uuid default auth.uid(),
  updated_at timestamptz not null default now(), updated_by uuid
);
create table recipient_addresses (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid references recipient_organizations(id),
  contact_id uuid references recipient_contacts(id),
  address_line text not null, country text not null default 'VN',
  is_default boolean not null default false,
  is_active boolean not null default true, version int not null default 1,
  created_at timestamptz not null default now(), created_by uuid default auth.uid(),
  check (organization_id is not null or contact_id is not null)
);
create index recipient_orgs_trgm     on recipient_organizations using gin (search_text gin_trgm_ops);
create index recipient_contacts_trgm on recipient_contacts       using gin (search_text gin_trgm_ops);

create table service_options (              -- nhãn hiển thị của Tốc độ / Phạm vi / Loại; mã lưu không đổi
  kind text not null check (kind in ('speed','scope','parcel')),
  code text not null, label text not null, sort_order int not null default 0,
  external_service_code text,               -- chỗ ánh xạ sang mã dịch vụ chính thức sau này
  is_active boolean not null default true,
  primary key (kind, code)
);
```

### 27.3. Thư gửi, cước, hóa đơn

```sql
create table postal_invoices (
  id uuid primary key default gen_random_uuid(),
  issuer text not null default 'Vietnam Post',
  series text, invoice_no text not null,
  invoice_key text generated always as (
    lower(btrim(issuer)) || '|' || coalesce(private.norm_code(series),'') || '|' || private.norm_code(invoice_no)) stored,
  invoice_date date, total_amount bigint check (total_amount is null or total_amount >= 0),
  status text not null default 'open' check (status in ('open','reconciled','void')),
  reconcile_note text, note text,
  version int not null default 1,
  created_at timestamptz not null default now(), created_by uuid default auth.uid(),
  updated_at timestamptz not null default now(), updated_by uuid
);
create unique index postal_invoices_key_uq on postal_invoices (invoice_key);

create table shipments (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,                                  -- TG-2026-000123
  status shipment_status not null default 'draft',
  sent_date date,
  -- người gửi + bản chụp
  sender_id uuid references employees(id),
  sender_name text, department_id uuid references departments(id),
  department_code text, department_name text,
  -- bên nhận + bản chụp
  org_id uuid references recipient_organizations(id), contact_id uuid references recipient_contacts(id),
  address_id uuid references recipient_addresses(id),
  recipient_org_name text, recipient_name text, recipient_phone text, recipient_address text,
  recipient_country text not null default 'VN',
  -- dịch vụ
  speed speed_type not null default 'standard', delivery_receipt boolean not null default false,
  scope scope_type not null default 'domestic', parcel parcel_type not null default 'mail',
  goods_description text,
  -- vận đơn, cước, hóa đơn
  tracking_code text, tracking_norm text generated always as (private.norm_code(tracking_code)) stored,
  cost_amount bigint check (cost_amount is null or cost_amount >= 0),
  cost_status cost_status not null default 'unknown',
  cost_confirmed_at timestamptz,
  invoice_id uuid references postal_invoices(id),
  note text,
  search_text text generated always as (private.vn_search(
      coalesce(recipient_org_name,'') || ' ' || coalesce(recipient_name,'') || ' ' ||
      coalesce(sender_name,'') || ' ' || coalesce(tracking_code,''))) stored,
  -- hủy
  cancelled_at timestamptz, cancelled_by uuid, cancel_reason text, cancel_kind text
    check (cancel_kind is null or cancel_kind in ('duplicate_entry','wrong_data','sent_then_cancelled')),
  -- hệ thống
  sent_at timestamptz, version int not null default 1,
  created_at timestamptz not null default now(), created_by uuid default auth.uid(),
  updated_at timestamptz not null default now(), updated_by uuid,

  constraint cost_pair_ck check ((cost_status = 'unknown') = (cost_amount is null)),
  constraint goods_ck     check (parcel <> 'goods' or status = 'draft' or goods_description is not null),
  constraint intl_ck      check (scope <> 'international' or recipient_country <> 'VN'),
  constraint sent_required_ck check (status <> 'sent' or (
      sent_date is not null and sender_id is not null and department_id is not null
      and recipient_address is not null and (recipient_org_name is not null or recipient_name is not null))),
  constraint cancel_required_ck check (status <> 'cancelled' or (cancel_reason is not null and cancelled_at is not null))
);
-- vận đơn duy nhất trên MỌI trạng thái (bản ghi đã hủy vẫn giữ mã); nhiều dòng chưa có mã không bị coi là trùng
create unique index shipments_tracking_uq on shipments (tracking_norm) where tracking_norm is not null;
create index shipments_sent_date_ix   on shipments (sent_date) where status = 'sent';
create index shipments_sender_ix      on shipments (sender_id, sent_date) where status = 'sent';
create index shipments_dept_ix        on shipments (department_id, sent_date) where status = 'sent';
create index shipments_invoice_ix     on shipments (invoice_id);
create index shipments_missing_trk_ix on shipments (sent_date) where status = 'sent' and tracking_norm is null;
create index shipments_cost_est_ix    on shipments (sent_date) where status = 'sent' and cost_status = 'estimated';
create index shipments_search_trgm    on shipments using gin (search_text gin_trgm_ops);
create index shipments_draft_ix       on shipments (updated_at) where status = 'draft';
create index shipments_soft_dup_ix    on shipments (sender_id, sent_date, parcel) where status <> 'draft';

create table shipment_cost_adjustments (
  id uuid primary key default gen_random_uuid(),
  shipment_id uuid not null references shipments(id),
  amount bigint not null check (amount <> 0),            -- có dấu: + phụ thu, − hoàn/giảm
  kind text not null check (kind in ('refund','surcharge','correction')),
  adjustment_date date not null, reason text not null,
  created_at timestamptz not null default now(), created_by uuid default auth.uid()
);
```

`cost_confirmed_at` do RPC đặt khi chuyển sang `confirmed`; báo cáo “cước đã xác nhận” chỉ tính `cost_status = 'confirmed'`.

### 27.4. Vật tư và kho

```sql
create table item_groups (id uuid primary key default gen_random_uuid(), name text not null unique, is_active boolean not null default true);
create table units       (id uuid primary key default gen_random_uuid(), code text not null unique, name text not null, is_active boolean not null default true);

create table items (
  id uuid primary key default gen_random_uuid(),
  code text not null, code_norm text generated always as (private.norm_code(code)) stored,
  name text not null, group_id uuid references item_groups(id), spec text,
  base_unit_id uuid not null references units(id),
  qty_scale smallint not null default 0 check (qty_scale between 0 and 3),
  min_stock numeric(18,3) check (min_stock is null or min_stock >= 0),
  search_text text generated always as (private.vn_search(code || ' ' || name || ' ' || coalesce(spec,''))) stored,
  is_active boolean not null default true, note text, version int not null default 1,
  created_at timestamptz not null default now(), created_by uuid default auth.uid(),
  updated_at timestamptz not null default now(), updated_by uuid
);
create unique index items_code_uq on items (code_norm);
create index items_search_trgm on items using gin (search_text gin_trgm_ops);

create table item_unit_conversions (
  id uuid primary key default gen_random_uuid(),
  item_id uuid not null references items(id), unit_id uuid not null references units(id),
  factor numeric(18,6) not null check (factor > 0),     -- 1 [unit] = factor [đơn vị cơ sở]
  unique (item_id, unit_id)
);

create table doc_counters (prefix text not null, year int not null, last_value int not null default 0, primary key (prefix, year));

create table stock_documents (
  id uuid primary key default gen_random_uuid(),
  doc_no text not null unique,                           -- NK-2026-000045, XK-…, NL-…, DC-…, DP-…
  doc_type stock_doc_type not null, status stock_doc_status not null default 'draft',
  business_date date not null, business_time time, time_known boolean not null default false,
  counterpart_employee_id uuid references employees(id),
  counterpart_name text, department_id uuid references departments(id),
  department_code text, department_name text,
  supplier_name text, source_doc_ref text, purpose text, note text,
  reverses_document_id uuid unique references stock_documents(id),    -- tối đa một phiếu đảo cho mỗi phiếu
  count_id uuid,                                                      -- phiếu điều chỉnh từ kiểm kê
  posted_at timestamptz, posted_by uuid,
  version int not null default 1,
  created_at timestamptz not null default now(), created_by uuid default auth.uid(),
  updated_at timestamptz not null default now(), updated_by uuid,
  check (status = 'draft' or doc_type = 'opening' or business_date is not null)
);
create index stock_docs_date_ix on stock_documents (business_date, doc_type) where status in ('posted','reversed');
create index stock_docs_person_ix on stock_documents (counterpart_employee_id, business_date) where doc_type = 'issue';

create table stock_document_lines (
  id uuid primary key default gen_random_uuid(),
  document_id uuid not null references stock_documents(id), line_no int not null,
  item_id uuid not null references items(id),
  item_code text not null, item_name text not null,                    -- bản chụp
  qty_input numeric(18,3) not null check (qty_input > 0),
  unit_id uuid not null references units(id), factor numeric(18,6) not null check (factor > 0),
  qty_base numeric(18,3) not null check (qty_base > 0),
  source_line_id uuid references stock_document_lines(id),             -- nhận lại → dòng cấp
  condition item_condition not null default 'usable',
  disposition disposition_type,
  note text, unique (document_id, line_no),
  check (condition = 'usable' or disposition is not null)
);
create index stock_lines_item_ix on stock_document_lines (item_id);
create index stock_lines_source_ix on stock_document_lines (source_line_id) where source_line_id is not null;

create table stock_ledger (                                            -- chỉ thêm
  id bigint generated always as identity primary key,                  -- thứ tự ghi nhận toàn cục
  document_id uuid not null references stock_documents(id),
  line_id uuid references stock_document_lines(id),
  item_id uuid not null references items(id),
  business_date date not null, business_time time,
  category stock_category not null,                                    -- nhóm gốc (phiếu đảo mang nhóm của phiếu gốc)
  is_reversal boolean not null default false,
  qty_delta numeric(18,3) not null check (qty_delta <> 0),             -- có dấu, theo đơn vị cơ sở
  created_at timestamptz not null default now()
);
create index stock_ledger_item_ix on stock_ledger (item_id, business_date, id);
create index stock_ledger_doc_ix  on stock_ledger (document_id);

create table stock_balances (
  item_id uuid primary key references items(id),
  on_hand numeric(18,3) not null default 0 check (on_hand >= 0),
  updated_at timestamptz not null default now()
);

create table stock_periods (
  period_month date primary key check (period_month = date_trunc('month', period_month)::date),
  status text not null default 'open' check (status in ('open','closed')),
  closed_at timestamptz, closed_by uuid
);
create table stock_period_events (
  id bigint generated always as identity primary key,
  period_month date not null, action text not null check (action in ('close','reopen')),
  reason text, actor_id uuid default auth.uid(), occurred_at timestamptz not null default now()
);
create table stock_period_snapshots (
  period_month date not null, item_id uuid not null references items(id),
  opening numeric(18,3) not null, receipts numeric(18,3) not null, issues numeric(18,3) not null,
  returns numeric(18,3) not null, adjust_in numeric(18,3) not null, adjust_out numeric(18,3) not null,
  closing numeric(18,3) not null, computed_at timestamptz not null default now(),
  primary key (period_month, item_id)
);

create table stock_counts (
  id uuid primary key default gen_random_uuid(), count_no text not null unique,
  count_date date not null, status text not null default 'draft' check (status in ('draft','posted','cancelled')),
  ledger_watermark bigint not null,                        -- max(stock_ledger.id) lúc chụp số sổ
  note text, version int not null default 1,
  created_at timestamptz not null default now(), created_by uuid default auth.uid()
);
create table stock_count_lines (
  count_id uuid not null references stock_counts(id), item_id uuid not null references items(id),
  book_qty numeric(18,3) not null, counted_qty numeric(18,3), reason text,
  diff numeric(18,3) generated always as (counted_qty - book_qty) stored,
  primary key (count_id, item_id)
);
```

### 27.5. Nhập dữ liệu, chống lặp, tệp, nhật ký, cài đặt

```sql
create table import_batches (
  id uuid primary key default gen_random_uuid(), kind text not null, file_name text, file_sha256 text not null,
  row_count int, ok_count int, error_count int, dup_count int,
  status text not null default 'staged' check (status in ('staged','committed','cancelled','failed')),
  summary jsonb, request_key uuid not null,
  created_at timestamptz not null default now(), created_by uuid default auth.uid(), committed_at timestamptz
);
create index import_batches_hash_ix on import_batches (kind, file_sha256);   -- cảnh báo cùng tệp, không chặn cứng
create table import_rows (
  batch_id uuid not null references import_batches(id) on delete cascade, row_no int not null,
  raw jsonb not null, normalized jsonb, status text not null check (status in ('ok','error','duplicate','skip')),
  errors jsonb, primary key (batch_id, row_no)
);

create table operation_requests (
  user_id uuid not null, op_type text not null, request_key uuid not null,
  payload_hash text not null, status text not null default 'processing' check (status in ('processing','done')),
  result jsonb, created_at timestamptz not null default now(),
  primary key (user_id, op_type, request_key)
);

create table attachments (
  id uuid primary key default gen_random_uuid(),
  object_type text not null, object_id uuid not null,
  storage_path text not null unique, file_name text not null, mime text not null,
  size_bytes bigint, sha256 text, status text not null default 'pending' check (status in ('pending','ready','deleted')),
  uploaded_by uuid default auth.uid(), created_at timestamptz not null default now()
);
create index attachments_obj_ix on attachments (object_type, object_id) where status = 'ready';

create table audit_events (
  id bigint generated always as identity primary key,
  occurred_at timestamptz not null default now(), actor_id uuid,
  action text not null, object_type text not null, object_id text,
  reason text, before jsonb, after jsonb, request_id text
);
create index audit_obj_ix on audit_events (object_type, object_id, occurred_at desc);
create index audit_time_ix on audit_events (occurred_at desc);

create table app_settings (key text primary key, value jsonb not null, updated_at timestamptz not null default now());
create table user_preferences (user_id uuid primary key, prefs jsonb not null default '{}');
create table saved_views (
  id uuid primary key default gen_random_uuid(), user_id uuid, scope text not null,
  name text not null, filters jsonb not null, is_default boolean not null default false
);
create table integrity_checks (
  id bigint generated always as identity primary key, ran_at timestamptz not null default now(),
  name text not null, passed boolean not null, detail jsonb
);
```

Cài đặt mặc định cần seed trong `app_settings`: `stock_start_date`, `doc_prefixes`, `alert_missing_tracking_days` (3), `alert_estimated_cost_days` (30), `alert_stale_draft_days` (14), `export_ttl_hours` (24), `page_size_default` (50).

### 27.6. Trigger bảo vệ

| Trigger | Bảng | Tác dụng |
|---|---|---|
| `touch_row` (BEFORE UPDATE) | Mọi bảng có `version` | Tăng `version`, đặt `updated_at/updated_by` |
| `audit_row` (AFTER INSERT/UPDATE/DELETE) | Danh mục, thư, hóa đơn, phiếu, kỳ, cài đặt | Ghi `audit_events` với `to_jsonb(old/new)`, lấy `reason` từ `current_setting('app.reason', true)` do RPC đặt |
| `deny_mutation` (BEFORE UPDATE/DELETE) | `stock_ledger`, `audit_events`, `stock_period_events` | Luôn ném lỗi |
| `guard_posted_document` | `stock_documents`, `stock_document_lines` | Phiếu `posted/reversed/cancelled`: chặn sửa ngày, đối tượng, dòng, số lượng; chỉ cho chuyển trạng thái do RPC (cờ `app.rpc = 'on'` đặt bằng `set_config(..., true)`), và cho sửa `note` kèm nhật ký |
| `guard_return_cap` | `stock_document_lines` | Kiểm tra lại tổng trả ≤ tổng cấp (lớp cuối) |
| `guard_shipment_state` | `shipments` | Chặn chuyển trạng thái trái quy tắc 25.4; chặn đổi `code` |

Trigger là lớp phòng thủ bổ sung; người dùng ứng dụng cũng **không có quyền ghi** trực tiếp vào các bảng này (27.7).

### 27.7. RLS và phân quyền cấp bảng

```sql
-- mẫu áp cho MỌI bảng trong public
alter table public.shipments enable row level security;
revoke all on public.shipments from anon, authenticated;
grant select on public.shipments to authenticated;
create policy shipments_select on public.shipments
  for select to authenticated using ((select private.is_member()));
-- KHÔNG có policy insert/update/delete cho shipments: ghi chỉ qua rpc_*

-- danh mục (ADR-03): được ghi trực tiếp, không được xóa cứng
revoke all on public.departments from anon, authenticated;
grant select, insert, update on public.departments to authenticated;
create policy departments_select on public.departments for select to authenticated using ((select private.is_member()));
create policy departments_insert on public.departments for insert to authenticated with check ((select private.is_member()));
create policy departments_update on public.departments for update to authenticated
  using ((select private.is_member())) with check ((select private.is_member()));
```

| Nhóm bảng | SELECT | INSERT/UPDATE | DELETE |
|---|---|---|---|
| `app_members` | Thành viên xem **chỉ hàng của mình** | Không (script vận hành) | Không |
| Danh mục | Thành viên | Thành viên (RLS + trigger) | Không (chỉ Ngừng dùng; xóa mục chưa dùng qua RPC nhỏ) |
| `shipments`, `postal_invoices`, `shipment_cost_adjustments` | Thành viên | **Chỉ RPC** | Không |
| `stock_*`, `doc_counters`, `import_*`, `operation_requests` | Thành viên | **Chỉ RPC** | Không |
| `audit_events`, `stock_ledger`, `integrity_checks` | Thành viên | Không (trigger/RPC) | Không |
| `attachments` | Thành viên | **Chỉ RPC** | Không (RPC đánh dấu `deleted`) |
| `user_preferences`, `saved_views` | Chỉ hàng của chính mình | Chỉ hàng của mình | Chỉ hàng của mình |

Hàm RPC: `security definer`, `set search_path = ''`, tham chiếu bảng bằng tên đầy đủ, chủ sở hữu là vai trò không đăng nhập; `revoke execute on function … from public, anon` rồi `grant execute … to authenticated`. View: `with (security_invoker = true)`.

Chính sách Storage (bucket `attachments`, `exports`, `imports`): riêng tư; đọc/ghi khi `private.is_member()`; không có chính sách cho `anon`.

### 27.8. View phục vụ đọc

| View | Nội dung | Ghi chú |
|---|---|---|
| `v_shipment_list` | Thư + cờ `missing_tracking`, `missing_cost`, `invoice_diff_flag`, số điều chỉnh | Dùng cho S-10, tổng ở chân bảng tính bằng truy vấn cùng bộ lọc |
| `v_invoice_recon` | Hóa đơn + số vận đơn + tổng cước đã phân bổ + chênh lệch | S-13/S-14 |
| `v_stock_on_hand` | Mã, tên, nhóm, đơn vị, tồn, mức tối thiểu, cờ dưới mức | S-20 |
| `v_stock_card` | Dòng sổ + **số dư chạy** (`sum() over (partition by item_id order by business_date, coalesce(business_time,'00:00'), id)`) | S-21 |
| `v_issue_remaining` | Từng dòng cấp: đã cấp, đã trả (dùng được / không), còn lại | S-24, BC-K3 |
| `v_item_usage_3m` | Mức dùng bình quân 3 tháng gần nhất và số ngày đủ dùng | S-20, BC-K7 |
| `v_todo_counts` | Số đếm cho khối “Việc cần làm” | S-02 |

## 28. Thuật toán kho chi tiết

### 28.1. Nguyên tắc chung cho mọi hàm kho

1. Thứ tự khóa cố định: **chứng từ → mặt hàng (sắp theo `item_id`) → kỳ**. Không bao giờ khóa theo thứ tự khác để tránh khóa chéo (deadlock).
2. Mức cô lập mặc định (READ COMMITTED) là đủ **vì** mọi quyết định về tồn đều đọc sau khi đã khóa hàng `stock_balances` của các mặt hàng liên quan.
3. Số lượng quy đổi `qty_base` và hệ số **luôn do máy chủ tính lại** từ `item_unit_conversions`; giá trị client gửi chỉ để so khớp.
4. Chỉ ghi dữ liệu sau khi **tất cả** kiểm tra đạt; lỗi ở dòng nào thì hoàn tác toàn bộ giao dịch.
5. Hàm đặt `set_config('app.rpc','on', true)` và `set_config('app.reason', …, true)` để trigger nhận biết thao tác hợp lệ và ghi lý do vào nhật ký.

### 28.2. Ghi nhận phiếu (`rpc_stock_post`) — thuật toán

```text
rpc_stock_post(doc_id, version, request_key)
 0. assert_member()
 1. Chống lặp (26.5): đã 'done' cùng nội dung → trả kết quả cũ
 2. SELECT ... FROM stock_documents WHERE id = doc_id FOR UPDATE
      - không còn 'draft'            → DOC_NOT_DRAFT (kèm trạng thái hiện tại)
      - version khác                 → STALE_VERSION
 3. d := business_date
      - d > hôm nay (giờ VN)         → FUTURE_DATE (trừ phiếu opening theo cài đặt)
      - d < stock_start_date         → BEFORE_START_DATE
      - tồn tại kỳ 'closed' có period_month >= date_trunc('month', d)  → PERIOD_LOCKED
        (ghi vào tháng d làm đổi số cuối kỳ của mọi tháng đã khóa từ d trở đi)
 4. items := các mặt hàng của phiếu, sắp theo id
      INSERT INTO stock_balances(item_id) ... ON CONFLICT DO NOTHING
      SELECT ... FROM stock_balances WHERE item_id = ANY(items) ORDER BY item_id FOR UPDATE
 5. Kiểm tra từng dòng:
      - mặt hàng đang dùng (ITEM_INACTIVE), đơn vị có quy đổi (UNIT_NOT_CONVERTIBLE)
      - qty_input phù hợp qty_scale (QTY_SCALE_INVALID); tính qty_base, factor
      - cùng mặt hàng xuất hiện nhiều dòng: gộp khi kiểm tồn, giữ nguyên khi ghi dòng
 6. Dựng bút toán sổ: delta = + (receipt, opening, adjust_in, return dùng được)
                              - (issue, adjust_out)
      (return 'unusable' KHÔNG tạo bút toán tồn; chỉ ghi dòng phiếu + xử lý)
 7. Kiểm tra tồn theo thời gian (28.3) cho từng mặt hàng có delta âm hoặc phiếu lùi ngày
      - tồn tại mốc thời gian có số dư chạy < 0  → NEGATIVE_HISTORY
      - số dư hiện tại sau ghi < 0               → INSUFFICIENT_STOCK (liệt kê mặt hàng, tồn hiện có)
 8. INSERT INTO stock_ledger ...; UPDATE stock_balances SET on_hand = on_hand + delta
 9. UPDATE stock_documents SET status='posted', posted_at=now(), posted_by=auth.uid()
 10. Ghi audit_events; operation_requests.status='done', result={doc_id, doc_no, balances_after}
```

Hai tài khoản cùng cấp lượng sát tồn: giao dịch đến sau phải chờ ở bước 4; khi được chạy, bước 7 đọc số dư **mới** và báo `INSUFFICIENT_STOCK` (ví dụ 12 ram, hai người cùng cấp 8 → người sau nhận “Chỉ còn 4 ram”).

### 28.3. Kiểm tra tồn theo trình tự lịch sử (ghi lùi ngày)

Sau khi dựng bút toán dự kiến, với từng mặt hàng bị ảnh hưởng, ghép bút toán mới vào dãy sổ theo khóa sắp xếp `(business_date, coalesce(business_time,'00:00'), id)` và tính số dư chạy; yêu cầu **mọi số dư chạy ≥ 0**.

```sql
-- sổ hiện có + bút toán dự kiến (id dự kiến lớn hơn mọi id đang có → sắp sau cùng trong cùng ngày/giờ)
with timeline as (
  select item_id, business_date, coalesce(business_time,'00:00'::time) t, id, qty_delta
    from stock_ledger
   where item_id = any($items) and business_date >= $from_date
  union all
  select item_id, business_date, coalesce(business_time,'00:00'::time), 9223372036854775807, qty_delta
    from proposed_entries
),
running as (
  select item_id, business_date, t, id,
         $opening_at_from(item_id) + sum(qty_delta) over (partition by item_id order by business_date, t, id) as bal
    from timeline
)
select item_id, min(bal) from running group by item_id having min(bal) < 0;
```

- `$from_date` = ngày sớm nhất của phiếu mới (hoặc phiếu bị đảo); `$opening_at_from(item)` = tổng `qty_delta` của sổ **trước** `$from_date`. Khi có snapshot kỳ đã khóa, lấy `closing` của tháng khóa gần nhất rồi cộng phần sổ từ đầu tháng mở đến `$from_date`; nhờ đó quét không bắt đầu từ đầu thời gian.
- Với dữ liệu thử 20.000 dòng sổ, truy vấn dùng chỉ mục `(item_id, business_date, id)`; đo thực tế ở chặng 6.
- Khi nhiều phiếu cùng ngày không có giờ, thứ tự là thứ tự ghi nhận (`id`). Quy tắc này được hiển thị ở “Cách tính” và ở thẻ kho.

Ví dụ: sổ có nhập 10 ngày 10/11. Cấp 5 ngày 05/11 → dãy `05/11: −5 → số dư −5` → `NEGATIVE_HISTORY`, dù số dư hiện tại sau cùng là 5.

### 28.4. Nhận lại (`rpc_stock_return_post`)

1. Khóa các dòng cấp nguồn (`source_line_id`) theo thứ tự id, khóa mặt hàng.
2. Với mỗi dòng: `còn_lại = qty_base_cấp − Σ qty_base đã trả (cả dùng được và không dùng được, phiếu chưa đảo)`; `qty_base_trả ≤ còn_lại` nếu không `RETURN_EXCEEDS_ISSUED`.
3. Tình trạng **dùng được** → bút toán `+qty` (nhóm `return`); **không dùng được** → chỉ ghi dòng với `disposition`, không đổi tồn.
4. Người trả phải trùng người nhận của phiếu cấp, trừ khi người dùng xác nhận “trả thay” (ghi chú bắt buộc).
5. Ngày nhận lại không trước ngày cấp của dòng nguồn.
6. Kiểm tra kỳ khóa như 28.2.

### 28.5. Đảo phiếu (`rpc_stock_reverse`)

1. Khóa phiếu gốc; phải ở trạng thái `posted`; đã có phiếu đảo → `DOC_ALREADY_REVERSED` (chỉ mục duy nhất trên `reverses_document_id` là lớp cuối).
2. Kiểm tra phụ thuộc: phiếu cấp đã có phiếu nhận lại chưa đảo → `REVERSE_BLOCKED_DEPENDENCY` (liệt kê phiếu nhận lại); phiếu nhập mà hàng đã được cấp tới mức đảo làm âm → bị chặn bởi 28.3, thông báo kèm các phiếu cấp liên quan.
3. Tạo phiếu `reversal` ở **ngày của phiếu gốc** (để báo cáo kỳ đó phản ánh đúng) nếu kỳ còn mở; nếu kỳ đã khóa → `PERIOD_LOCKED` kèm lựa chọn “ghi phiếu điều chỉnh ở kỳ hiện tại”.
4. Bút toán đảo: `qty_delta = −delta` của bút toán gốc, **giữ `category` của phiếu gốc**, `is_reversal = true`. Nhờ vậy báo cáo cột “Nhập”/“Cấp” hiển thị số **thuần** của nhóm (một cách duy nhất, theo 9.5).
7. Phiếu gốc chuyển `reversed`; phiếu đảo ở trạng thái `posted`.

### 28.6. Kiểm kê (`rpc_count_create / save_lines / refresh_book / post`)

- `create`: khóa mặt hàng phạm vi, lưu `book_qty` = tồn sổ **tại ngày kiểm kê** (tính theo sổ đến hết ngày đó, không phải tồn hiện tại nếu ngày kiểm kê là ngày quá khứ) và `ledger_watermark = max(stock_ledger.id)`.
- `post`: khóa mặt hàng; nếu tồn tại bút toán có `id > watermark` thuộc các mặt hàng trong phiếu và `business_date <= count_date` → `COUNT_OUTDATED` (liệt kê mặt hàng). Dòng lệch bắt buộc có lý do. Tạo tối đa hai phiếu liên kết `count_id`: `adjust_in` (diff > 0) và `adjust_out` (diff < 0), rồi chạy lại 28.2 với từng phiếu trong **cùng giao dịch**.
- Kiểm kê cho phép ngày kiểm kê trong kỳ mở; kỳ khóa → `PERIOD_LOCKED`.

### 28.7. Khóa và mở lại kỳ

**Khóa tháng M (`rpc_period_close`)**
1. Tháng M−1 phải đã khóa (hoặc M là tháng đầu quản lý) → nếu không `PREV_PERIOD_OPEN`.
2. Không còn phiếu nháp có `business_date` trong M (`DRAFTS_IN_PERIOD`, liệt kê để hủy/đổi ngày); không còn kiểm kê `draft` có ngày trong M.
3. Đối chiếu: với mọi mặt hàng, `stock_balances.on_hand` hiện tại bằng tổng sổ; và tổng sổ đến hết M khớp snapshot tính lại (`INTEGRITY_MISMATCH` nếu lệch, kèm danh sách).
4. Tính và lưu `stock_period_snapshots` cho M (mọi mặt hàng có số dư hoặc biến động khác 0); `closing(M−1) = opening(M)`.
5. Đặt `stock_periods.status='closed'`, ghi `stock_period_events`.

**Mở lại (`rpc_period_reopen`)**: chỉ tháng khóa **gần nhất** (`NOT_LATEST_CLOSED`); lý do bắt buộc; xóa snapshot của tháng đó, ghi sự kiện; giao diện hiển thị báo cáo và kỳ bị ảnh hưởng.

### 28.8. Tồn đầu kỳ và ngày bắt đầu quản lý

- `stock_start_date` đặt một lần ở Cài đặt, trước khi có phiếu đầu tiên; đổi sau đó phải qua quy trình đặc biệt có lý do (đề xuất chặn nếu đã có phiếu ghi nhận).
- Mỗi mặt hàng có **tối đa một** phiếu `opening` đang hiệu lực (kiểm tra trong RPC); không phiếu nào được ghi trước `stock_start_date`.
- Nhập tồn đầu kỳ hàng loạt từ Excel đi qua `rpc_import_commit` và tạo một phiếu `opening` theo từng đợt, ghi nguyên đợt hoặc không ghi gì.

### 28.9. Sinh số phiếu

```sql
-- trong giao dịch ghi; bị hoàn tác cùng giao dịch nên không để khoảng trống do lỗi
insert into doc_counters (prefix, year, last_value) values ($prefix, $year, 1)
on conflict (prefix, year) do update set last_value = doc_counters.last_value + 1
returning last_value;
```

Số phiếu: `<tiền tố>-<năm>-<6 chữ số>`; tiền tố đề xuất `TG` (thư gửi), `NK` (nhập), `XK` (cấp phát), `NL` (nhận lại), `DC` (điều chỉnh), `DP` (đảo phiếu), `KK` (kiểm kê). Số được cấp khi **ghi nhận** (nháp dùng mã tạm `NHAP-xxxx` hoặc chỉ hiển thị “Chưa có số”) để dãy số của phiếu hiệu lực không có lỗ do nháp bị xóa; thư gửi cấp mã nội bộ ngay khi lưu lần đầu vì cần tham chiếu.

### 28.10. Bất biến phải luôn đúng (dùng cho kiểm thử và kiểm tra hằng đêm)

| Mã | Bất biến |
|---|---|
| INV-1 | Với mọi mặt hàng: `stock_balances.on_hand = Σ stock_ledger.qty_delta` |
| INV-2 | Với mọi mặt hàng, số dư chạy theo thứ tự sổ **không bao giờ < 0** |
| INV-3 | Mỗi dòng cấp: `Σ trả (mọi tình trạng, phiếu hiệu lực) ≤ qty_base cấp` |
| INV-4 | Mỗi phiếu có tối đa một phiếu đảo; phiếu đảo không bị đảo |
| INV-5 | Không có bút toán sổ nào có ngày thuộc kỳ đã khóa mà được tạo sau thời điểm khóa (trừ khi kỳ đã mở lại) |
| INV-6 | `closing(M) = opening(M+1)` cho mọi mặt hàng khi cả hai kỳ có snapshot |
| INV-7 | Mọi phiếu `posted/reversed` có ≥ 1 dòng, và tổng `qty_delta` của bút toán của nó khớp các dòng (trừ dòng trả không dùng được) |
| INV-8 | Vận đơn chuẩn hóa không trùng trong toàn bảng `shipments` |
| INV-9 | Thư `sent` luôn có đủ trường bắt buộc (CHECK) |

## 29. Báo cáo, tổng quan và xuất dữ liệu: thiết kế truy vấn

### 29.1. Nguyên tắc

- Một nguồn truy vấn cho cả màn hình, chân bảng tổng và Excel (hàm `rpc_report_*`/view dùng chung); **không** có hai công thức riêng.
- Báo cáo thư lọc `status = 'sent'`; thư `cancelled` và `draft` chỉ xuất hiện khi chọn tùy chọn riêng và nằm trong khu **tách biệt**.
- Khoảng thời gian: `sent_date >= :start and sent_date < :next_start`.
- Mọi chuỗi bộ lọc là tham số, không nối chuỗi SQL.

### 29.2. Thư gửi

```sql
-- BC-T4: thư theo phòng ban và tỉ lệ công ty (mẫu số KHÔNG chịu bộ lọc phòng ban)
with base as (                                  -- bộ lọc chung: kỳ, loại, phạm vi, tốc độ…
  select * from shipments
   where status = 'sent' and sent_date >= :start and sent_date < :next
     and (:parcel is null or parcel = :parcel)
     and (:scope  is null or scope  = :scope)
),
by_dept as (
  select department_id, max(department_name) as department_name, count(*) as n,
         coalesce(sum(cost_amount) filter (where cost_status='confirmed'),0) as confirmed_cost
    from base group by department_id
)
select b.*, round(100.0 * b.n / nullif(sum(b.n) over (), 0), 2) as pct
  from by_dept b
 where (:department_id is null or b.department_id = :department_id);   -- lọc SAU khi tính tỉ lệ
```

```sql
-- BC-T2: chi phí theo tháng (ngày gửi làm kỳ phân bổ); điều chỉnh gắn về tháng của bưu gửi
select date_trunc('month', s.sent_date)::date as month,
       count(*)                                                        as shipments,
       coalesce(sum(s.cost_amount) filter (where s.cost_status='confirmed'),0) as confirmed,
       coalesce(sum(s.cost_amount) filter (where s.cost_status='estimated'),0) as estimated,
       count(*) filter (where s.cost_status='unknown')                  as no_cost,
       coalesce(sum(a.adj),0)                                           as adjustments
  from shipments s
  left join lateral (select sum(amount) adj from shipment_cost_adjustments where shipment_id = s.id) a on true
 where s.status='sent' and s.sent_date >= :start and s.sent_date < :next
 group by 1 order by 1;
```

Báo cáo “Chi phí cước từ bản ghi đã hủy” (BC-T8) lấy `status='cancelled'` có `cost_amount > 0` hoặc có điều chỉnh, hiển thị **riêng**.

### 29.3. Kho

```sql
-- BC-K2: nhập – xuất – tồn theo mặt hàng (kỳ [start, next)); kỳ đã khóa lấy từ snapshot, kỳ mở tính từ sổ
select i.code, i.name, u.code as unit,
       coalesce(open.q,0)                                                     as opening,
       coalesce(sum(l.qty_delta) filter (where l.category in ('receipt','opening')),0)   as receipts_net,
       coalesce(-sum(l.qty_delta) filter (where l.category = 'issue'),0)       as issues_net,
       coalesce(sum(l.qty_delta) filter (where l.category = 'return'),0)       as returns_net,
       coalesce(sum(l.qty_delta) filter (where l.category = 'adjust_in'),0)
     + coalesce(sum(l.qty_delta) filter (where l.category = 'adjust_out'),0)   as adjustments_net,
       coalesce(open.q,0) + coalesce(sum(l.qty_delta),0)                       as closing
  from items i join units u on u.id = i.base_unit_id
  left join lateral (select sum(qty_delta) q from stock_ledger
                      where item_id = i.id and business_date < :start) open on true
  left join stock_ledger l on l.item_id = i.id and l.business_date >= :start and l.business_date < :next
 group by i.id, u.code, open.q
 order by i.code;
```

Phiếu đảo mang `category` của phiếu gốc nên cột tương ứng đã là số thuần. Báo cáo kiểm tra: `closing` của tháng trước = `opening` của tháng sau (BC-04).

Cấp theo người/phòng ban (BC-K3): lấy dòng cấp từ `v_issue_remaining`, nhóm theo `counterpart_employee_id` hoặc `department_id` **bản chụp trên phiếu**; cột: Đã cấp · Nhận lại dùng được · Nhận lại không dùng được · **Cấp ròng = Đã cấp − tất cả nhận lại** (D-03 ở chương 34 cho phép đổi cách tính).

### 29.4. Tổng quan (S-02)

Các số trên Tổng quan lấy từ chính các hàm báo cáo/view ở trên (cùng bộ lọc kỳ) để con số khớp khi nhấn vào danh sách. “Việc cần làm” dùng `v_todo_counts`, ngưỡng đọc từ `app_settings`.

### 29.5. Xuất nhất quán một mốc

Hàm `rpc_export_*` thực hiện **một câu lệnh/một lần gọi** trả về `jsonb` (mảng dòng + tổng + metadata `as_of`), nên đọc trọn vẹn trên một ảnh chụp dữ liệu của câu lệnh, không bị giới hạn số dòng mặc định của API (thường 1.000 dòng mỗi lần đọc bảng). Giới hạn: tối đa **20.000 dòng** mỗi lần xuất (cấu hình được); vượt thì `EXPORT_TOO_LARGE`, người dùng chọn khoảng ngắn hơn (theo quý/tháng). Thời gian chạy phải nằm trong giới hạn truy vấn của vai trò `authenticated`; nếu không đạt, tối ưu chỉ mục hoặc tách theo kỳ trước khi nâng giới hạn.

## 30. Nhập Excel và xuất Excel: quy trình chi tiết

### 30.1. Dòng xử lý nhập (stage → xem trước → commit)

```text
1. Client:  prepare_upload (loại 'import') → tải lên bucket imports/ (26.10) → confirm
2. Server:  rpc_import_stage(kind, attachment_id, request_key)
              - đọc tệp (thư viện đọc .xlsx ở Route Handler), giới hạn: ≤ 10 MB, ≤ 1 trang tính được chọn,
                ≤ 20.000 dòng, ô ≤ 1.000 ký tự, từ chối .xlsm/.xlsb/tệp mã hóa, từ chối khi giải nén vượt tỉ lệ cho phép
              - nhận diện hàng tiêu đề theo tệp mẫu (phiên bản mẫu nằm ở ô ẩn/tên trang tính)
              - chuẩn hóa từng dòng (30.2), kiểm tra quy tắc, đánh dấu ok/error/duplicate/skip
              - ghi import_batches + import_rows; trả tóm tắt
3. Client:  bước xem trước: bảng dòng (lọc theo trạng thái), tải "danh sách lỗi" .xlsx, đổi cách xử lý trùng
4. Server:  rpc_import_commit(batch_id, options, request_key) — một giao dịch cho từng chứng từ/đợt (theo loại)
5. Kết quả: số dòng ghi/bỏ qua/lỗi, nút tải báo cáo kết quả, liên kết xem dữ liệu đã nhập
```

Ghi theo loại:

| Loại | Đơn vị giao dịch | Khi có lỗi |
|---|---|---|
| Phòng ban, nhân sự, công ty/người nhận/địa chỉ, mặt hàng | Theo lô nhỏ (500 dòng); kết quả từng dòng | Dòng lỗi bị bỏ, dòng đúng vẫn ghi **nếu người dùng chọn “Bỏ qua dòng lỗi”**; mặc định không ghi khi còn lỗi bắt buộc |
| Tồn đầu kỳ, giao dịch kho cũ | **Nguyên đợt = một phiếu** (hoặc một phiếu mỗi chứng từ nguồn) | Còn lỗi → không ghi gì |
| Sổ thư cũ | Theo lô; mỗi thư độc lập | Dòng lỗi bị bỏ nếu chọn bỏ qua |
| Bảng kê cước | Theo lô; mỗi dòng độc lập | Xung đột cần quyết định (30.4) |

### 30.2. Quy tắc chuẩn hóa khi đọc tệp

| Dữ liệu | Quy tắc | Hiển thị ở bước xem trước |
|---|---|---|
| Văn bản | Cắt khoảng trắng đầu/cuối, gộp khoảng trắng liên tiếp, chuẩn Unicode NFC | Giá trị gốc ↔ giá trị chuẩn hóa |
| Mã (vật tư, vận đơn, số hóa đơn, điện thoại) | Đọc như **văn bản**; ô số Excel bị mất số 0 đầu → cảnh báo “Cột này nên định dạng Văn bản” | Cảnh báo theo cột |
| Ngày | Chấp nhận ô ngày Excel, văn bản `dd/MM/yyyy`; **không** đoán `MM/dd`; ngày không hợp lệ/tương lai → lỗi | Ngày đã hiểu dạng `dd/MM/yyyy` |
| Số tiền | Số nguyên VND; chấp nhận `1.250.000` và `1250000`; từ chối phần lẻ hoặc âm (trừ cột điều chỉnh) | Số đã hiểu |
| Số lượng | Dấu `,` hoặc `.` là phần lẻ theo **cài đặt định dạng của mẫu** (mặc định `,`); kiểm tra `qty_scale` | Số đã hiểu |
| Đơn vị, nhóm, phòng ban | Khớp theo tên chuẩn hóa không dấu; không khớp → lỗi “Chưa có trong danh mục” (cho tạo mới có chủ đích ở bước riêng, không tạo ngầm) | Gợi ý mục gần giống |
| Người gửi (sổ thư cũ) | Khớp theo mã nhân sự, rồi tên chuẩn hóa; nhiều kết quả → dòng “Cần chọn” | Ánh xạ thủ công, lưu để áp cho dòng cùng tên |

### 30.3. Chống nhập lại và nghi trùng

- `file_sha256` + `kind` đã có lô `committed` → cảnh báo “Tệp này đã được nhập ngày …”; cho xem kết quả lô trước, nhập tiếp phải xác nhận.
- Khóa nghiệp vụ từng dòng: mã nhân sự, mã vật tư, mã vận đơn chuẩn hóa, số hóa đơn (khóa hóa đơn đầy đủ), tổ hợp (người gửi, ngày, người nhận, loại) cho thư chưa có vận đơn → **cảnh báo**, không chặn cứng.
- Nút bấm lặp: `request_key` của `rpc_import_commit` (26.5) bảo đảm một lô chỉ ghi một lần; thử lại sau lỗi mạng trả kết quả cũ.

### 30.4. Nhập bảng kê cước / hóa đơn (S-15)

Mục đích: điền cước và gắn hóa đơn hàng loạt từ bảng kê của Vietnam Post hoặc bảng do người dùng lập.

1. Cột tối thiểu: **Mã vận đơn**, **Cước**; tùy chọn: Số hóa đơn, Ngày hóa đơn, Ký hiệu, Tổng tiền hóa đơn, Ghi chú. Cho ánh xạ cột nếu tiêu đề khác mẫu.
2. Khớp theo `tracking_norm`. Phân loại dòng:

| Kết quả khớp | Hành vi mặc định | Tùy chọn người dùng |
|---|---|---|
| Khớp, thư chưa có cước | Ghi cước | Đặt “Tạm tính” hoặc “Đã xác nhận” cho cả lô |
| Khớp, đã có cước **bằng nhau** | Bỏ qua | Chỉ gắn hóa đơn |
| Khớp, đã có cước **khác** | Đánh dấu **xung đột**, không ghi | Ghi đè (kèm lý do chung, lưu trước/sau) / Bỏ qua / Thêm khoản điều chỉnh |
| Không khớp mã nào | Liệt kê “Không tìm thấy thư” | Tạo thư nháp từ dòng này? (mặc định **không**; người dùng chủ động) |
| Mã lặp trong tệp | Lỗi | Sửa tệp |
| Thư đã hủy/nháp | Cảnh báo | Bỏ qua mặc định |

3. Có số hóa đơn: tạo/khớp hóa đơn theo khóa đầy đủ, gắn thư; xem trước ghi **tổng cước dòng ↔ tổng tiền hóa đơn ↔ chênh lệch** trước khi ghi.
4. Không tự chuyển “Tạm tính” sang “Đã xác nhận” chỉ vì có số hóa đơn (6.6); chỉ khi người dùng chọn tùy chọn lô.

### 30.5. Xuất Excel

- **Luồng**: Giao diện gọi Route Handler `/api/export/<loại>?…` → máy chủ gọi `rpc_export_*` (29.5) → dựng `.xlsx` → ghi vào bucket `exports/` (riêng tư) → trả URL ký thời hạn ngắn; tệp tự xóa sau `export_ttl_hours` (mặc định 24).
- **Cấu trúc tệp**: Trang “Thông tin” (tên báo cáo, kỳ, bộ lọc đang áp dụng, **thời điểm lấy dữ liệu `as_of`**, người xuất, đơn vị tiền/số lượng, ghi chú cách tính), Trang “Dữ liệu” (bảng chi tiết), Trang “Tổng hợp” (nếu báo cáo có).
- **Định dạng**: hàng tiêu đề nền xanh VFC chữ trắng, cố định hàng đầu, bộ lọc tự động, độ rộng cột theo nội dung có trần, ô tiền `#,##0`, ô số lượng theo `qty_scale`, ô ngày `dd/mm/yyyy`, cột mã/điện thoại/vận đơn/số hóa đơn định dạng **Văn bản (`@`)**; không gộp ô trong vùng dữ liệu.
- **Chống chèn công thức (CSV/Excel injection)**: ô văn bản do người dùng nhập mà bắt đầu bằng `=`, `+`, `-`, `@`, tab hoặc xuống dòng được ghi dưới dạng **chuỗi** (kiểu ô chuỗi + tiền tố `'` khi xuất CSV); chỉ công thức do chính ứng dụng tạo (tổng, nếu có) mới là công thức.
- **Tên tệp**: `Thu_gui_2026.xlsx`, `Chi_phi_gui_2026-10.xlsx`, `Nhap_xuat_ton_2026_Q1.xlsx`, `Cap_phat_theo_nguoi_2026-10.xlsx`.
- **Xuất toàn bộ dữ liệu** (S-52): một tệp nhiều trang tính (thư, hóa đơn, điều chỉnh, phiếu, dòng phiếu, sổ biến động, danh mục) kèm trang đối chiếu tổng; chia nhiều tệp theo năm nếu vượt giới hạn dòng.
- **Giới hạn đề xuất**: 20.000 dòng/tệp, kiểm tra bộ nhớ khi dựng; nếu môi trường triển khai bị giới hạn, tách theo tháng.
- **CSV** (tùy chọn): UTF-8 có BOM để Excel Windows mở đúng tiếng Việt, dấu phân cách `,`, văn bản đặt trong dấu nháy kép, tiền tố chống công thức.

## 31. Chức năng bổ sung và phân ưu tiên

Phân loại: **P0** = bắt buộc cho bản nghiệm thu đầu (đã có ở Phần A); **P1** = nên có trong bản local đầu vì giảm việc tay hằng ngày; **P2** = để sau, không làm cản đường dữ liệu.

| Mã | Chức năng | Ưu tiên | Mô tả ngắn và tiêu chí hoàn thành |
|---|---|---|---|
| F-01 | In phiếu và biên bản | P1 | Phiếu cấp phát (có vùng ký người giao/người nhận/người lập), phiếu nhập, biên bản kiểm kê, bảng kê thư gửi theo tháng, thư chi tiết. In A4/A5 bằng CSS, không lộ thanh điều hướng, đủ tiêu đề VFC, số trang |
| F-02 | Tìm kiếm toàn cục `Ctrl+K` | P1 | Một ô tìm thư (vận đơn/người nhận/công ty), phiếu (số phiếu), mặt hàng, danh bạ; nhóm kết quả, tối đa 5 mỗi nhóm; dùng được bằng bàn phím |
| F-03 | Việc cần làm (Tổng quan) | P1 | Đếm và dẫn tới danh sách lọc sẵn (25.2) |
| F-04 | Nhân bản thư | P1 | Sao chép người gửi, bên nhận, dịch vụ; xóa vận đơn, cước, hóa đơn, ngày = hôm nay |
| F-05 | Nhập vận đơn/cước hàng loạt | P1 | Dán danh sách hoặc chọn nhiều thư; kiểm tra trùng từng mã; báo kết quả từng dòng |
| F-06 | Nhập bảng kê cước | P1 | Theo 30.4 |
| F-07 | Bộ lọc đã lưu, chọn cột, mật độ hàng | P1 | Lưu ở `saved_views`, `user_preferences` |
| F-08 | Mức dùng bình quân và số ngày đủ dùng | P1 | `v_item_usage_3m`; ghi rõ cách tính, ẩn khi < 3 tháng dữ liệu |
| F-09 | Danh mục dịch vụ cấu hình được | P1 | `service_options`: đổi nhãn không đổi mã |
| F-10 | Nhật ký thao tác và xuất toàn bộ dữ liệu | P1 | S-51, S-52 |
| F-11 | Hợp nhất danh bạ trùng | P1 | Xem trước thư bị ảnh hưởng, giữ nguyên bản chụp, mục nguồn chuyển “Ngừng dùng” và trỏ về mục đích |
| F-12 | Kiểm tra toàn vẹn hằng đêm | P1 | 31.3 |
| F-13 | Tem/mã vạch vật tư, quét bằng máy đọc mã | P2 | Cần chốt danh mục thật trước |
| F-14 | Ảnh vật tư, ký nhận trên màn hình, chữ ký số | P2 | |
| F-15 | Giá trị tồn kho | P2 | Theo 8.14 |
| F-16 | Nhiều kho, lô, hạn dùng, số sê-ri | P2 | Khi dữ liệu thật yêu cầu |
| F-17 | Tích hợp Vietnam Post | P2 | Theo 6.10 |
| F-18 | Giao diện điện thoại/PWA | P2 | Chỉ khi có yêu cầu |
| F-19 | Thông báo email/tin nhắn | P2 | Ngoài phạm vi (1.4) |

### 31.1. Mẫu in (F-01)

Mỗi mẫu có route `/…/in`, khổ trang và nội dung cố định:

| Mẫu | Khổ | Nội dung |
|---|---|---|
| Phiếu cấp phát | A5 ngang hoặc A4 | Logo, số phiếu, ngày giờ, người nhận, phòng ban, bảng vật tư (STT, mã, tên, ĐVT, SL, ghi chú), mục đích, vùng ký 3 bên |
| Phiếu nhập | A4 | Nguồn nhập, chứng từ gốc, bảng vật tư, vùng ký |
| Biên bản kiểm kê | A4 | Ngày, danh sách sổ/thực tế/chênh lệch/lý do, vùng ký |
| Bảng kê thư gửi tháng | A4 ngang | Bảng theo 9.2 rút gọn, tổng số thư và tổng cước đã xác nhận, thời điểm lập |
| Phiếu đảo | A4 | Liên kết phiếu gốc, lý do |

Quy tắc: nội dung in lấy từ **bản chụp** trên chứng từ; phiếu `draft` in có chữ “NHÁP”; không chèn logo bằng ảnh kéo giãn (theo 3.3); in thử trên Chrome và Edge.

### 31.2. Tìm kiếm toàn cục (F-02)

`rpc_search_global(q, limit)` chạy 4 truy vấn nhỏ song song (thư, phiếu, mặt hàng, danh bạ), mỗi truy vấn dùng chỉ mục trigram; chuỗi trông như mã vận đơn (chữ + số, không khoảng trắng, ≥ 8 ký tự) được ưu tiên khớp chính xác `tracking_norm`; chuỗi dạng số phiếu (`XK-2026-…`) khớp `doc_no`.

### 31.3. Kiểm tra toàn vẹn hằng đêm (F-12)

Chạy các truy vấn của INV-1, INV-2, INV-3, INV-4, INV-8 và ghi kết quả vào `integrity_checks`. Nếu có hàng `passed = false` trong 7 ngày gần nhất, Tổng quan hiện “Cảnh báo toàn vẹn” kèm danh sách. **Không tự sửa**: người dùng xác định nguyên nhân và xử lý bằng phiếu điều chỉnh/đảo có dấu vết (12.6).

### 31.4. Nhập vận đơn hàng loạt (F-05)

Hai cách: (a) dán các dòng `mã [tab] cước` vào hộp thoại; (b) chọn các thư chưa có vận đơn trong danh sách rồi nhập lần lượt bằng bàn phím (Enter chuyển sang thư kế). Kiểm tra trùng trong lô và với dữ liệu; hiển thị kết quả từng dòng; ghi qua `rpc_shipment_bulk_set_tracking` (từng dòng độc lập, báo cáo dòng lỗi).

## 32. Quy trình phát triển, kiểm thử và chất lượng mã

### 32.1. Công cụ và lệnh

| Việc | Lệnh/script đề xuất |
|---|---|
| Khởi chạy dịch vụ dữ liệu local | `pnpm db:start` (bọc `supabase start`) |
| Dựng lại dữ liệu mẫu | `pnpm db:reset` (bọc `supabase db reset`, **từ chối chạy nếu `APP_ENV` không phải `local`/`test`**) |
| Tạo migration | `supabase migration new <tên>` |
| Sinh kiểu TypeScript từ CSDL | `pnpm db:types` (bọc `supabase gen types typescript --local`) |
| Chạy web | `pnpm dev` |
| Kiểm tra mã | `pnpm lint`, `pnpm typecheck` |
| Test đơn vị | `pnpm test` (Vitest) |
| Test CSDL | `pnpm test:db` (`supabase test db`, pgTAP) |
| Test trình duyệt | `pnpm test:e2e` (Playwright) |
| Tạo hai tài khoản thành viên mẫu | `pnpm ops:create-members` (dùng khóa service role local) |
| Sinh tải hiệu năng | `pnpm seed:perf` (10.000 thư, 1.000 danh bạ, 200 mặt hàng, 20.000 dòng sổ) |
| Kiểm tra toàn vẹn | `pnpm ops:integrity` |

Khóa phiên bản: `packageManager` trong `package.json`, tệp khóa phụ thuộc, `.nvmrc`; ghi phiên bản Node, Supabase CLI và Docker đã dùng vào `docs/van-hanh/moi-truong.md`.

### 32.2. Kiểm thử theo tầng

| Tầng | Công cụ | Nội dung bắt buộc |
|---|---|---|
| SQL/pgTAP | `supabase/tests/*.sql` | Bất biến INV-1…9; từng mã lỗi ở 26.4 phải có ít nhất một test; RLS với 4 danh tính (chưa đăng nhập, Auth không phải thành viên, thành viên đã thu hồi, thành viên hợp lệ); gọi trực tiếp RPC/ghi thẳng bảng bị chặn |
| Đồng thời | Script mở nhiều kết nối song song | Hai phiếu cấp cùng lúc tồn sát; hai thư cùng vận đơn; bấm ghi nhận hai lần cùng `request_key`; hai kiểm kê cùng mặt hàng |
| Thuộc tính (property-based) | fast-check + RPC | Sinh ngẫu nhiên chuỗi nhập/cấp/nhận lại/đảo/ghi lùi; sau mỗi chuỗi kiểm INV-1, INV-2, INV-3, INV-6 |
| Đơn vị | Vitest | Chuẩn hóa mã/điện thoại/ngày/tiền/số lượng, ánh xạ lỗi → thông báo, Zod schema |
| Bộ dữ liệu vàng (golden) | `tests/fixtures/golden/` | Tập dữ liệu nhỏ có **kết quả báo cáo tính tay** (tổng theo tháng/phòng ban/người, nhập–xuất–tồn); báo cáo phải khớp từng số |
| Giao diện | Playwright | Luồng: đăng nhập; thêm thư và “Lưu và thêm tiếp”; trùng vận đơn; nhập kho → cấp phát → nhận lại → đảo → khóa kỳ; nhập Excel có lỗi; xuất Excel đối chiếu số; chỉ dùng bàn phím |
| Hiệu năng | Script + đo | Các mục tiêu 15.2 trên tải mẫu; ghi cấu hình máy |
| Tiếp cận | Kiểm tra tự động (axe) + tay | Tương phản, tiêu điểm, hộp thoại |

### 32.3. Quy ước mã và Git

- Nhánh: `main` luôn chạy được; nhánh tính năng `feat/<mã-chức-năng>-<mô-tả>`; commit theo dạng `feat(kho): …`, `fix(thu-gui): …`, `db: …`.
- Migration **chỉ đi tiến**, mỗi tệp một mục đích, có thể chạy lại trên CSDL trống; không sửa migration đã áp dụng ở môi trường dùng chung — thêm migration mới.
- Không có truy vấn SQL hoặc quy tắc kho trong thành phần React; Server Action chỉ gọi hàm ở `features/*/` và RPC.
- Tên mã lỗi, tên trạng thái, tên bảng bằng tiếng Anh; mọi chuỗi giao diện đi qua một tệp thông điệp `lib/errors/messages.vi.ts` và `lib/i18n/vi.ts` để biên tập một nơi.
- Quét bí mật trước khi commit (công cụ quét secret) và trong CI; `.env*` nằm trong `.gitignore`.

### 32.4. Tích hợp liên tục (CI)

Mỗi lần đẩy mã: cài phụ thuộc theo tệp khóa → lint → typecheck → test đơn vị → khởi chạy Supabase tạm → áp migration + seed → test CSDL → build Next.js → (tùy chọn) Playwright. Hỏng bước nào thì không gộp vào `main`. Kiểm tra thêm: migration áp mới hoàn toàn từ CSDL trống và `supabase db diff` không còn khác biệt.

### 32.5. Định nghĩa “xong” cho mỗi chức năng

- [ ] Có đặc tả ở Phần A/B và mã màn hình/hàm tương ứng.
- [ ] Zod + RPC + ràng buộc bảng đủ ba lớp.
- [ ] Có test SQL/đơn vị cho quy tắc; có test E2E nếu là luồng chính.
- [ ] Có đủ trạng thái giao diện (4.6) và thông báo tiếng Việt qua tệp thông điệp.
- [ ] Dùng được bằng bàn phím; qua kiểm tra tương phản.
- [ ] Ghi nhật ký thao tác quan trọng; không ghi dữ liệu cá nhân vào log ứng dụng.
- [ ] Cập nhật tài liệu nghiệp vụ và migration/seed.

### 32.6. Ghi chép quyết định

Mỗi quyết định kiến trúc mới thêm tệp `docs/adr/NNNN-<tên>.md` (bối cảnh, quyết định, hệ quả). Chương 23 là bản gốc của 16 ADR đầu.

## 33. Vận hành, quan sát và bảo vệ dữ liệu

### 33.1. Ma trận môi trường

| Môi trường | Mục đích | Dữ liệu | Truy cập |
|---|---|---|---|
| `local` | Phát triển | Seed mẫu | Chỉ máy người xây dựng |
| `test` (CI/tạm) | Kiểm thử tự động | Tạo mới mỗi lần | Tự động |
| `staging` (giai đoạn sau) | Thử trước khi dùng thật; nhập thử dữ liệu mở sổ | Bản sao/đã ẩn danh hoặc mẫu | Hai tài khoản thử |
| `production` (giai đoạn sau) | Vận hành thật | Dữ liệu thật | Hai tài khoản thật |

Không dùng chung khóa, tài khoản hay cơ sở dữ liệu giữa các môi trường. Script phá dữ liệu kiểm `APP_ENV` **và** tên máy chủ CSDL trước khi chạy.

### 33.2. Sao lưu và khôi phục (chi tiết hóa 13.10)

- Phạm vi: cơ sở dữ liệu **và** các bucket tệp. Kiểm tra gói dịch vụ của nhà cung cấp có bao gồm sao lưu tự động và khôi phục theo thời điểm hay không; nếu không, tự lập lịch `pg_dump` + sao chép bucket ra nơi lưu riêng, mã hóa, hạn chế người truy cập.
- Giữ bản sao theo quy tắc đề xuất: 7 bản ngày, 4 bản tuần, 6 bản tháng (điều chỉnh theo dung lượng).
- **Diễn tập khôi phục** (trước vận hành thật, rồi định kỳ): khôi phục vào môi trường trống → chạy `ops:integrity` → so số bản ghi từng bảng → đăng nhập → mở thư/phiếu có tệp → xuất báo cáo mẫu và so với bản gốc. Ghi thời gian thực tế vào tài liệu vận hành.

### 33.3. Quan sát và cảnh báo

- Log máy chủ có cấu trúc (26.9); chọn một công cụ theo dõi lỗi nếu cần, **cấu hình để không gửi nội dung biểu mẫu và dữ liệu cá nhân**.
- Điểm kiểm tra sức khỏe `/api/health` (không cần đăng nhập, chỉ trả “ok” và phiên bản, không lộ cấu hình) cho giám sát thời gian hoạt động.
- Chỉ số theo dõi hàng tuần: số bản ghi và dung lượng CSDL/tệp, thời gian trung bình các RPC chính, số lỗi theo mã, kết quả kiểm tra toàn vẹn.

### 33.4. Quản lý thành viên và tình huống đặc biệt

| Tình huống | Cách xử lý |
|---|---|
| Thêm thành viên | Script vận hành: tạo người dùng Auth (mời qua email), thêm `app_members`, ghi nhật ký. Không có API công khai |
| Thu hồi thành viên | Đặt `is_active=false`, thu hồi phiên Auth; RLS chặn ngay cả khi còn phiên cũ |
| Mất thiết bị bảo vệ đăng nhập | Dùng mã khôi phục đã lưu; nếu mất cả hai, người xây dựng (có quyền quản trị dịch vụ) đặt lại yếu tố đăng nhập sau khi xác minh danh tính qua kênh khác. Cần có **quy trình viết sẵn** vì chỉ có hai tài khoản |
| Phát hiện tồn âm/lệch sổ | Dừng ghi nhận kho, chạy `ops:integrity`, xác định phiếu gây lệch, xử lý bằng phiếu đảo/điều chỉnh có dấu vết; không sửa trực tiếp CSDL |
| Nghi lộ khóa | Xoay khóa ở Supabase/Vercel, thu hồi phiên, rà soát `audit_events` và log, thay mật khẩu |
| Nhập nhầm dữ liệu hàng loạt | Dùng `import_batches` để xác định đợt; đảo bằng phiếu đảo (kho) hoặc hủy có lý do (thư) |

### 33.5. Dữ liệu cá nhân

Ứng dụng lưu tên, điện thoại, địa chỉ người nhận bên ngoài và nhân sự nội bộ. Trước khi dùng dữ liệu thật: xác định mục đích sử dụng, người được truy cập (chỉ hai thành viên), thời hạn lưu giữ, cách xử lý yêu cầu sửa/xóa, và đối chiếu với quy định bảo vệ dữ liệu cá nhân hiện hành của Việt Nam cũng như chính sách nội bộ của VFC. Phần này cần người có thẩm quyền của công ty xác nhận; kế hoạch kỹ thuật chỉ bảo đảm khả năng: giới hạn truy cập, không đưa dữ liệu vào log, ngừng dùng/ẩn mục danh bạ, xuất và xóa theo yêu cầu bằng quy trình có ghi nhật ký.

### 33.6. Lưu ý gói dịch vụ khi chuyển lên cloud (kiểm tra lại trước khi chọn)

- **Điều khoản sử dụng** của gói Vercel/Supabase đang định chọn có cho phép dùng nội bộ cho công ty hay không (một số gói miễn phí giới hạn mục đích phi thương mại).
- Gói miễn phí của Supabase có thể **tạm dừng dự án khi không hoạt động** và **không bao gồm sao lưu tự động**; điều này ảnh hưởng đến độ sẵn sàng và mục tiêu sao lưu ở 13.10.
- Giới hạn thời gian chạy, bộ nhớ và kích thước yêu cầu/phản hồi của hàm serverless ảnh hưởng đến nhập/xuất tệp — thiết kế ở 26.10 và 30.5 (tải trực tiếp lên Storage, trả URL ký) đã tránh đi qua máy chủ web.
- Giới hạn thời gian truy vấn của vai trò `authenticated` và số kết nối ảnh hưởng báo cáo lớn.

Không ghi số liệu hạn mức vào kế hoạch; đối chiếu trang chính thức của nhà cung cấp vào thời điểm triển khai (chặng 8).

## 34. Rủi ro và quyết định cần xác nhận

### 34.1. Sổ rủi ro

| Mã | Rủi ro | Xác suất | Ảnh hưởng | Biện pháp |
|---|---|---|---|---|
| R-01 | Sai tồn do đồng thời hoặc ghi lùi ngày | Trung bình | Rất cao | Khóa hàng + kiểm tra 28.3 + property test + kiểm tra hằng đêm |
| R-02 | Đường dẫn dự án có dấu/khoảng trắng làm hỏng công cụ local | Trung bình | Trung bình | ADR-16, thử ở chặng 0 |
| R-03 | Docker/WSL trên Windows không chạy Supabase local ổn định | Trung bình | Cao | Kiểm tra ở chặng 0; phương án dự phòng: dự án Supabase cloud riêng cho phát triển với dữ liệu mẫu |
| R-04 | Dữ liệu kho thật không sạch (mã trùng, đơn vị lẫn lộn) | Cao | Cao | Chặng 7: chuẩn hóa + nhập thử + đối chiếu từng mã trước khi mở sổ |
| R-05 | Lệch cách đếm “số thư” so với nhu cầu báo cáo | Trung bình | Cao | Chốt 21 (cách đếm), duyệt bộ dữ liệu vàng với người dùng trước nghiệm thu |
| R-06 | Mã màu chỉ có xanh–vàng làm lỗi/cảnh báo khó phân biệt | Trung bình | Trung bình | 24.3 (biểu tượng + nhãn + viền); quyết định D-01 |
| R-07 | Mất khả năng đăng nhập của cả hai tài khoản | Thấp | Cao | 33.4 |
| R-08 | Giới hạn gói miễn phí/serverless ảnh hưởng nhập–xuất lớn | Trung bình | Trung bình | 33.6, thiết kế qua Storage, giới hạn dòng, tách theo kỳ |
| R-09 | Lộ dữ liệu cá nhân qua log, tệp xuất, bản sao lưu | Thấp | Cao | 26.9, 30.5, 33.2, 33.5 |
| R-10 | Phạm vi phình to (P2 lẫn vào bản đầu) | Cao | Trung bình | Bảng ưu tiên chương 31; mọi thay đổi phạm vi cập nhật vào kế hoạch |
| R-11 | Người dùng quen sửa trực tiếp như Excel, không chấp nhận “đảo phiếu” | Trung bình | Trung bình | Giao diện giải thích ngắn tại chỗ; đảo phiếu 2–3 thao tác; thử với người dùng ở chặng 6 |

### 34.2. Quyết định cần xác nhận (có phương án mặc định để không chặn công việc)

| Mã | Nội dung | Mặc định đang dùng |
|---|---|---|
| D-01 | Có cho thêm **một màu riêng cho lỗi/thao tác phá hủy** hay giữ đúng bảng xanh–vàng–trắng | Giữ bảng xanh–vàng–trắng, phân biệt bằng biểu tượng/nhãn/viền (24.3) |
| D-02 | Phông Encode Sans có hiển thị đủ dấu tiếng Việt và giấy phép phù hợp | Dùng Encode Sans, kiểm tra ngay khi dựng; nếu không đạt chọn phông thay thế |
| D-03 | “Cấp ròng” có trừ cả hàng nhận lại không dùng được | Có trừ (người đã trả thì không còn giữ); báo cáo vẫn hiển thị hai cột nhận lại riêng |
| D-04 | Có bật tự lưu nháp vào cơ sở dữ liệu | Tắt; chỉ có nút “Lưu nháp” và cảnh báo rời trang |
| D-05 | Hình thức số phiếu | `<tiền tố>-<năm>-<6 chữ số>`, cấp khi ghi nhận |
| D-06 | Ánh xạ tên dịch vụ nội bộ sang gói chính thức của Vietnam Post | Chưa ánh xạ; cột `external_service_code` để trống |
| D-07 | Thời hạn lưu dữ liệu, tệp xuất, bản sao lưu | Đề xuất: tệp xuất 24 giờ, bản sao lưu theo 33.2; thời hạn lưu nghiệp vụ do VFC quyết định |
| D-08 | Một bưu gửi gắn tối đa một hóa đơn chính | Có (như 6.7) |
| D-09 | Vị trí thư mục mã nguồn | ASCII, ví dụ `D:\Projects\vfc-kho-van-thu` |
| D-10 | Gói dịch vụ cloud và điều khoản sử dụng | Quyết định ở chặng 8 |
| D-11 | Cách thể hiện phiếu đảo trong báo cáo kho | Mang nhóm của phiếu gốc, số **thuần** (28.5) |
| D-12 | Quy tắc chuẩn hóa vận đơn (bỏ mọi khoảng trắng, chữ hoa) | Áp dụng; xác minh bằng mẫu vận đơn thật trước khi nhập hàng loạt |
| D-13 | Ngưỡng cảnh báo Việc cần làm | 3 / 30 / 14 ngày (27.5) |

## 35. Ma trận truy vết và bổ sung kiểm thử

### 35.1. Từ câu hỏi nghiệp vụ đến báo cáo, dữ liệu và kiểm thử

| Câu hỏi (mục 1.3) | Màn hình/báo cáo | Nguồn dữ liệu | Kiểm thử |
|---|---|---|---|
| Năm nay đã gửi bao nhiêu thư? | S-02, BC-T1 | `shipments` (`sent`) | BC-01, golden |
| Cước mỗi tháng/cả năm? | BC-T2 | `shipments`, điều chỉnh | BC-01, TH-07, TH-11 |
| Một người đã gửi bao nhiêu thư? | BC-T3 | `shipments.sender_id` | golden |
| Phòng ban gửi bao nhiêu, chiếm bao nhiêu %? | BC-T4 | `department_id` bản chụp | BC-02, BC-03, TH-09 |
| Thư chưa có vận đơn/cước/hóa đơn? | BC-T7, S-02 | Chỉ mục từng phần | TH-01, TH-06 |
| Vận đơn gửi cho ai, ở đâu, do ai gửi? | S-12, S-10 | `shipments` | TH-05, TH-12 |
| Đã cấp cho ai, loại gì, bao nhiêu, khi nào? | BC-K3, BC-K4 | `stock_document_lines`, sổ | KH-02, golden |
| Người/phòng ban nhận tổng cộng bao nhiêu? | BC-K3 | `v_issue_remaining` | golden, KH-07 |
| Nhập/xuất/nhận lại/điều chỉnh trong kỳ? | BC-K2 | `stock_ledger` | BC-04, INV-6 |
| Tồn đầu/cuối/hiện tại? | BC-K1, BC-K2, S-21 | `stock_balances`, sổ | INV-1, BC-04 |
| Chênh lệch kiểm kê xử lý bằng phiếu nào? | BC-K6 | `stock_counts` → phiếu | KH-16 |

### 35.2. Ca kiểm thử bổ sung (nối tiếp mã ở chương 17)

| Mã | Tình huống | Kết quả cần đạt |
|---|---|---|
| TH-13 | Nhân bản thư | Xóa vận đơn/cước/hóa đơn; ngày = hôm nay |
| TH-14 | Thư chưa có vận đơn, nghi trùng mềm | Cảnh báo, cho “Vẫn lưu”; không chặn |
| TH-15 | Sửa người gửi của thư đã gửi | Chỉ qua “Sửa thông tin đã gửi”, bắt buộc lý do, có trước/sau |
| TH-16 | Khôi phục thư đã hủy mà vận đơn đã bị thư khác dùng | Bị chặn `DUPLICATE_TRACKING` |
| TH-17 | Nhập bảng kê có cước khác cước đã lưu | Đánh dấu xung đột, không ghi đè mặc định |
| TH-18 | Hóa đơn chênh lệch | Không cho “Đã đối chiếu” khi chưa ghi nguyên nhân |
| KH-17 | Ghi lùi ngày vào tháng trước kỳ đã khóa | `PERIOD_LOCKED` |
| KH-18 | Ghi trước ngày bắt đầu quản lý | `BEFORE_START_DATE` |
| KH-19 | Nhận lại hai lần cùng dòng, tổng vượt | Lần sau bị `RETURN_EXCEEDS_ISSUED` |
| KH-20 | Đảo phiếu cấp đã có nhận lại | `REVERSE_BLOCKED_DEPENDENCY` |
| KH-21 | Khóa tháng khi tháng trước còn mở / còn nháp | `PREV_PERIOD_OPEN` / `DRAFTS_IN_PERIOD` |
| KH-22 | Mở lại tháng không phải khóa gần nhất | `NOT_LATEST_CLOSED` |
| KH-23 | Chuỗi ngẫu nhiên 1.000 thao tác | INV-1, 2, 3, 6 luôn đúng |
| KH-24 | Cùng `request_key`, nội dung khác | `IDEMPOTENCY_CONFLICT` |
| BC-11 | Báo cáo kho tháng có phiếu đảo | Cột nhóm là số thuần; tồn cuối khớp |
| BC-12 | Xuất vượt 20.000 dòng | `EXPORT_TOO_LARGE`, không treo |
| BC-13 | Xuất đúng lúc có giao dịch mới | Tổng và chi tiết cùng `as_of` |
| SEC-01 | Gọi RPC bằng vai trò `anon` | Từ chối |
| SEC-02 | Ghi thẳng `stock_ledger`/`stock_balances`/`audit_events` | Từ chối |
| SEC-03 | Tải tệp bằng URL ký đã hết hạn | Từ chối |
| SEC-04 | Tải lên tệp `.exe` đổi đuôi `.pdf` | Từ chối ở `confirm_upload` |
| SEC-05 | Tìm `Origin` sai ở Route Handler POST | Từ chối |
| UI-01 | Hết phiên khi đang nhập thư | Giữ dữ liệu, đăng nhập lại, không tự gửi |
| UI-02 | Hai tab sửa cùng thư | Tab sau nhận `STALE_VERSION` và ngăn so sánh |
| UI-03 | In phiếu cấp phát | Đủ vùng ký, không thanh điều hướng, tiếng Việt đủ dấu |
| PERF-01 | Tải mẫu 10.000 thư / 20.000 dòng sổ | Đạt mục tiêu 15.2; ghi số đo |

## 36. Tài liệu tham khảo

Các liên kết chính thức được đối chiếu khi lập kế hoạch; kiểm tra lại chi tiết phiên bản, cấu hình và hạn mức khi triển khai.

- [Supabase: phát triển local và CLI](https://supabase.com/docs/guides/local-development), dùng cho lựa chọn môi trường dịch vụ chạy trên máy.
- [Supabase: Row Level Security](https://supabase.com/docs/guides/database/postgres/row-level-security), dùng cho chính sách bảo vệ dữ liệu trực tiếp trong cơ sở dữ liệu.
- [Next.js: hướng dẫn xác thực](https://nextjs.org/docs/app/guides/authentication), dùng cho nguyên tắc kiểm tra đăng nhập và truy cập tại điểm xử lý dữ liệu.
- [W3C WCAG 2.2: độ tương phản tối thiểu](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html), dùng cho kiểm tra chữ và nền.
- [W3C WCAG 2.2: không chỉ dùng màu để truyền đạt thông tin](https://www.w3.org/WAI/WCAG22/Understanding/use-of-color.html), dùng cho trạng thái, lỗi và biểu đồ.
- [Supabase: bảo mật hàm cơ sở dữ liệu và view (security invoker)](https://supabase.com/docs/guides/database/postgres/row-level-security), dùng cho mục 27.7–27.8.
- [Supabase: Auth phía máy chủ với Next.js](https://supabase.com/docs/guides/auth/server-side/nextjs), dùng cho mục 26.2.
- [Supabase: Storage, URL ký và chính sách truy cập](https://supabase.com/docs/guides/storage), dùng cho mục 26.10 và 30.5.
- [W3C WCAG 2.2: kích thước vùng bấm, focus không bị che, xác thực dễ tiếp cận](https://www.w3.org/WAI/WCAG22/Understanding/), dùng cho mục 24.9.

Các liên kết bổ sung ở v2.0 chỉ chỉ đường vào tài liệu chính thức; xác nhận chi tiết cấu hình theo phiên bản đang dùng khi triển khai.
