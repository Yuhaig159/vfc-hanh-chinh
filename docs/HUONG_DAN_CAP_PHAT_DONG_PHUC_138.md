# Đồng phục và bảo hộ lao động — hướng dẫn thử trên localhost

Cập nhật ngày 26/11/2026. Giao diện dành cho web trên máy tính.

## 1. Căn cứ và những điểm đã chốt

Đã đọc trực quan đủ bốn trang của Quy định số 138/QyĐ/VFC-NSHC, hiệu lực ngày 11/03/2026. Bản cung cấp là PDF quét, không có lớp chữ để trích tự động. Bảng định mức được chuyển thành 14 loại quản lý và 28 trường hợp đối tượng; găng tay và khẩu trang được tách để theo dõi riêng. Dòng áo thun tạp vụ vẫn được giữ, dù bản gốc lặp số thứ tự 12.

Dấu kiểm SHA-256 của bản gốc: `00f1d2b9b82bc698159f398411571faac12062504405bc88aa557bd29729dfa6`.

| Nội dung | Cách ứng dụng xử lý |
|---|---|
| Áo xanh VFC | 4, 3, 3, 2 hoặc 1 áo/năm tùy nhóm trong bảng; chọn nhóm công việc rõ ràng, không đoán từ tên phòng ban |
| Giày tây | 1 đôi/năm theo đối tượng NOD Sales/MKT hoặc công tác PCO tại khách sạn, resort, nhà hàng |
| Giày bảo hộ | 1 đôi/năm theo ngành, công việc và nhiệm vụ thực tế; không mặc định mọi người đi hiện trường đều được cấp |
| Quần áo BHLĐ / đồng phục PCO | Theo các dòng trong bảng; phải khai mặt hàng thực xuất cho một bộ |
| Áo mưa | 1 áo/năm cho nhân viên thuộc phạm vi làm việc tại ngày xét |
| Nón vải PCO | 2 nón/năm cho đối tượng trực tiếp công tác PCO tại hiện trường |
| Nón bảo hiểm / ba lô | 1 cái/2 năm; đã chọn chu kỳ cố định nhưng chưa chốt năm bắt đầu, nên chưa tự tính |
| Găng tay / khẩu trang | Theo phát sinh; không tự đặt một số lượng định kỳ |
| Bảo vệ | 2 bộ đồng phục và 1 đôi giày/năm theo đối tượng trong bảng |
| Tạp vụ | 4 áo thun/năm theo đối tượng trong bảng |
| Thủ kho PCO / trưởng trạm Khử trùng | Giữ riêng những dòng 3 bộ / 2 bộ đang chồng lấn, chưa tự chọn mức để cấp |
| Cấp bổ sung có xác nhận | Ghi riêng, không trừ vào định mức định kỳ; sang năm vẫn xét cấp theo định mức năm mới |
| Sự kiện / hội nghị | Ghi thành đợt riêng, có lý do và căn cứ; không tự coi đây là cấp định kỳ |
| Dự phòng tối đa 10% | Giữ thành lưu ý kế hoạch ở cấp đơn vị; không tự cộng thêm 10% cho từng nhân sự hoặc trộn tổng các đơn vị áo, bộ, đôi |

Các trường hợp chờ xử lý chỉ bị giữ ở loại trang phục liên quan. Không tự dừng tất cả quyền cấp khác của người đó. Không tiếp tục hỏi năm chu kỳ hai năm trong lúc người dùng đã chọn tính sau; có thể thiết lập khi cần tại Cài đặt cấp phát.

## 2. Nơi mở chức năng

- **Kho vật tư → Đồng phục & BHLĐ:** tạo đợt, xem danh sách, ghi giao thực tế, xem nhu cầu còn thiếu.
- **Đồng phục & BHLĐ → Lịch sử cấp và ký nhận:** tra cứu người đã có giao hàng, tình trạng bàn giao và xác nhận thực nhận.
- **Cài đặt → Thiết lập cấp phát:** xem quy định, cách áp dụng, khai quy cách xuất và lịch sử cấp trước đây.
- **Danh mục → Nhân sự → Công việc và cỡ:** khai điều kiện được xét cấp và cỡ của từng loại trang phục.
- **Cài đặt → Nhập dữ liệu:** nhập hàng loạt nhân sự hoặc lịch sử cấp. Không đưa chức năng nhập dữ liệu ra các tab công việc hằng ngày.

Bản dữ liệu chính ở `http://localhost:3000`; bản mẫu riêng ở `http://localhost:3001`, có dải thông báo dữ liệu mẫu. Không dùng số liệu giả của bản mẫu để đối chiếu với kho thật.

## 3. Chuẩn bị nhân sự

Mỗi người cần mã riêng để phân biệt người trùng tên. Ngành/khối và công việc thực tế tách khỏi chức vụ/chức danh và phòng ban. Việc này cần thiết vì quy định phân biệt NOD, PCO, Khử trùng, khối hỗ trợ và nhiệm vụ thực tế.

Chọn các thông tin liên quan, gồm nhóm áo xanh, hiện trường, trực tiếp công tác khử trùng, sản xuất tại nhà máy đóng gói hoặc PCO tại khách sạn/resort/nhà hàng. Thông tin chưa biết để **Chưa xác định**, không mặc định thành Không. Đánh dấu đã kiểm tra công việc khi có đủ căn cứ.

Khai cỡ từng loại riêng, ví dụ áo xanh `40 - Tay dài`, giày `41`, bộ BHLĐ `L`. Không dùng cỡ áo để suy ra cỡ giày. Các giá trị phải thống nhất với Quy cách xuất. Thông tin cỡ của một loại không được tự điền sang loại khác.

Có thể dùng mẫu nhập nhân sự để cập nhật hàng loạt các trường này. Mẫu dùng tên lựa chọn tiếng Việt; các trường xác nhận nhận **Có/Không**. Nếu thay thông tin công việc qua tệp mà chưa ghi rõ đã xác nhận, hồ sơ sẽ cần kiểm tra lại. Các trường bổ sung để trống trong tệp giữ thông tin cũ. Cùng mã thì cập nhật người đã có, không tạo thêm người chỉ vì tên được viết khác.

## 4. Khai quy cách xuất

Mỗi quy cách chỉ rõ loại trang phục, giới tính/kiểu sử dụng, cỡ và danh sách mặt hàng thực xuất cho một đơn vị định mức.

Ví dụ một bộ PCO có áo và quần riêng thì phải khai đủ cả hai mặt hàng với lượng tương ứng. Nếu kho quản lý nguyên bộ bằng một mã thì chọn mã nguyên bộ. Việc chọn thành phần do người quản lý kiểm tra và lưu, ứng dụng không ghép theo tên mặt hàng.

Nếu mặt hàng đang mang đơn vị chung chưa xác định, chọn đơn vị cụ thể tại **Danh mục → Mặt hàng** trước khi lập quy cách. Đây là khai thông tin mặt hàng, không xác nhận lại hay thay đổi số lượng tồn ban đầu. Sau khi mặt hàng có giao dịch, việc thay đơn vị phải tuân theo bảo vệ sổ kho hiện có.

Lưu quy cách chưa trừ tồn. Một mặt hàng đã đưa vào quản lý định mức phải cấp ở chức năng Đồng phục & BHLĐ để tránh xuất kho xong nhưng thiếu lịch sử theo người. Phiếu kho thông thường vẫn dùng cho vật tư khác. Nhập kho, chuyển kho, nhận lại và phiếu đảo vẫn dùng luồng kho hiện có.

## 5. Ghi lịch sử cấp trước đây

Tồn kho đã chốt không cho biết từng người đã nhận bao nhiêu trong năm. Vì vậy, lịch sử cấp theo nhân sự là dữ liệu khác với tồn kho ban đầu.

Chỉ ghi những lần cấp chưa có trong Lịch sử cấp và ký nhận. Mỗi dòng có mã nhân sự, loại trang phục, ngày cấp, số lượng, hình thức cấp và số chứng từ/mã lần cấp. Việc ghi lịch sử **không tạo lại phiếu xuất hoặc trừ tồn lần nữa**.

Nhập nhiều dòng tại Cài đặt → Nhập dữ liệu → Lịch sử cấp đồng phục trước đây. Một người có thể có nhiều loại và nhiều chứng từ. Lặp cùng người, loại và mã lần cấp sẽ bị từ chối. Tệp lặp đã nhập cũng bị chặn. Nếu một dòng ghi thất bại, cả đợt nhập được hoàn tác.

Ghi sai thì dùng Ngừng tính với lý do, vẫn giữ lịch sử. Không xóa chứng từ đã dùng để đối chiếu.

## 6. Lập đợt định kỳ

1. Đặt tên, chọn năm, ngày chốt, đơn vị và loại trang phục. Có thể chọn một người hoặc toàn bộ người đang làm việc trong đơn vị/nhánh; một đợt giới hạn 2.000 người.
2. Khai ngày bắt đầu phạm vi lịch sử đã được ghi đầy đủ và xác nhận phạm vi đó sau khi đối chiếu. Đây không phải xác nhận lại tồn kho. Chưa đủ lịch sử thì dòng liên quan sẽ chưa tính phần còn được nhận.
3. Lập danh sách. Ứng dụng giữ mã, tên, đơn vị, công việc và cỡ tại ngày chốt. Nhân sự chuyển đơn vị sau đó không làm mất thông tin cũ của đợt.
4. Kiểm tra từng loại. Mỗi trang tối đa 50 người. Dòng thiếu công việc, lịch sử, cỡ, quy cách hoặc còn quy tắc chưa rõ đều chỉ ra nguyên nhân và chưa cho ghi giao.
5. Mở **Nhu cầu và thiếu hàng** để gom nhu cầu đủ điều kiện theo mặt hàng thực tế, so với tồn kho chính. Dòng chưa đủ thông tin chưa được cộng vào nhu cầu. Không tự lấy kho phụ để bù thiếu.
6. Có thể xuất danh sách dự kiến theo loại đang xem để đối chiếu hoặc chuẩn bị ký nhận. Danh sách dự kiến chưa là chứng từ đã giao.
7. Bấm **Mở cấp phát** khi bắt đầu ghi giao thực tế.

Nếu chưa có giao hàng và đợt còn đang chuẩn bị, có thể đọc lại thông tin nhân sự sau khi bổ sung cỡ/công việc. Khi đã có giao dịch thì giữ ảnh chụp cũ; trường hợp thay đổi đối tượng cần đợt phù hợp tiếp theo, không sửa ngầm lịch sử đã giao.

## 7. Ghi giao hàng và ký nhận

Chọn đúng những người thực tế được giao, nhập lượng giao lần này, kiểm tra ngày và giờ. Mỗi lần ghi tối đa 50 dòng trên trang. Có thể cấp một phần và cấp tiếp ở lần sau. Không bấm ghi cho người mới chỉ có trong kế hoạch.

- **Giao trực tiếp:** theo từng người trong danh sách; giữ căn cứ giao nhận.
- **Giao đầu mối đơn vị:** lưu tên đầu mối và danh sách phân bổ; chưa tự coi là từng nhân sự đã xác nhận nhận.
- Chỉ đánh dấu đã có xác nhận từng người khi thực sự có ký nhận hoặc căn cứ thực nhận. Có thể bổ sung sau ở Lịch sử cấp và ký nhận.
- Đính kèm bản ký nhận hoặc căn cứ xác nhận tại trang chi tiết đợt. Thao tác đánh dấu trong ứng dụng là ghi nhận căn cứ đã có, không thay thế phê duyệt hoặc chữ ký ngoài hệ thống.

Máy chủ kiểm tra lại định mức còn lại và tồn khi ghi. Không đủ một thành phần của bộ, vượt định mức hoặc có dòng chưa hợp lệ thì toàn bộ nhóm đang ghi được hoàn tác. Những nhóm đã ghi thành công ở các lần trước vẫn giữ nguyên; không thông báo đã xong toàn đợt khi mới giao một phần.

Bấm lại cùng yêu cầu không tạo thêm phiếu hoặc trừ tồn lần nữa. Hai đợt cùng cấp cho một người vẫn dùng chung phần đã cấp trong kỳ để kiểm tra. Thông báo Đã ghi chỉ xuất hiện sau khi máy chủ xác nhận thành công.

Đóng đợt chỉ dừng ghi giao tiếp, không tự tạo phiếu cho những người chưa nhận. Mở lại đợt cần ghi lý do.

## 8. Cấp bổ sung, sự kiện và phát sinh

Lập đợt riêng, ghi lý do, người quản lý đã xác nhận và căn cứ xác nhận. Các đợt này nhập số lượng thực giao, không tự lấy một số lượng định kỳ làm số mặc định. Đợt sự kiện vẫn phải ghi người nhận cụ thể để tra được lịch sử, có thể bàn giao qua đầu mối đơn vị.

Cấp bổ sung được theo dõi riêng và không trừ vào định mức định kỳ. Khi sang năm mới, phần định kỳ được xét lại theo quy định năm đó. Găng tay, khẩu trang cấp theo phát sinh, không có lượng định kỳ do ứng dụng tự đặt.

Các dòng đang giữ để kiểm tra định mức và chu kỳ vẫn giữ trạng thái chờ theo lựa chọn của người dùng. Không dùng cấp bổ sung để tự bỏ qua những điểm chưa được xác định.

## 9. Nhận lại và ghi sai

Nhận lại dùng phiếu kho hiện có, liên kết đúng dòng cấp nguồn. Hàng dùng được về kho chính; hàng không dùng được về kho phụ và vẫn theo dõi số lượng. Nhận lại không tự khôi phục định mức năm, vì chưa có quy tắc riêng cho việc này trong nội dung đã chốt.

Nếu lần cấp được ghi sai, dùng phiếu đảo với lý do và các bảo vệ phụ thuộc hiện có. Phiếu gốc vẫn tra được; phiếu đã đảo không tiếp tục được tính là lượng cấp đang hiệu lực. Không sửa trực tiếp số tồn hay xóa lịch sử cấp.

## 10. Báo cáo, dung lượng và sao lưu

- Lịch sử cấp tra theo năm, người, đợt hoặc số phiếu; có loại, lượng, ngày giờ, đơn vị khi chốt, hình thức bàn giao và trạng thái ký nhận.
- Xuất tại trang chi tiết đợt là danh sách dự kiến cho loại và bộ lọc đang xem. Xuất tại Lịch sử cấp và ký nhận là các lần giao đã ghi; vẫn giữ tình trạng phiếu đã đảo để đối chiếu.
- Bản in lịch sử chỉ chứa trang đang xem; không ghi là toàn bộ danh sách. Dùng xuất dữ liệu khi cần đủ nhiều dòng.
- Báo cáo nhập, xuất, tồn tháng/quý/năm tiếp tục dùng sổ kho chung. Không cộng áo, bộ và đôi thành một tổng số lượng.
- Danh sách tải theo trang, không đưa toàn bộ 1.500 hồ sơ vào mọi màn hình. Chỉ tính nhu cầu đầy đủ khi người dùng mở báo cáo đó hoặc xuất dữ liệu.
- Bộ nhớ đệm được xóa khi ghi thành công. Bản quy định và tệp ký nhận dùng chung cơ chế lưu tệp riêng tư, nhận diện tệp trùng và sao lưu mã hóa. Không lưu cả nội dung PDF vào từng hồ sơ nhân sự.
- Khi phục hồi, đối chiếu cả bảng định mức, hồ sơ, quy cách, đợt, lịch sử cấp và các lần giao. Tệp quy định đi kèm có dấu kiểm nội dung; phiên đăng nhập cũ bị loại khỏi bản phục hồi.
- Hiện vẫn chạy local, chưa kết nối R2 hoặc đưa dữ liệu thật lên GitHub. Không tự bật một dịch vụ có phí.

## 11. Giới hạn cần giữ rõ khi test

Chưa có danh sách nhân sự thật khoảng 1.500 người để nạp vào bản chính; dữ liệu thử quy mô lớn nằm ở bản mẫu/cơ sở dữ liệu kiểm thử. Không tự gán ngành, nghề, cỡ hoặc lịch sử cấp cho nhân sự thật.

Hai trường hợp chồng lấn và năm bắt đầu chu kỳ hai năm vẫn chờ như người dùng đã chọn. Chức năng chưa tự tạo định mức mới cho một quy chế khác trong tương lai, chưa quản lý toàn bộ quy trình mua sắm/phê duyệt hợp đồng và không thay thế chữ ký của người nhận hoặc người phê duyệt.
