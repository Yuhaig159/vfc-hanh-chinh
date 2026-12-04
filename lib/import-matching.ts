import type {Row} from './types';

export const importCode=(value:unknown)=>String(value??'').replace(/\s+/g,'').toUpperCase();
const itemName=(value:unknown)=>String(value??'').normalize('NFC').trim().replace(/\s+/g,' ').toLocaleLowerCase('vi-VN');

export function importItem(items:Row[],code:unknown,name?:unknown){
 const matches=items.filter(item=>importCode(item.code)===importCode(code)&&(!String(name??'').trim()||itemName(item.name)===itemName(name)));
 if(matches.length>1)return {error:'Mã vật tư khớp nhiều mặt hàng. Điền thêm Tên vật tư để chọn đúng hàng.'};
 if(!matches.length)return {error:'Không tìm thấy mặt hàng khớp mã và tên vật tư.'};
 return {item:matches[0]};
}

export function applyShipmentReview(rows:Row[],preview:Row[],review:Row[]){
 const seen=new Set<string>();
 rows.forEach((row,index)=>{
  const match=review[index];
  if(!match||match.index!==index)throw Error('IMPORT_INVALID');
  row.import_action=match.action;preview[index].action=match.action;
  if(match.id){row.id=match.id;row.version=match.version;preview[index].existing_code=match.code;
   if(seen.has(match.id))preview[index].errors.push('Hai dòng cùng ghi đè một thư. Giữ lại một dòng cho mỗi thư.');
   seen.add(match.id);
  }
  if(match.status==='cancelled')preview[index].errors.push('Thư này đã hủy. Không thể ghi đè từ Excel.');
 });
}
