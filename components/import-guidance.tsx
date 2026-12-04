import {importSpecs} from '@/lib/import-spec';

export function ImportGuidance({kind}:{kind:string}){
 const fields=importSpecs[kind].fields.map(([key])=>key);
 const hasDate=fields.some(key=>['date','sent_date','joined_on','left_on'].includes(key));
 const hasPhone=fields.some(key=>['phone','recipient_phone'].includes(key));
 return <div className="import-guidance" aria-label="Hướng dẫn chuẩn bị và nhập dữ liệu">
  <section>
   <h3>Chuẩn bị tệp</h3>
   <ul>
    <li>Điền theo tệp mẫu, bắt đầu từ <strong>dòng 5</strong>.</li>
    {hasDate&&<li>Ngày: <strong>dd/mm/yyyy</strong>.</li>}
    {hasPhone&&<li>{kind==='shipments'?'Mã vận đơn và điện thoại':'Điện thoại'}: định dạng <strong>Văn bản</strong> để giữ số 0 đầu.</li>}
   </ul>
  </section>
  {kind==='shipments'?<section>
   <h3>Cách nhập thư</h3>
   <ul>
    <li><strong>Trùng mã vận đơn hoặc Mã nội bộ:</strong> cập nhật thư cũ, giữ mã thư và lịch sử.</li>
    <li><strong>Không có cả hai mã:</strong> thêm thư mới.</li>
   </ul>
   <details key={kind}><summary>Khi nhập lại tệp cũ</summary><p>Thư không có mã được giữ nguyên nếu chưa xác định được bản cũ. Muốn sửa những thư này, điền cột <strong>Mã nội bộ</strong>.</p></details>
  </section>:kind==='employees'?<section>
   <h3>Cách cập nhật nhân sự</h3>
   <ul>
    <li><strong>Trùng mã nhân sự:</strong> cập nhật người đã có.</li>
    <li>Thông tin bổ sung để trống: giữ dữ liệu cũ.</li>
    <li>Người vắng trong tệp vẫn được giữ nguyên trạng thái.</li>
   </ul>
  </section>:kind==='items'?<section><h3>Phân biệt mặt hàng</h3><p>Mã có thể trùng. Điền đúng <strong>tên và đơn vị</strong> để phân biệt từng mặt hàng.</p></section>:kind==='opening'?<section><h3>Chọn đúng mặt hàng</h3><p>Nếu mã trùng nhiều mặt hàng, điền thêm <strong>Tên vật tư</strong>.</p></section>:null}
 </div>;
}
