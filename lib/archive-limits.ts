import {AppError} from './errors';
// Inspect the ZIP directory before ExcelJS allocates decompressed worksheet data.
export function boundedWorkbook(bytes:Uint8Array){
 const b=Buffer.from(bytes);let end=-1;
 for(let n=b.length-22;n>=Math.max(0,b.length-65557);n--)if(b.readUInt32LE(n)===0x06054b50){end=n;break;}
 if(end<0)throw new AppError('FILE_REJECTED');
 const count=b.readUInt16LE(end+10),length=b.readUInt32LE(end+12),start=b.readUInt32LE(end+16);
 if(b.readUInt16LE(end+4)!==0||b.readUInt16LE(end+6)!==0||count!==b.readUInt16LE(end+8)||count>2000||!count||start+length>end||end+22+b.readUInt16LE(end+20)!==b.length)throw new AppError('FILE_REJECTED');
 let offset=start,total=0;
 for(let n=0;n<count;n++){
  if(offset+46>start+length||b.readUInt32LE(offset)!==0x02014b50)throw new AppError('FILE_REJECTED');
  const flags=b.readUInt16LE(offset+8),method=b.readUInt16LE(offset+10),compressed=b.readUInt32LE(offset+20),expanded=b.readUInt32LE(offset+24),local=b.readUInt32LE(offset+42);
  total+=expanded;
  if(flags&1||![0,8].includes(method)||total>50*1024*1024||expanded>Math.max(1024*1024,compressed*200)||local+30>start||b.readUInt32LE(local)!==0x04034b50)throw new AppError('FILE_REJECTED');
  const localStart=local+30+b.readUInt16LE(local+26)+b.readUInt16LE(local+28);
  if(localStart+compressed>start)throw new AppError('FILE_REJECTED');
  offset+=46+b.readUInt16LE(offset+28)+b.readUInt16LE(offset+30)+b.readUInt16LE(offset+32);
 }
 if(offset!==start+length)throw new AppError('FILE_REJECTED');
}
