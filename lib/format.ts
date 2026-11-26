export const money=(n:unknown)=>n===null||n===undefined?'Chưa có cước':new Intl.NumberFormat('vi-VN',{style:'currency',currency:'VND',maximumFractionDigits:0}).format(Number(n));
export const quantity=(n:unknown)=>new Intl.NumberFormat('vi-VN',{maximumFractionDigits:3}).format(Number(n??0));
export const date=(s:unknown)=>s?new Intl.DateTimeFormat('vi-VN',{timeZone:'Asia/Ho_Chi_Minh',day:'2-digit',month:'2-digit',year:'numeric'}).format(new Date(String(s).length===10?String(s)+'T00:00:00+07:00':String(s))):'Chưa có';
export const dateTime=(s:unknown)=>s?new Intl.DateTimeFormat('vi-VN',{timeZone:'Asia/Ho_Chi_Minh',day:'2-digit',month:'2-digit',year:'numeric',hour:'2-digit',minute:'2-digit',hourCycle:'h23'}).format(new Date(String(s))):'';
export const searchText=(s:unknown)=>String(s??'').normalize('NFD').replace(/[\u0300-\u036f]/g,'').replace(/đ/g,'d').replace(/Đ/g,'D').toLowerCase();
export const labels:Record<string,string>={draft:'Nháp',sent:'Đã gửi',cancelled:'Đã hủy',posted:'Đã ghi nhận',reversed:'Đã đảo',unknown:'Chưa có cước',estimated:'Tạm tính',confirmed:'Đã xác nhận',standard:'Thường',express:'Hỏa tốc',domestic:'Trong nước',international:'Nước ngoài',mail:'Thư từ',goods:'Hàng hóa',opening:'Tồn đầu kỳ',receipt:'Nhập kho',issue:'Cấp phát',return:'Nhận lại',adjust_in:'Điều chỉnh tăng',adjust_out:'Điều chỉnh giảm',reversal:'Đảo phiếu',open:'Chưa đối chiếu',reconciled:'Đã đối chiếu',void:'Không còn hiệu lực',usable:'Dùng được',unusable:'Không dùng được',scrap:'Hủy bỏ',repair:'Sửa chữa',hold:'Chờ xử lý'};
export const label=(s:string)=>({transfer:'Chuyển kho',gift:'Cho/biếu tặng',destroy:'Hủy',other:'Khác',main:'Kho chính',secondary:'Kho phụ (kho hủy)'}[s]??labels[s]??s);
export function period(params:Record<string,string|undefined>,today:string){
 const year=Number(params.year||today.slice(0,4));let from=`${year}-01-01`,to=`${year}-12-31`;
 if(params.month){const m=Number(params.month);from=`${year}-${String(m).padStart(2,'0')}-01`;to=new Date(Date.UTC(year,m,0)).toISOString().slice(0,10);}
 if(params.quarter){const m=(Number(params.quarter)-1)*3+1;from=`${year}-${String(m).padStart(2,'0')}-01`;to=new Date(Date.UTC(year,m+2,0)).toISOString().slice(0,10);}
 return {...params,year:String(year),from:params.from||from,to:params.to||to};
}
