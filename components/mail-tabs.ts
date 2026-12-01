/** Tab chung của khu Thư gửi. */
export const mailTabs=(active:'list'|'invoices')=>[{href:'/thu-gui',label:'Danh sách thư',active:active==='list'},{href:'/thu-gui/hoa-don',label:'Hóa đơn',active:active==='invoices'}];
