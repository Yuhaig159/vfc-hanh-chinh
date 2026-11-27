import {chromium,expect} from '@playwright/test';
import {readFile,mkdir,writeFile} from 'node:fs/promises';
import {resolve} from 'node:path';
import {randomUUID} from 'node:crypto';
import ExcelJS from 'exceljs';
import {DEMO_PASSWORD} from '../scripts/db-core.mjs';
const origin=process.env.VFC_E2E_ORIGIN??'http://127.0.0.1:3120',root=resolve(process.env.VFC_QA_ROOT??'.local/performance-qa');
if(!['127.0.0.1','localhost'].includes(new URL(origin).hostname)||!(await(await fetch(origin+'/api/health')).json()).sandbox)throw Error('Invoice E2E requires isolated sample data');
const secret=(await readFile(resolve(root,'.local/runtime-key'),'utf8')).trim(),call=async(route,p)=>{const r=await fetch('http://127.0.0.1:'+(process.env.VFC_RUNTIME_PORT??54339)+route,{method:'POST',headers:{'Content-Type':'application/json','x-local-key':secret},body:JSON.stringify(p)});const d=await r.json();if(!r.ok)throw Error(d.error??'QA_REQUEST_FAILED');return d;};
const {token}=await call('/login',{email:'huy@vfc.local',password:DEMO_PASSWORD});let shipment,invoice='QA-INV-'+Date.now();
try{const d=(await call('/read',{token,kind:'directory',params:{scope:'mail'}})).data;shipment=(await call('/command',{token,op:'shipment.save',key:randomUUID(),payload:{status:'sent',sent_date:d.today,sender_name:'qa_Gửi hóa đơn',department_id:d.departments.find(x=>x.code==='NSHC').id,recipient_name:invoice,recipient_address:'qa_Địa chỉ',tracking_code:invoice,cost_status:'unknown',invoice_number:invoice}})).data;}finally{await call('/logout',{token});}
const browser=await chromium.launch({channel:'chrome',headless:true}),context=await browser.newContext(),page=await context.newPage();
try{
 await page.goto(origin+'/login');await page.getByLabel('Email',{exact:true}).fill('huy@vfc.local');await page.locator('input[name=password]').fill(DEMO_PASSWORD);await page.getByRole('button',{name:'Đăng nhập',exact:true}).click();await page.waitForURL(origin+'/');
 await page.goto(origin+'/thu-gui?q='+invoice);await expect(page.locator('tbody tr').first().locator('td').nth(5)).toHaveText(invoice);
 await page.goto(origin+'/thu-gui/'+shipment.id);await expect(page.locator('.summary-line').filter({hasText:'Hóa đơn'})).toContainText(invoice);
 await page.goto(origin+'/bao-cao/thu-gui?view=register');await expect(page.locator('tbody tr').filter({hasText:invoice}).first().locator('td').last()).toHaveText(invoice);
 const download=await context.request.get(origin+'/api/export?kind=shipments&q='+invoice);expect(download.status()).toBe(200);const book=new ExcelJS.Workbook();await book.xlsx.load(await download.body());expect(book.worksheets[0].getRow(5).getCell(13).value).toBe(invoice);
 const template=await context.request.get(origin+'/api/export?kind=template&type=shipments');expect(template.status()).toBe(200);const input=new ExcelJS.Workbook();await input.xlsx.load(await template.body());const sheet=input.worksheets[0],source={'Ngày gửi':'27/11/2026','Người gửi':'qa_Nhập hóa đơn','Mã phòng ban':'NSHC','Người nhận':'qa_Nhận','Địa chỉ nhận':'qa_Địa chỉ','Mã vận đơn':invoice+'-IMPORT','Số hóa đơn':invoice+'-NEW','Loại bưu gửi':'Thư từ','Quốc gia':'VN'};sheet.getRow(5).values=sheet.getRow(4).values.slice(1).map(name=>source[String(name).replace(/\s*\*$/,'')]??'');
 const preview=await context.request.post(origin+'/api/import',{headers:{Origin:origin},multipart:{kind:'shipments',file:{name:'qa-invoice.xlsx',mimeType:'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',buffer:Buffer.from(await input.xlsx.writeBuffer())}}});expect(preview.status()).toBe(200);expect((await preview.json()).failed).toBe(0);
 await mkdir('test-results/invoice-number',{recursive:true});await writeFile('test-results/invoice-number/result.json',JSON.stringify({ok:true,checks:['list','detail','report','export','import-new-invoice-preview']},null,2));console.log('Direct invoice number flow passed.');
}finally{await browser.close();}
