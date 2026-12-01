// Font giao diện chọn được trong Cài đặt → Giao diện. Lưu bằng cookie theo từng trình duyệt;
// layout gốc đọc cookie và gắn data-font lên <html>, CSS đổi biến --font theo giá trị đó.
export const fontCookie='vfc_font';
export const fontOptions=[
 {id:'encode',name:'Encode Sans',note:'Mặc định, theo nhận diện VFC'},
 {id:'be-vietnam',name:'Be Vietnam Pro',note:'Thiết kế cho tiếng Việt, dấu rõ'},
 {id:'inter',name:'Inter',note:'Gọn, dễ đọc ở bảng số liệu'},
 {id:'roboto',name:'Roboto',note:'Quen thuộc, giống Android và Google'},
 {id:'system',name:'Font của máy',note:'Segoe UI trên Windows, San Francisco trên Mac'},
] as const;
export type FontId=typeof fontOptions[number]['id'];
export const defaultFont:FontId='encode';
export function parseFont(v:unknown):FontId{return fontOptions.some(f=>f.id===v)?v as FontId:defaultFont;}
