/** Tab chung của khu Thư gửi. */
export const mailTabs=(active:'list'|'batch'|'invoices')=>[{href:'/thu-gui',label:'Danh sách thư',active:active==='list'},{href:'/thu-gui/so-hoa-don',label:'Cập nhật số hóa đơn',active:active==='batch'},{href:'/thu-gui/hoa-don',label:'Hóa đơn & đối chiếu',active:active==='invoices'}];
