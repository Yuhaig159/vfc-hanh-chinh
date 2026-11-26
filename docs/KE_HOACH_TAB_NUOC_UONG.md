# Kế hoạch bổ sung tab Nước uống

Ngày lập: 26/11/2026. Trạng thái: **đã có bản triển khai localhost ngày 26/11/2026**. Xem [hướng dẫn thử](HUONG_DAN_NUOC_UONG.md) và [kết quả kiểm tra](BAO_CAO_NUOC_UONG_LOCAL.md).

## 1. Mục tiêu và phạm vi

Thêm mục **Nước uống** trên thanh điều hướng chính, đặt sau **Kho vật tư**. Người sử dụng xem được còn bao nhiêu nước, nhập và cấp cho ai, thời điểm nào, vỏ bình đang ở đâu, khi nào cần đặt tiếp và đơn nào đang chờ giao.

Giao diện kế thừa bộ màu xanh, vàng và nền trung tính VFC, chữ, nút, bảng, bộ lọc, cách mở biểu mẫu và nút quay lại của ứng dụng. Ưu tiên màn hình máy tính. Tiếp tục dùng hai tài khoản cùng quyền và cơ chế bảo mật đang có.

Nước uống có sổ nghiệp vụ riêng trong cùng cơ sở dữ liệu. Bộ kho vật tư 180 mặt hàng và số chốt hiện tại giữ nguyên. Tổng quan chung có thêm khối Nước uống, bên cạnh tổng quan hai kho hiện có.

Phạm vi gồm tồn ban đầu, nhập nước, cấp nước, nhận lại nước còn nguyên, thu và trả vỏ, điều chỉnh có lý do, kiểm kê, khóa tháng, báo cáo, đơn đặt nước và lịch nhắc đặt. Nhà cung cấp chỉ được lưu để theo dõi giao nhận; ứng dụng không tự gửi đơn cho họ.

## 2. Những nội dung đã chốt và còn cần thiết lập

| Nội dung | Cách xử lý trong kế hoạch |
|---|---|
| Bình 19L | Hai loại riêng: có vòi và không vòi |
| Chai VFC 500 ml | Theo dõi theo thùng; hỗ trợ quy đổi chai khi biết quy cách |
| Ngưỡng chai 500 ml | Người dùng đã chốt: dưới **5 thùng** |
| Theo dõi vỏ bình | Người dùng đã chốt: có theo dõi |
| Ngưỡng bình 19L | Đề xuất áp dụng riêng: dưới **5 bình có vòi**, dưới **5 bình không vòi** |
| So sánh tại ngưỡng | Đúng 5 chưa cảnh báo; nhỏ hơn 5 mới cảnh báo |
| Số chai trong một thùng | Chưa có thông tin. Không tự mặc định 24 chai |
| Tồn nước, vỏ ban đầu và ngày bắt đầu | Chưa được cung cấp; để trạng thái chưa thiết lập |
| Nhà cung cấp và ngày đặt thường lệ | Nhập trong bước thiết lập khi bắt đầu sử dụng |

Hai loại bình được tách ngưỡng để tránh trường hợp loại có vòi đã hết nhưng tổng hai loại vẫn lớn hơn 5. Đây là đề xuất cần giữ rõ khi duyệt kế hoạch; chưa coi là một ngưỡng gộp cho cả hai loại bình.

Số chai/thùng, số tồn ban đầu và lịch thường lệ là dữ liệu cần điền trước khi dùng phần tương ứng. Việc lập kế hoạch không phụ thuộc vào việc có ngay các số này.

## 3. Đơn vị và cách hiển thị số lượng

Danh mục nước ban đầu có ba dòng:

| Tên hiển thị | Đơn vị thường dùng | Cách hiển thị tồn |
|---|---|---|
| Nước bình 19L · Có vòi | Bình | Ví dụ minh họa: 4 bình |
| Nước bình 19L · Không vòi | Bình | Ví dụ minh họa: 8 bình |
| Nước đóng chai VFC 500 ml | Thùng | Thùng và phần chai lẻ nếu phát sinh |

Không cộng số bình và số thùng thành một tổng số lượng chung. Chỉ tổng hợp riêng từng loại, từng đơn vị.

Với chai 500 ml, gọi số chai/thùng đã cấu hình là K. Hệ thống lưu số lượng chính xác theo chai; biểu mẫu mặc định nhập theo thùng. Một thùng tương đương K chai. Số thùng nhập là số nguyên; số chai lẻ cũng là số nguyên.

Ví dụ công thức: xuất 2 thùng và 3 chai thì trừ `2 × K + 3` chai. Cảnh báo dưới 5 thùng tương đương tồn nhỏ hơn `5 × K` chai. Khi hiển thị, chia lại thành số thùng và phần chai lẻ. Đó là lượng quy đổi; nếu sau này cần phân biệt thùng còn niêm phong, sẽ bổ sung việc mở thùng riêng.

Mỗi dòng phiếu giữ quy cách tại lúc ghi nhận. Thay quy cách sau này không được tính lại lịch sử. Với ba loại đang có, quy cách đã phát sinh giao dịch sẽ được khóa; thay đổi thực tế cần tạo quy cách mới có ngày áp dụng. Trước khi K được điền, phần chai hiện **Chưa thiết lập quy cách**, không hiển thị tồn bằng 0 hoặc cho ghi phiếu chai lẻ.

## 4. Cấu trúc giao diện

Các trang con của Nước uống:

| Trang | Nội dung chính | Thao tác chính |
|---|---|---|
| Tổng quan | Ba loại nước, cảnh báo, tình hình vỏ, lịch gần nhất | Nhập nước, Cấp nước, Đặt nước |
| Nhập – xuất | Danh sách phiếu nhập, cấp, nhận lại và điều chỉnh | Tạo phiếu, xem chi tiết, sửa nháp |
| Vỏ bình | Vỏ rỗng trong kho, bình đã cấp chưa trả vỏ, giao nhận với nhà cung cấp | Nhận vỏ, Trả vỏ, xem lịch sử |
| Đặt nước | Danh sách đơn, số đã nhận và còn chờ | Tạo đơn, ghi nhận giao hàng, đóng phần còn lại |
| Lịch đặt hàng | Lịch tháng và danh sách sắp đến | Tạo lịch, đặt theo lịch, dời hoặc bỏ một lần |
| Báo cáo | Nhập xuất tồn, cấp theo nơi nhận, đối chiếu vỏ | Lọc kỳ, xem chi tiết, Xuất Excel |

**Tổng quan nước** có ba thẻ số tồn độc lập. Mỗi thẻ gồm tên nước, số đang có, ngưỡng, trạng thái và nút xem lịch sử. Bên dưới là hai phần: tình hình vỏ bình và việc cần làm sắp đến. Đơn đang chờ giao nằm gần cảnh báo của đúng loại nước.

Trạng thái dùng chữ và biểu tượng đi kèm màu: **Còn trên ngưỡng**, **Cần đặt thêm**, **Hết nước**, **Chưa thiết lập**. Cảnh báo dùng vàng VFC, chữ và viền xanh; không thêm màu thương hiệu khác.

Trang chi tiết luôn có nút **Về Nước uống**, **Về danh sách phiếu** hoặc **Về lịch đặt hàng** theo nơi mở. Quay lại giữ kỳ xem, bộ lọc, tháng lịch và vị trí đang xem. Làm mới trang vẫn giữ được các lựa chọn trong địa chỉ trang.

Ngày nhập và hiển thị theo `dd/mm/yyyy`. Giờ theo `00:00–23:59`, múi giờ Việt Nam. Ngày đặt dự kiến và ngày giao dự kiến được chọn trong tương lai; ngày nhập/xuất thực tế áp dụng quy tắc ngày nghiệp vụ và tháng đã khóa.

## 5. Luồng thiết lập ban đầu

Thiết lập đặt tại **Cài đặt → Dữ liệu ban đầu → Nước uống**. Chức năng nhập dữ liệu hàng loạt tiếp tục chỉ nằm trong Cài đặt. Nút **Nhập nước** tại Nước uống dùng để ghi một lần nhận hàng thực tế.

Các bước:

1. Xác nhận ba loại nước và điền số chai trong một thùng VFC.
2. Điền ngưỡng từng loại; mặc định đề xuất là 5 theo bảng ở mục 2.
3. Chọn ngày bắt đầu quản lý nước và số bình đầy/thùng/chai đang còn.
4. Điền số vỏ rỗng đang giữ, tách theo loại có vòi/không vòi nếu vỏ thực tế phân biệt được.
5. Điền bình đã cấp nhưng chưa thu vỏ theo người, phòng ban hoặc khu vực nếu có số liệu.
6. Điền chênh lệch giao nhận vỏ đầu kỳ với từng nhà cung cấp nếu cần nối tiếp việc đối chiếu cũ.
7. Xem lại và ghi nhận tồn ban đầu một lần.

Thiếu thông tin thì giữ **Chưa thiết lập**, không tự coi là hết nước. Nếu chỉ biết tổng vỏ đang ở các bộ phận, cho ghi **Chưa xác định nơi giữ** ở tồn ban đầu; việc phân bổ lại sau đó phải có lịch sử và giữ nguyên tổng số.

Sau khi ghi nhận, không ghi đè tồn đầu để sửa số. Dùng phiếu điều chỉnh có lý do. Mốc bắt đầu nước độc lập với mốc kho vật tư 26/11/2026.

## 6. Nhập nước

Biểu mẫu gồm ngày, giờ thực tế nếu biết, nhà cung cấp, đơn đặt liên quan nếu có, từng loại nước và số lượng thực nhận. Số phiếu giao hàng, giá trị mua và tệp đính kèm là phần bổ sung khi sử dụng, không bắt buộc để quản lý số lượng.

Có thể nhập cùng lúc nhiều loại nước trên một phiếu. Nhập từ đơn đặt thì điền sẵn phần còn chờ; người nhận kiểm tra và sửa theo hàng thực tế, không tự ghi đủ theo số đã đặt.

Nếu giao bình mới và lấy vỏ cũ cùng chuyến, biểu mẫu có hai phần rõ ràng: **Nước nhận vào** và **Vỏ giao lại**. Hai phần có số lượng độc lập. Có thể nhận 10 bình và chỉ trả 7 vỏ; hệ thống ghi đúng 10 và 7.

Khi bấm ghi nhận, thực hiện cùng một giao dịch: kiểm tra phiếu và số tồn vỏ, tăng nước, giảm vỏ thực trả, cập nhật đơn đặt, lưu lịch sử và làm mới cảnh báo. Một phần không hợp lệ thì toàn bộ lần ghi nhận chưa có hiệu lực.

Nháp không tăng tồn. Ngày giao dự kiến đến hạn hoặc nhà cung cấp báo đã giao cũng không tự làm tăng tồn; người sử dụng ghi nhận số đã nhận thực tế.

## 7. Cấp nước và nhận lại nước còn nguyên

Phiếu cấp ghi được **người nhận**, **phòng ban** hoặc **khu vực sử dụng**. Cần ít nhất một nơi nhận rõ ràng. Người dùng tìm và chọn từ gợi ý đang có; thông tin phòng ban tự điền theo người khi phù hợp. Có thể ghi mục đích và ghi chú.

Trước khi ghi nhận, biểu mẫu cho xem **Đang còn → Số cấp → Còn sau khi cấp** ở từng dòng. Máy chủ kiểm tra lại toàn bộ số lượng trước khi ghi, kể cả trường hợp hai tài khoản thao tác đồng thời. Không cho cấp vượt tồn hoặc ghi lùi ngày làm âm tồn lịch sử.

Với bình 19L, cấp Q bình làm giảm Q bình đầy trong kho và tăng Q bình đã cấp chưa thu vỏ ở nơi nhận. Chưa tự tạo Q vỏ rỗng tại kho vì vỏ vẫn đang ở nơi sử dụng.

Với nước chai, cấp theo thùng hoặc thùng và chai lẻ sau khi đã thiết lập quy cách. Nước chai không có sổ thu vỏ trong phạm vi này.

Nước đã cấp nhưng còn nguyên, đủ điều kiện sử dụng có thể **Nhận lại nước** theo phiếu cấp nguồn. Nhận lại bình còn đầy đồng thời giảm số bình nơi nhận còn phải trả. Nhận lại nước còn nguyên và nhận vỏ rỗng là hai thao tác khác nhau; tổng các lần nhận lại/thu vỏ/xử lý mất không vượt lượng đã cấp chưa xử lý.

Không quản lý phần nước còn lại theo lít trong một bình đã mở. Số nước dùng được trong kho tính theo bình đầy có thể cấp.

## 8. Theo dõi vỏ bình

### 8.1. Ba câu hỏi cần trả lời

- Trong kho đang có bao nhiêu vỏ rỗng mỗi loại?
- Người, phòng ban hoặc khu vực nào đã nhận bình và còn chưa trả bao nhiêu vỏ?
- Từng nhà cung cấp đã giao vào và nhận lại bao nhiêu vỏ trong kỳ?

Bình đầy luôn đi kèm một vỏ. Trên màn hình tồn nước chỉ tính lượng nước dùng được; trên màn hình vỏ có thể đối chiếu cả vỏ đi cùng bình đầy. Không cộng bình đầy và vỏ của chính bình đó thành hai vỏ.

### 8.2. Quy tắc thay đổi số lượng

| Việc xảy ra | Bình đầy trong kho | Vỏ rỗng trong kho | Bình đã cấp chưa thu vỏ |
|---|---:|---:|---:|
| Nhận Q bình từ nhà cung cấp | +Q | Không đổi | Không đổi |
| Cấp Q bình cho nơi sử dụng | −Q | Không đổi | +Q tại nơi nhận |
| Thu R vỏ rỗng từ nơi sử dụng | Không đổi | +R | −R tại nơi trả |
| Nhận lại R bình vẫn đầy | +R | Không đổi | −R tại nơi trả |
| Trả E vỏ rỗng cho nhà cung cấp | Không đổi | −E | Không đổi |

Nhập bình và trả vỏ cùng chuyến là tổng tác động của hai hàng tương ứng. Vỏ đang chờ trả nhà cung cấp vẫn nằm trong số vỏ tại kho; chỉ giảm khi giao vỏ thực tế.

Nhận vỏ liên kết được nhiều lần cấp; biểu mẫu gợi ý các lần còn chưa thu, cho phân bổ số trả rồi kiểm tra tổng tại máy chủ. Không tự chọn một lần cấp không liên quan. Trả nhà cung cấp không vượt số vỏ đang giữ. Việc đổi vỏ giữa hai loại bình chỉ được hỗ trợ khi quy cách nhà cung cấp đã được xác nhận, không tự xem hai loại là tương đương.

Vỏ mất, hỏng hoặc có chênh lệch được xử lý bằng phiếu có lý do và người/nơi liên quan. Việc này không tự sinh nước mới hoặc tự xóa chênh lệch với nhà cung cấp.

Phần đối chiếu nhà cung cấp hiển thị **chênh lệch giao nhận vỏ** từ số đầu kỳ, số nhận và số trả. Chưa gọi số này là tiền cọc hoặc khoản phải trả vì chưa có thỏa thuận mua/đổi/mượn bình. Theo dõi tiền cọc chỉ bổ sung khi người dùng có yêu cầu và quy tắc cụ thể.

## 9. Đơn đặt nước

Đơn gồm nhà cung cấp, ngày đặt, ngày cần nhận, loại nước, số lượng đặt, ghi chú và lịch nguồn nếu tạo từ lịch. Nhu cầu trả vỏ có thể ghi dự kiến; số vỏ thực trả lấy từ phiếu giao nhận.

Trạng thái hiển thị: **Nháp → Đã đặt → Đã nhận một phần → Đã nhận đủ**. Có thêm **Đã hủy** cho phần chưa nhận và **Đã đóng phần còn lại** khi nhà cung cấp không giao tiếp.

Mỗi đơn nhận được nhiều lần. Số đã nhận tính từ các phiếu thực nhận còn hiệu lực; số còn chờ bằng số đặt trừ số nhận thực tế và phần đã đóng/hủy. Không cộng đơn đặt vào tồn kho hiện có.

Nếu nhận vượt số đặt, yêu cầu điều chỉnh đơn có lý do hoặc ghi nhận phần mua bổ sung rõ ràng. Không âm thầm làm số còn chờ thành số âm. Hủy/đóng phần còn lại không đảo hàng đã nhập. Đảo một phiếu nhập phải cập nhật lại số đã nhận của đơn, giữ lịch sử và kiểm tra các giao dịch phát sinh sau đó.

**Đã đặt** là trạng thái người sử dụng xác nhận sau khi đã liên hệ nhà cung cấp. Ứng dụng không gửi email, tin nhắn hay đặt hàng tự động.

## 10. Lịch đặt hàng nước

### 10.1. Hai cách xem

**Lịch tháng** để nhìn ngày cần đặt/ngày dự kiến giao. **Danh sách sắp đến** để thao tác nhanh, gồm hôm nay, tuần này và các lần quá hạn. Hai cách xem dùng cùng dữ liệu, cùng bộ lọc nhà cung cấp và loại nước.

Mỗi mục có ngày cần đặt, ngày cần nhận, nhà cung cấp, các loại nước/số lượng dự kiến và trạng thái. Dùng nhãn **Chưa đặt**, **Đã đặt**, **Chờ nhận**, **Đã nhận đủ**, **Đã bỏ qua**. **Quá ngày đặt** và **Quá ngày giao** là hai nhãn riêng để không hiểu sai việc cần làm.

### 10.2. Lịch một lần và lịch lặp

Giai đoạn đầu hỗ trợ lịch một lần và lặp hằng tuần/cách tuần. Người sử dụng chọn thứ đặt và số ngày dự kiến từ lúc đặt đến lúc nhận. Ngày nghỉ được dời riêng từng lần hoặc bỏ qua có ghi chú; chưa tự suy diễn lịch nghỉ của công ty.

Lịch lặp hiển thị các lần trong khoảng đang xem và khoảng sắp đến, không sinh vô hạn bản ghi. Mỗi lần có định danh ổn định theo lịch và ngày dự kiến gốc. Việc dời ngày giữ liên kết với lần gốc để tránh xuất hiện hai lần đặt cho cùng một việc.

Lịch tháng cố định, quy tắc ngày cuối tháng và lịch nghỉ tự động là phần mở rộng sau khi luồng tuần được thử ổn định; không gộp vào lần đầu nếu chưa có nhu cầu thực tế.

### 10.3. Từ lịch đến đặt và nhận hàng

1. Mở một lần cần đặt, xem tồn hiện tại và các đơn chưa nhận.
2. Bấm **Tạo đơn từ lịch**; điền sẵn nhà cung cấp, loại nước và số lượng dự kiến.
3. Kiểm tra số lượng, lưu nháp hoặc xác nhận **Đã đặt** sau khi liên hệ.
4. Khi hàng đến, mở đúng đơn và bấm **Ghi nhận hàng nhận**.
5. Ghi số nước thực nhận và vỏ thực trả; tồn và trạng thái đơn cập nhật sau khi lưu thành công.

Một lần lịch chỉ gắn một đơn gốc, được chặn trùng tại cơ sở dữ liệu. Hai tài khoản cùng bấm tạo sẽ nhận cùng đơn đã tạo. Đặt bổ sung là thao tác riêng có căn cứ, không tạo thêm do bấm lặp hoặc mất mạng.

Sửa lịch lặp cho tương lai giữ nguyên các đơn đã tạo và các lần đã thực hiện. Nếu tuần đó đã có đơn chờ, hiển thị rõ để người sử dụng kiểm tra trước khi đặt tiếp. Chỉ xóa được lịch/đơn nháp chưa có liên kết; lịch đã dùng được ngừng áp dụng và giữ lịch sử.

Khi ứng dụng không chạy, không gửi nhắc nền hoặc tự đặt nước. Khi mở lại, tính lại việc quá hạn theo ngày giờ Việt Nam. Nhắc trong ứng dụng là phạm vi lần đầu; email, thông báo trên điện thoại và dịch vụ lịch bên ngoài chỉ bổ sung khi được yêu cầu.

## 11. Cảnh báo và đề xuất đặt thêm

| Lượng hiện có | Trạng thái |
|---|---|
| Chưa thiết lập tồn | Chưa thiết lập |
| Bằng 0 | Hết nước |
| Lớn hơn 0 và dưới 5 đơn vị tương ứng | Cần đặt thêm |
| Bằng hoặc lớn hơn 5 | Còn theo ngưỡng đã đặt |

Cảnh báo của bình chỉ tính bình đầy còn có thể cấp; vỏ rỗng và bình đã cấp không làm tăng số này. Chai tính theo lượng quy đổi về thùng đã nêu ở mục 3.

Sau mỗi phiếu có hiệu lực, tính lại cảnh báo của các loại liên quan. Khi tăng tồn lên đủ ngưỡng, cảnh báo tự hết. Đơn đang chờ không làm mất cảnh báo tồn thấp; nhãn bổ sung ghi **Đã đặt, còn chờ …** và nút dẫn tới đơn đó. Như vậy vừa biết còn ít nước vừa tránh đặt trùng.

Cảnh báo là trạng thái hiện tại của từng loại, không tạo thêm một thông báo giống nhau sau mỗi lần bấm xem. Nơi hiển thị gồm Tổng quan chung, Tổng quan nước và danh sách việc cần làm trong Nước uống.

Lượng đề nghị đặt có thể tính khi đã có **mức muốn dự trữ**: mức dự trữ trừ tồn hiện có và phần đã đặt còn chờ. Mức 5 là ngưỡng nhắc, không tự coi là số phải đặt hoặc mức dự trữ mục tiêu. Khi chưa thiết lập mục tiêu, để người sử dụng nhập số cần đặt; không tự bịa dự báo tiêu thụ.

## 12. Kiểm kê, điều chỉnh, sửa sai và khóa tháng

Kiểm kê có các phần: nước đầy trong kho, vỏ rỗng trong kho và bình đã cấp chưa thu vỏ theo nơi giữ. Phần số theo sổ được chụp tại thời điểm kiểm kê; nhập số thực tế và lý do cho từng chênh lệch.

Nếu đã có giao dịch ảnh hưởng sau khi chụp số sổ, yêu cầu lấy lại số sổ trước khi ghi nhận kiểm kê. Giữ các số thực tế đã nhập để người sử dụng đối chiếu, không âm thầm ghi đè.

Phiếu đã ghi nhận giữ nguyên nội dung; sửa bằng đảo tác động hoặc điều chỉnh có căn cứ. Không cho đảo một phiếu làm sai các lần thu vỏ, nhập lại hoặc cấp đã liên kết; hướng dẫn xử lý các phiếu phụ thuộc trước. Đảo phiếu cũng là một giao dịch, chỉ có hiệu lực một lần.

Khóa tháng nước độc lập với kho vật tư. Đơn đặt và lịch tương lai vẫn xem/sửa phần chưa thực hiện được; nhập xuất thực tế trong tháng đã khóa bị chặn. Mở lại kỳ cần lý do và giữ nhật ký.

## 13. Báo cáo

### 13.1. Nhập – xuất – tồn nước

Lọc theo tháng, quý, năm hoặc khoảng ngày; tách từng loại nước. Cột gồm tồn đầu, nhận mua, cấp, nhận lại còn nguyên, điều chỉnh tăng/giảm và tồn cuối.

`Tồn cuối = Tồn đầu + Nhập mua + Nhận lại + Điều chỉnh tăng − Cấp − Điều chỉnh giảm`.

Phiếu đảo làm giảm/triệt tiêu tác động ở đúng nhóm của phiếu gốc theo cách trình bày nhất quán với kho hiện có. Đơn đặt và lịch nhắc không phải là lượng nhập.

### 13.2. Cấp cho ai và dùng ở đâu

Theo người, phòng ban, khu vực, loại nước và thời điểm cấp. Hiển thị lượng đã cấp, lượng nhận lại còn nguyên, lượng cấp ròng; riêng bình 19L có thêm số chưa thu vỏ. Báo cáo không coi toàn bộ bình đã cấp là đã uống hết.

### 13.3. Vỏ bình

Sổ vỏ tại kho: đầu kỳ, thu từ nơi sử dụng, trả nhà cung cấp, tăng/giảm có căn cứ và cuối kỳ. Danh sách nơi giữ bình chưa trả vỏ, có ngày cấp và số ngày chưa thu. Đối chiếu riêng từng nhà cung cấp theo đầu kỳ, nhận và trả thực tế.

### 13.4. Đặt và nhận nước

Đơn đã đặt, đã nhận, còn chờ, giao thiếu, giao trễ, đóng phần còn lại. Từ dòng báo cáo mở lại đơn và các phiếu giao nhận liên quan.

Các báo cáo có **Xuất Excel**, giữ bộ lọc và đơn vị hiển thị. Ngày trong báo cáo theo Việt Nam. Các bảng tính tải ra là báo cáo đối chiếu; bản sao lưu đầy đủ tiếp tục dùng chức năng sao lưu hệ thống.

## 14. Tích hợp vào ứng dụng hiện tại

| Phần hiện có | Việc bổ sung |
|---|---|
| Thanh điều hướng | Thêm Nước uống và vị trí hiện tại trong trang |
| Tổng quan | Khối tồn nước, cảnh báo và lần đặt/giao gần nhất; giữ riêng số của hai kho |
| Tìm nhanh | Tìm loại nước, phiếu nước và đơn đặt; nhãn nhóm rõ ràng |
| Danh mục nhân sự/phòng ban | Dùng chung để chọn người nhận; lưu tên/phòng ban tại lúc ghi phiếu |
| Cài đặt | Tồn ban đầu, quy cách, ngưỡng, nhà cung cấp và thiết lập lịch |
| Nhật ký | Bổ sung tên thao tác nước, vỏ, đơn đặt và lịch bằng tiếng Việt |
| Báo cáo chung | Có đường dẫn sang báo cáo Nước uống; giữ dữ liệu vật tư/thư riêng đúng phạm vi |
| Lưu tệp | Cho đính kèm phiếu giao/đơn nước bằng luồng tệp riêng tư đang có |
| Sao lưu/khôi phục | Bao gồm nước, vỏ, lịch, đơn và các tệp liên quan |

Không chỉ thêm menu rồi lọc ở trình duyệt. Phạm vi dữ liệu phải đúng từ truy vấn, xuất báo cáo, tìm nhanh, cảnh báo đến sao lưu và kiểm tra khôi phục.

## 15. Phương án dữ liệu và phần máy chủ

### 15.1. Tổ chức riêng nghiệp vụ nước

Đề xuất bảng riêng cho nước vì việc luân chuyển vỏ và nhận nhiều lần theo đơn khác với sổ hai kho hiện tại. Dùng chung cơ sở dữ liệu, xác thực thành viên, khóa chống trùng, nhật ký, định dạng, nơi lưu tệp và nền giao diện. Phần ghi số lượng của nước được kiểm tra riêng, không gọi nguyên luồng kho vật tư đang có các điều kiện cố định cho kho chính/kho phụ.

Các nhóm dữ liệu dự kiến:

| Nhóm | Nội dung |
|---|---|
| Loại nước và quy cách | Ba loại nước, đơn vị, quy đổi, ngưỡng, ngày áp dụng |
| Loại vỏ và nhà cung cấp | Vỏ tương ứng bình 19L, thông tin đơn vị giao nhận |
| Phiếu nước và các dòng | Nhập, cấp, nhận lại, thu/trả vỏ, điều chỉnh, phiếu đảo |
| Sổ biến động và số dư | Nước đầy, vỏ rỗng, bình đã cấp chưa thu; tách loại và nơi giữ |
| Tồn đầu nước/vỏ | Ngày bắt đầu, số chốt từng nơi giữ, đối chiếu ban đầu |
| Đơn đặt và các dòng | Đặt bao nhiêu, nhận bao nhiêu, còn chờ bao nhiêu |
| Liên kết giao nhận | Đơn nào có những lần giao nào, liên kết đến đúng dòng phiếu |
| Lịch đặt và các lần thay đổi | Quy tắc lặp, lần một lần, dời/bỏ qua và đơn được tạo từ lịch |
| Kiểm kê và kỳ nước | Số sổ tại mốc kiểm kê, số thực tế, khóa/mở tháng |

Sổ biến động lưu đầy đủ tăng/giảm; số dư hiện tại là phần được cập nhật cùng giao dịch và có thể đối chiếu lại với sổ. Nước và vỏ có quan hệ rõ ràng để kiểm tra một lần cấp không bị thu trả quá số đã cấp.

### 15.2. Các điều kiện bắt buộc tại cơ sở dữ liệu

- Chỉ thành viên đang được phép dùng ứng dụng mới đọc/ghi được.
- Số lượng phải đúng đơn vị và lớn hơn 0; số dư nước/vỏ mới không được âm.
- Khóa các số dư liên quan theo cùng thứ tự khi ghi nhiều loại, tránh hai người cùng trừ một số tồn.
- Một lần bấm có khóa chống trùng; gửi lại do mất kết nối không tạo hai phiếu hay hai lần giao.
- Phiếu/đơn/lịch có phiên bản để từ chối ghi đè bản người khác vừa sửa.
- Mã phiếu và số thứ tự được cấp tại máy chủ; không dựa vào số đang nhìn thấy trên giao diện.
- Phiếu nhập, trả vỏ, liên kết đơn và nhật ký của cùng một lần giao nhận cùng thành công hoặc cùng chưa ghi.
- Kiểm tra lần nhận còn lại của đơn, lần thu vỏ còn lại của nơi giữ, kỳ khóa và số dư lịch sử ngay tại máy chủ.
- Phiếu đã ghi nhận, sổ biến động và nhật ký không cho sửa/xóa trực tiếp.
- Mỗi lệnh thay đổi nước, vỏ, lịch hoặc đơn đều tăng dấu phiên bản dữ liệu phục vụ làm mới và sao lưu.

Tên bảng, biến và mã trạng thái chỉ nằm trong phần triển khai. Giao diện dùng tên nghiệp vụ tiếng Việt, lỗi chỉ rõ dòng cần sửa và giữ nội dung đang nhập.

## 16. Tốc độ, đồng bộ và lưu trữ

Màn hình đầu lấy một lần dữ liệu tổng hợp cho ba loại nước, cảnh báo, vỏ và việc sắp đến. Danh sách phiếu/đơn có phân trang và lọc tại máy chủ; lịch chỉ tải khoảng đang xem. Không tải toàn bộ lịch sử mỗi lần mở thẻ tồn.

Dùng cơ chế gộp lần đọc và bộ nhớ đệm đang có. Ghi nước thành công làm mới phần nước và khối Tổng quan liên quan. Khi tab đang mở, kiểm tra phiên bản nhẹ khoảng 30 giây/lần và khi quay lại cửa sổ; tạm dừng kiểm tra định kỳ khi tab bị ẩn. Chỉ đọc lại nội dung khi phiên bản hoặc ngày Việt Nam thay đổi. Chu kỳ này sẽ đo lại khi thử, không bật tải dồn toàn bộ ứng dụng.

Chỉ báo **Đã ghi nhận** sau khi máy chủ xác nhận. Phần xem trước số còn lại cập nhật ngay lúc nhập; khi mất kết nối, giữ biểu mẫu và khóa chống trùng để thử lại. Không ngầm ghi phiếu trong lúc chưa có kết nối rồi báo đã lưu.

Sao lưu hiện tại chụp cả cơ sở dữ liệu nên bảng mới nằm trong bản chụp. Tuy nhiên vẫn phải bổ sung số kiểm tra và dấu đối chiếu riêng cho nước, vỏ, đơn/lịch khi phục hồi; không chỉ kiểm tra số bảng vật tư/thư cũ. Cập nhật dấu dữ liệu sau mọi thay đổi nước để tránh bỏ qua một bản sao lưu dù vừa có phiếu nước mới.

Nếu dùng tệp đính kèm, mở rộng kiểm tra nơi gắn tệp cho phiếu/đơn nước, giữ chống trùng, giới hạn dung lượng và quyền truy cập hiện có. R2 tiếp tục ở trạng thái chưa kết nối cho đến khi có cấu hình. Lịch trong ứng dụng dùng dữ liệu tại máy; lần đầu không cần thêm dịch vụ lịch hoặc dịch vụ nhắc trả phí.

## 17. Trình tự triển khai sau khi kế hoạch được duyệt

| Bước | Công việc | Điều kiện hoàn thành |
|---|---|---|
| 1. Bảo vệ dữ liệu | Lưu bản sao dữ liệu đang dùng; dựng bộ thử riêng; ghi số đối chiếu 180 mặt hàng | Mở lại được bản sao và có số đối chiếu trước thay đổi |
| 2. Nền dữ liệu nước | Danh mục, quy cách, phiếu, sổ nước/vỏ, quyền truy cập và chống trùng | Kiểm tra máy chủ đạt trên dữ liệu riêng |
| 3. Nhập/cấp/thu trả vỏ | Biểu mẫu, chi tiết, quay lại, liên kết nơi giữ và nhà cung cấp | Các luồng số lượng và sửa sai đạt |
| 4. Đặt và nhận nhiều lần | Đơn, giao một phần, nhập và trả vỏ cùng chuyến | Tồn, số đã nhận và phần còn chờ khớp |
| 5. Lịch đặt và cảnh báo | Lịch một lần/tuần, dời/bỏ qua, liên kết đơn, cảnh báo dưới 5 | Đúng ngày, đúng ngưỡng, không sinh đơn trùng |
| 6. Kiểm kê/báo cáo/tích hợp | Khóa tháng nước, báo cáo, Tổng quan, tìm nhanh, tệp và sao lưu | Các trang dùng cùng số; khôi phục kiểm tra được dữ liệu mới |
| 7. Thử và bàn giao local | Kiểm tra trình duyệt, đồng thời, mạng lỗi, hồi quy tính năng cũ | Đủ tiêu chí ở mục 18; có báo cáo và localhost chạy ổn định |

Đây là thứ tự thực hiện, chưa phải cam kết thời lượng. Chỉ sau bước kiểm tra trên bộ riêng mới nâng cấp bộ dữ liệu local đang dùng. Không nạp dữ liệu giao dịch nước mẫu vào bộ kho thật để tiện trình diễn.

## 18. Các tình huống phải kiểm tra

| Tình huống | Kết quả cần đạt |
|---|---|
| Tồn bình 6 → 5 | Chưa báo dưới ngưỡng |
| Tồn bình 5 → 4 | Cảnh báo đúng loại bình |
| Tồn chai dưới đúng `5 × K` chai | Cảnh báo dưới 5 thùng; hiển thị đúng phần chai lẻ |
| Một loại bình hết, loại kia còn nhiều | Loại hết vẫn báo riêng |
| Chưa nhập tồn/quy cách | Hiện chưa thiết lập, không báo hết giả |
| Lưu nháp, sửa nháp hoặc hủy nháp | Tồn và số vỏ không đổi |
| Hai tài khoản cấp cùng lúc vượt tổng tồn | Chỉ số phiếu còn đủ tồn được ghi; không âm |
| Bấm ghi hai lần/thử lại sau mất phản hồi | Chỉ có một phiếu hoặc một lần giao nhận |
| Nhận 10 bình, trả 7 vỏ | Nước +10, vỏ rỗng −7, đối chiếu nhà cung cấp đúng từng số |
| Cấp 3 bình, thu 2 vỏ | Kho nước −3; nơi nhận còn 1 bình chưa trả vỏ; kho vỏ +2 |
| Thu vỏ hoặc nhận lại bình đầy vượt lượng chưa trả | Từ chối toàn bộ thao tác |
| Trả vỏ nhà cung cấp vượt số rỗng đang giữ | Không ghi cả phiếu hỗn hợp nhập/trả vỏ |
| Nhận 2/3 đơn rồi nhận phần còn lại | Tồn tăng đúng từng lần; đơn hoàn tất đúng thời điểm |
| Hủy phần chưa giao của đơn đã nhận một phần | Giữ nguyên lượng thực nhận và lịch sử |
| Đơn đang chờ, tồn vẫn dưới ngưỡng | Hiện cả cảnh báo tồn và số đang chờ; không cộng tồn tương lai |
| Hai tài khoản tạo đơn từ cùng một lần lịch | Gắn một đơn gốc duy nhất |
| Dời/bỏ một lần lịch hoặc sửa chuỗi | Giữ các đơn đã tạo và lịch sử; không tự sinh thêm đơn |
| Qua nửa đêm/tháng mới, mở lại sau khi tắt máy | Ngày Việt Nam và việc quá hạn được tính đúng |
| Đảo phiếu nhập hoặc cấp đã có liên kết | Kiểm tra phụ thuộc, cập nhật đơn/vỏ và không đảo hai lần |
| Kiểm kê có giao dịch xen giữa | Báo số sổ thay đổi, giữ số thực tế đã gõ |
| Ghi lùi ngày/tháng đã khóa | Từ chối đúng quy tắc; kỳ nước và vật tư độc lập |
| Báo cáo tháng, quý, năm | Tồn cuối kỳ trước bằng đầu kỳ sau; công thức nhập xuất tồn khớp |
| Thay quy cách/tên/phòng ban | Lịch sử và cách quy đổi của phiếu cũ giữ nguyên |
| Chưa đăng nhập/tài khoản ngừng dùng | Không đọc/ghi, tải tệp hay tải sao lưu được |
| Sao lưu, khôi phục vào thư mục riêng | Đủ phiếu, đơn, lịch, nước, vỏ, tệp; số dư và liên kết khớp |
| Quay lại, làm mới, thao tác bàn phím | Giữ bộ lọc, tab/tháng lịch; nút và trường có nhãn rõ |
| Hồi quy kho vật tư và thư gửi | Không thay đổi 180 mặt hàng, số chốt, báo cáo và luồng đang dùng |

## 19. Đầu ra khi bắt đầu xây

Đầu ra gồm tab Nước uống có đủ luồng trên, hướng dẫn dùng ngắn bằng tiếng Việt, các thay đổi cơ sở dữ liệu có kiểm soát, bộ kiểm tra riêng và báo cáo kết quả. Khi bàn giao local, nêu rõ dữ liệu nào người dùng đã cung cấp, dữ liệu nào chưa thiết lập và phần nào chưa kết nối dịch vụ thật.

Các nguyên tắc giao diện đã đối chiếu với kỹ năng UI/UX đang có: nhãn dễ đọc, thao tác bàn phím, quay lại có ngữ cảnh, ngày Việt Nam và cảnh báo không chỉ dựa vào màu. Tra cứu kỹ năng không có mẫu lịch đặt nước đủ sát nghiệp vụ; bố cục lịch và quy tắc giao nhận trong tài liệu này là phương án đề xuất dựa trên ứng dụng hiện tại, không phải một mẫu đã được kiểm chứng sẵn.

**Ghi nhận tại thời điểm lập kế hoạch (trước lượt triển khai):** xem cấu trúc ứng dụng và viết tài liệu này. Chưa thêm menu, chưa tạo bảng, chưa chạy thay đổi cơ sở dữ liệu và chưa khởi động lại ứng dụng để triển khai Nước uống.
