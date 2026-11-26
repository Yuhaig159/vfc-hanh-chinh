# Kế hoạch xây dựng web app quản lý kho và thư gửi VFC

Ngày lập: 25/11/2026  
Phiên bản kế hoạch: 1.0  
Trạng thái: Kế hoạch triển khai; chưa phải xác nhận ứng dụng đã được xây dựng hoặc kiểm thử.  
Thư mục dự án: `D:\1. Gia Huy\2. Cá nhân\Project\Web app kho và văn thư`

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
23. [Tài liệu tham khảo](#23-tài-liệu-tham-khảo)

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

### Chặng 1. Chốt đặc tả và bộ giao diện

Công việc:

- Dùng tài liệu này làm căn cứ; phân biệt yêu cầu đã chốt với đề xuất.
- Chuẩn hóa tên trường, trạng thái và công thức báo cáo.
- Tạo bộ màu, chữ, khoảng cách, nút, ô nhập, bảng và thông báo dùng chung.
- Dựng màn hình đăng nhập, danh sách thư, thêm thư, tồn kho và cấp phát bằng dữ liệu mẫu.
- Xem trên laptop và màn hình lớn; rà soát thương hiệu và câu chữ.

Đầu ra: đặc tả làm việc, bộ thành phần và các màn hình mẫu chạy được. Điều kiện chuyển tiếp: luồng chính rõ và không còn xung đột về màu, cách đếm hoặc trạng thái.

### Chặng 2. Nền tảng local và dữ liệu

Công việc:

- Khởi tạo dự án và khóa bộ phiên bản tương thích.
- Dựng Supabase local, migration và seed.
- Tạo hai tài khoản mẫu, kiểm tra thành viên và chính sách cơ sở dữ liệu.
- Thiết lập lưu tệp riêng tư, lịch sử và cơ chế nhận diện thao tác lặp.
- Tạo bộ kiểm tra dữ liệu nền tảng.

Đầu ra: chạy được từ hướng dẫn, đăng nhập local, dữ liệu mẫu dựng lại được. Điều kiện chuyển tiếp: người không hợp lệ không đọc/ghi được bằng truy cập trực tiếp.

### Chặng 3. Hoàn thiện thư gửi và danh bạ

Công việc:

- Thêm/sửa/nháp/hủy thư, các thuộc tính dịch vụ và hàng hóa.
- Tự điền người gửi/người nhận, thêm danh mục tại chỗ.
- Chống trùng vận đơn và sửa chồng phiên bản.
- Quản lý cước, hóa đơn gộp, điều chỉnh và tệp liên quan.
- Bộ lọc, chi tiết và lịch sử.

Đầu ra: nhập liên tiếp được, có dữ liệu thật trong cơ sở dữ liệu local từ thao tác ứng dụng nhưng toàn bộ nội dung vẫn là mẫu. Điều kiện chuyển tiếp: các tình huống thư, danh bạ và trùng mã quan trọng đạt kiểm tra.

### Chặng 4. Hoàn thiện kho

Công việc:

- Danh mục hàng, đơn vị, quy đổi và tồn đầu.
- Nhập, cấp phát, nhận lại và kiểm kê.
- Ghi nhận nguyên phiếu, chống âm và chống tác động hai lần.
- Đảo phiếu, ghi lùi ngày và khóa kỳ.
- Tra cứu theo người, mặt hàng và chứng từ.

Đầu ra: sổ kho nhất quán, trả lời được ai nhận gì/bao nhiêu/khi nào. Điều kiện chuyển tiếp: kiểm tra đồng thời, lùi ngày, nhận lại và đảo phiếu đạt; sổ khớp số dư.

### Chặng 5. Báo cáo, nhập và xuất

Công việc:

- Báo cáo thư năm, tiền cước tháng/năm, theo người/phòng ban và tỉ lệ.
- Báo cáo kho tháng/quý/năm, cấp phát và biến động.
- Truy ngược số liệu nguồn.
- Tệp mẫu nhập, xem trước, báo lỗi và chống nhập lại.
- Excel xuất nhất quán với màn hình.

Đầu ra: đối chiếu được bằng bộ dữ liệu mẫu đã biết trước kết quả. Điều kiện chuyển tiếp: không còn lệch công thức giữa chi tiết, tổng hợp và tệp.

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
- Kiểm tra chính sách cơ sở dữ liệu/tệp trên môi trường thậkees t.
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

## 23. Tài liệu tham khảo

Các liên kết chính thức được đối chiếu khi lập kế hoạch; kiểm tra lại chi tiết phiên bản, cấu hình và hạn mức khi triển khai.

- [Supabase: phát triển local và CLI](https://supabase.com/docs/guides/local-development), dùng cho lựa chọn môi trường dịch vụ chạy trên máy.
- [Supabase: Row Level Security](https://supabase.com/docs/guides/database/postgres/row-level-security), dùng cho chính sách bảo vệ dữ liệu trực tiếp trong cơ sở dữ liệu.
- [Next.js: hướng dẫn xác thực](https://nextjs.org/docs/app/guides/authentication), dùng cho nguyên tắc kiểm tra đăng nhập và truy cập tại điểm xử lý dữ liệu.
- [W3C WCAG 2.2: độ tương phản tối thiểu](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html), dùng cho kiểm tra chữ và nền.
- [W3C WCAG 2.2: không chỉ dùng màu để truyền đạt thông tin](https://www.w3.org/WAI/WCAG22/Understanding/use-of-color.html), dùng cho trạng thái, lỗi và biểu đồ.
