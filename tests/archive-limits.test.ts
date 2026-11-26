import {it,expect} from 'vitest';
import ExcelJS from 'exceljs';
import {boundedWorkbook} from '../lib/archive-limits';
it('accepts a small genuine workbook',async()=>{const w=new ExcelJS.Workbook();w.addWorksheet('qa').addRow(['Mặt hàng',12]);const b=await w.xlsx.writeBuffer();expect(()=>boundedWorkbook(new Uint8Array(b))).not.toThrow();});
it('rejects random ZIP-like bytes before decompression',()=>{expect(()=>boundedWorkbook(new Uint8Array([80,75,3,4]))).toThrow();});
it('rejects an exaggerated decompressed size in the directory',async()=>{const w=new ExcelJS.Workbook();w.addWorksheet('qa').addRow(['qa']);const b=Buffer.from(await w.xlsx.writeBuffer());const n=b.indexOf(Buffer.from([80,75,1,2]));b.writeUInt32LE(60*1024*1024,n+24);expect(()=>boundedWorkbook(b)).toThrow();});
