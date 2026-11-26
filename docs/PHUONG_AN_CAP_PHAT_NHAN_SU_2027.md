# Cấp phát đồng phục và bảo hộ theo nhân sự

Cập nhật: 26/11/2026. Áp dụng cho web trên máy tính, dùng chung hai tài khoản hiện có.

## 1. Phần đã có trong ứng dụng

- Danh sách đơn vị gồm bảy phòng/bộ phận và hai nhánh, mỗi nhánh có bảy khu vực. Hai khu vực cùng tên A01 được phân biệt bằng mã `BH-A01` và `TTTM-A01`; các khu vực còn lại dùng cách đặt mã tương tự.
- Nhân sự có mã riêng, họ tên, đơn vị, chức vụ, chức danh, giới tính, ngày vào làm, ngày nghỉ việc và trạng thái sử dụng. Cơ sở dữ liệu đã dành chỗ lưu cỡ theo từng loại trang phục; màn hình khai báo cỡ sẽ được hoàn thiện theo quy chế thực tế.
- Có thể thêm, sửa từng người và nhập danh sách tại **Cài đặt → Nhập dữ liệu**. Cùng mã nhân sự thì cập nhật đúng người đó; người trùng tên, khác mã vẫn là hai người riêng biệt. Tệp cập nhật không tự ngừng sử dụng những người vắng mặt. Thông tin bổ sung để trống trong tệp giữ nguyên giá trị cũ; muốn xóa giá trị dùng màn hình sửa từng người.
- Danh sách nhân sự tải 50 người mỗi trang. Ô chọn người ở cấp phát, nước uống và báo cáo tìm theo mã hoặc tên, tải tối đa 12 gợi ý mỗi lần. Dữ liệu tải chung giới hạn 100 nhân sự; xuất danh sách mới lấy toàn bộ.
- Phiếu cấp phát hiện tại ghi một người, nhiều mặt hàng, dùng cho các lần cấp riêng lẻ. Phiếu nhận lại liên kết dòng cấp nguồn; số lượng nhận lại không vượt lượng còn được trả. Khi mở nhận lại, chỉ tải các dòng cấp còn được trả của người vừa chọn.
- Thư gửi nhập tên trực tiếp và gợi ý từ lịch sử, không buộc người gửi phải có trong danh sách nhân sự. Báo cáo thư theo tên có thể gộp người trùng họ tên; báo cáo vật tư vẫn dựa trên mã nhân sự.

**Cập nhật sau khi nhận quy định số 138:** đã triển khai bộ tính định mức, lập đợt, giao thực tế, lịch sử và ký nhận. Giữ hai trường hợp định mức chồng lấn và năm bắt đầu chu kỳ hai năm để xử lý sau theo lựa chọn của người dùng. Cấp bổ sung không trừ định mức định kỳ. Hướng dẫn thực hiện nằm tại [Hướng dẫn cấp phát theo quy định 138](./HUONG_DAN_CAP_PHAT_DONG_PHUC_138.md).

## 2. Phải rút ra những gì từ quy chế

Khi nhận tài liệu, lập bảng đối chiếu từng điều khoản với cách áp dụng. Mỗi điểm chưa rõ phải ghi riêng, không ngầm coi là một quy tắc:

| Nội dung | Cần xác định |
|---|---|
| Đối tượng | Đơn vị, chức vụ, chức danh, nhóm công việc và các điều kiện thực tế khác |
| Thời điểm xét | Ngày chốt danh sách, ngày hiệu lực, điều kiện với người mới vào/nghỉ/chuyển việc |
| Danh mục được cấp | Loại trang phục, kiểu, giới tính nếu có, cỡ, đơn vị tính và mặt hàng kho tương ứng |
| Định mức | Số lượng mỗi loại, chu kỳ, cách tính lẻ năm nếu có |
| Phần đã cấp | Có trừ hay không; trừ cấp định kỳ, cấp bổ sung, cấp sự kiện như thế nào |
| Nhận lại và đổi cỡ | Có khôi phục quyền nhận hay không; hàng dùng được và không dùng được xử lý ra sao |
| Ngoại lệ | Trường hợp vượt mức, thay thế mặt hàng, người xác nhận và căn cứ cần lưu |
| Thay đổi quy chế | Ngày hiệu lực của mỗi phiên bản, cách xử lý đợt đã lập hoặc đã cấp một phần |

Kết quả cần là bảng quy tắc đọc được bằng tiếng Việt, có dẫn chiếu mục/điều của tài liệu. Chỉ đưa quy tắc đã xác định vào chức năng tính tự động.

## 3. Luồng cấp hàng loạt theo năm

1. **Tạo đợt:** đặt tên, năm, ngày chốt danh sách, mục đích, đơn vị tham gia và quy chế áp dụng. Có thể lập đợt cho toàn công ty hoặc từng nhánh/phòng ban.
2. **Chọn nhân sự:** chọn theo đơn vị hoặc danh sách mã. Hiển thị số người được chọn, chưa đủ thông tin, đã nghỉ và có khả năng trùng mã. Không tạo thêm một người chỉ vì tên được viết khác.
3. **Chụp thông tin dùng xét:** lưu mã, tên, đơn vị, chức vụ/chức danh, điều kiện hưởng và cỡ tại ngày chốt. Khi nhân sự chuyển đơn vị sau đó, đợt đã xác nhận vẫn tra được thông tin cũ.
4. **Tính nhu cầu:** mỗi dòng cho biết được hưởng bao nhiêu, đã được tính là đã cấp bao nhiêu, còn được nhận bao nhiêu và căn cứ. Quy tắc khấu trừ chỉ bật khi có điều khoản tương ứng. Thiếu cỡ hoặc thiếu điều kiện thì đánh dấu để bổ sung, không đoán.
5. **Đối chiếu tồn kho chính:** gom nhu cầu theo mặt hàng và cỡ, so với số còn có thể cấp. Kho phụ vẫn có số lượng riêng, không tự dùng hàng kho phụ để bù thiếu kho chính. Việc chuyển kho hoặc xuất biếu tặng tuân theo luồng hiện có.
6. **Chốt danh sách dự kiến:** giữ phiên bản danh sách và quy tắc. Bản dự kiến chưa làm giảm tồn và chưa được tính là đã cấp thực tế. Nếu muốn giữ hàng cho đợt, cần cơ chế giữ hàng riêng có thời hạn và nút giải phóng, không tự biến dự kiến thành giữ hàng.
7. **Ghi cấp thực tế:** lọc theo đơn vị/điểm giao, chọn những người thực nhận, nhập số lượng thực giao và ngày giờ. Có thể cấp một phần, cấp bù cỡ còn thiếu và tiếp tục ở lần sau.
8. **Đối chiếu cuối đợt:** xem đã nhận đủ, nhận một phần, chưa nhận, thiếu cỡ và ngoại lệ. Đóng đợt không tự phát sinh giao dịch cấp cho người chưa nhận.

Một người có thể nhận trong nhiều lần. Mỗi lần nhận có phiếu nguồn và các dòng vật tư cụ thể; không chỉ đánh dấu một ô “đã cấp” cho cả năm.

## 4. Luồng cấp bổ sung và sự kiện

Giữ thao tác nhanh một người/nhiều mặt hàng đang có. Bổ sung lựa chọn mục đích rõ nghĩa theo quy chế: định kỳ, nhân sự mới, sự kiện/hội nghị, đổi cỡ hoặc lý do khác. Không mặc định mọi lần cấp đều trừ vào định mức năm.

Với hội nghị hoặc sự kiện nhiều người, dùng chung cách lập đợt, chọn danh sách và ghi nhận giao thực tế. Người đã có mã phải được chọn từ danh sách; người nhận ngoài công ty cần nhánh xử lý riêng, không gắn nhầm cho nhân sự nội bộ. Cấp cho đầu mối của đơn vị cần phân biệt **đã giao cho đầu mối** và **đã giao đến từng nhân sự** để báo cáo 1.500 người không bị ghi nhận khống.

Đổi cỡ gồm phiếu nhận lại liên kết lần cấp cũ và phiếu cấp cỡ mới. Hàng không dùng được về kho phụ, vẫn được theo dõi số lượng. Cách tính quyền nhận sau đổi cỡ phải theo đúng quy chế.

## 5. Ghi dữ liệu và chống trùng

- Mã nhân sự là định danh nghiệp vụ; họ tên không dùng làm khóa. Chuyển đơn vị hoặc đổi tên không tạo lịch sử cấp phát mới rời rạc.
- Mỗi đợt có danh sách người tham gia, phiên bản quy tắc, nhu cầu và từng lần giao thực tế. Mỗi dòng giao liên kết với dòng phiếu kho.
- Mỗi thao tác ghi có mã yêu cầu riêng. Bấm hai lần hoặc gửi lại sau mất kết nối trả về kết quả cũ, không tạo thêm phiếu. Cùng mã nhưng nội dung khác phải bị từ chối.
- Khi hai người thao tác đồng thời, máy chủ kiểm tra phiên bản đợt, quyền nhận còn lại và tồn ngay trong giao dịch ghi. Không chỉ dựa vào con số đang hiện trên màn hình.
- Duyệt danh sách 1.500 người không có nghĩa ghi tất cả trong một yêu cầu dài. Xử lý những lượt nhận đã chọn theo nhóm nhỏ, có trạng thái kết quả từng người. Mỗi phiếu của một người được ghi trọn vẹn hoặc hoàn tác trọn vẹn.
- Nếu nhóm xử lý có lỗi giữa chừng, hiển thị chính xác phần đã ghi và phần chưa ghi; chỉ gửi lại phần chưa ghi. Không thông báo “đã cấp toàn đợt” khi mới hoàn thành một phần.
- Ghi sai dùng phiếu đảo/điều chỉnh có lý do và liên kết chứng từ gốc. Không sửa trực tiếp sổ tồn hay xóa lịch sử.

## 6. Giữ ứng dụng nhẹ

Quy mô khoảng 1.500 nhân sự phù hợp với cách lưu từng người và từng dòng cấp trong PostgreSQL hiện tại; không cần tải cả danh sách vào tất cả màn hình hoặc lưu nhiều bản bảng tính để tra cứu.

- Lọc, tìm và phân trang ở máy chủ. Chỉ tải chi tiết cấp phát khi mở người hoặc đợt tương ứng.
- Lưu cỡ và thông tin xét cấp dưới dạng dữ liệu có cấu trúc; chỉ lưu chứng từ cần thiết. Không gắn ảnh/tệp nặng cho từng người nếu không có nhu cầu thực tế.
- Các báo cáo tổng hợp theo năm/đơn vị/mặt hàng/cỡ được tính từ phiếu đã ghi, có chỉ mục theo nhân sự, đợt và ngày cấp. Báo cáo nhiều dòng cần phân trang hoặc xuất theo phạm vi đã chọn.
- Bộ nhớ đệm dùng trong phiên đọc; ghi thành công phải xóa kết quả cũ liên quan. Giao diện có thể phản hồi ngay bằng trạng thái “Đang ghi”, nhưng chỉ coi là hoàn tất khi máy chủ xác nhận. Mất kết nối phải giữ nội dung đang nhập và cho thử lại an toàn.
- Khi kết nối R2 sau này, dùng nơi lưu riêng tư, gộp tệp trùng và giới hạn dung lượng; không mặc định bật dịch vụ tính phí. Hiện dữ liệu và tệp vẫn ở máy local. Chưa cấu hình kết nối R2 hay đưa dữ liệu thật lên GitHub.
- Bản sao lưu mã hóa phải chứa nhân sự, đơn vị, quy tắc, đợt cấp và phiếu kho. Sau phục hồi cần đối chiếu số lượng và dấu kiểm dữ liệu. Lần cập nhật này đã thêm đối chiếu nội dung nhân sự/đơn vị trong gói sao lưu mới; gói cũ vẫn đọc được.

## 7. Kết quả cần tra cứu cuối năm 2027

| Câu hỏi | Cách xem |
|---|---|
| Một người đã nhận gì? | Mã nhân sự → lịch sử, loại/cỡ, lượng, thời điểm, đợt, phiếu nguồn |
| Phòng ban/nhánh đã nhận bao nhiêu? | Bộ lọc đơn vị tại thời điểm cấp, tách từng mặt hàng và đơn vị tính |
| Ai chưa nhận hoặc mới nhận một phần? | Danh sách đợt so với các lần giao đã ghi |
| Vì sao người này được số lượng đó? | Thông tin xét cấp đã chụp + quy tắc và điều khoản áp dụng |
| Còn thiếu mặt hàng/cỡ nào? | Nhu cầu chưa giao so với tồn có thể cấp tại thời điểm xem |
| Đã giao cho đầu mối nhưng chưa giao đến ai? | Số lượng bàn giao trung gian và danh sách xác nhận thực nhận |
| Nhập, xuất, tồn tháng/quý/năm? | Sổ kho theo từng kho, từng mặt hàng, phiếu đã ghi và phiếu đảo |

## 8. Điều kiện để hoàn tất phần theo quy chế

Quy định đã được đọc và đưa vào phiên bản local. Bước tiếp theo khi có dữ liệu thật là cập nhật hồ sơ công việc/cỡ và lịch sử cấp theo mã nhân sự; kiểm tra quy cách xuất của từng loại; tạo đợt theo phạm vi thực tế. Các điểm đã chọn để xử lý sau vẫn giữ trạng thái chờ, không tự lấy một mức thay thế.

Phạm vi chức năng và các trường hợp đang chờ được ghi trong hướng dẫn quy định 138. Kế hoạch bên trên vẫn là định hướng cho việc mở rộng; không coi những phần mua sắm, giữ hàng riêng hoặc quy chế tương lai là chức năng đã hoàn tất.
