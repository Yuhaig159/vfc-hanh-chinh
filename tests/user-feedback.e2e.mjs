import {chromium,expect} from '@playwright/test';
import ExcelJS from 'exceljs';
import {readFile,mkdir,writeFile} from 'node:fs/promises';
import {randomUUID} from 'node:crypto';

const base=process.env.FEEDBACK_TEST_URL??'http://127.0.0.1:3029';
if(!(await(await fetch(base+'/api/health')).json()).sandbox)throw Error('Requires isolated sample data');
const out='.local/evidence/user-feedback';await mkdir(out,{recursive:true});
const browser=await chromium.launch({channel:'chrome',headless:true});
const context=await browser.newContext({viewport:{width:1440,height:1000}}),page=await context.newPage(),errors=[],checks=[];
page.setDefaultTimeout(20000);page.on('pageerror',e=>errors.push(e.message));
const suffix=randomUUID().slice(0,8),code='QA-FEEDBACK-'+suffix;
async function workbook(headers,rows){const book=new ExcelJS.Workbook(),sheet=book.addWorksheet('Dữ liệu');sheet.addRow(['Dữ liệu kiểm tra']);sheet.addRow([]);sheet.addRow([]);sheet.addRow(headers);for(const row of rows)sheet.addRow(row);return Buffer.from(await book.xlsx.writeBuffer());}
const requestPreview=async(kind,buffer,name)=>{const r=await context.request.post(base+'/api/import',{headers:{Origin:base},multipart:{kind,file:{name,mimeType:'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',buffer}}});expect(r.ok(),await r.text()).toBe(true);return r.json();};
const commit=async stage=>{const r=await context.request.post(base+'/api/import',{headers:{Origin:base},data:{stage:stage.stage,signature:stage.signature,key:randomUUID(),confirmation:'Tôi đồng ý'}});expect(r.ok(),await r.text()).toBe(true);return(await r.json()).data;};
async function runtimeRead(kind,params={}){const key=(await readFile((process.env.FEEDBACK_DATA_ROOT??'.local/release-sample')+'/.local/runtime-key','utf8')).trim(),token=(await context.cookies(base)).find(c=>c.name==='vfc_test_session')?.value;const r=await fetch((process.env.FEEDBACK_RUNTIME_URL??'http://127.0.0.1:54359')+'/read',{method:'POST',headers:{'Content-Type':'application/json','x-local-key':key},body:JSON.stringify({token,kind,params})});expect(r.ok).toBe(true);return(await r.json()).data;}
const check=async(name,fn)=>{await fn();checks.push(name);console.log('PASS',name);};
try{
 await page.goto(base+'/login');await page.getByLabel('Email',{exact:true}).fill('huy@vfc.local');await page.locator('input[name=password]').fill('VfcLocal!2026');await page.getByRole('button',{name:'Đăng nhập',exact:true}).click();await page.waitForURL(base+'/');
 await check('create a branch directly inside the unified KTR and PCO group',async()=>{
  await page.goto(base+'/danh-muc/phong-ban');const group=page.getByRole('row').filter({has:page.getByText('Các chi nhánh KTR và PCO',{exact:true})});await expect(group).toHaveCount(1);
  await expect(page.getByRole('button',{name:'Sửa Khử trùng',exact:true})).toHaveCount(0);await expect(page.getByRole('button',{name:'Sửa PCO',exact:true})).toHaveCount(0);
  await group.getByRole('button',{name:'Thêm chi nhánh',exact:true}).click();let modal=page.getByRole('dialog',{name:'Thêm đơn vị',exact:true});await expect(modal.getByLabel('Loại đơn vị',{exact:true})).toHaveValue('branch');await expect(modal.locator('.department-trigger')).toContainText('Các chi nhánh KTR và PCO');
  await modal.getByLabel('Tên đơn vị',{exact:true}).fill('qa_Chi nhánh Bắc Sông Hậu '+suffix);await modal.getByRole('button',{name:'Lưu đơn vị',exact:true}).click();modal=page.getByRole('dialog',{name:'Xác nhận thay đổi danh mục',exact:true});await modal.getByLabel('Xác nhận thay đổi danh mục',{exact:true}).fill('Tôi đồng ý');await modal.getByRole('button',{name:'Xác nhận thay đổi',exact:true}).click();await expect(modal).not.toBeVisible();await expect(page.getByText('qa_Chi nhánh Bắc Sông Hậu '+suffix,{exact:true})).toBeVisible();await page.screenshot({path:out+'/organization.png',fullPage:true});
 });
 let pair;
 await check('import two sizes sharing one item code and save their shared long code in bulk',async()=>{
  const dir=await runtimeRead('directory'),unit=dir.units[0];
  const file=await workbook(['Mã vật tư','Tên vật tư','Mã đơn vị cơ sở','Tồn tối thiểu'],[[code,'qa_Áo nam 36 '+suffix,unit.code,1],[code,'qa_Áo nam 37 '+suffix,unit.code,2]]);
  const stage=await requestPreview('items',file,'qa_items.xlsx');expect(stage.failed).toBe(0);await commit(stage);
  pair=(await runtimeRead('directory')).items.filter(i=>i.code===code);expect(pair).toHaveLength(2);await page.goto(base+'/danh-muc/mat-hang?q='+code);await page.getByRole('button',{name:'Sửa nhanh',exact:true}).click();
  for(const item of pair){const row=page.locator(`tr[data-item-id="${item.id}"]`);await row.locator('td').first().locator('input').fill(code+'-AO-NAM-TAY-DAI');expect((await row.locator('td').first().boundingBox()).width).toBeGreaterThan(210);}
  const save=page.getByRole('button',{name:'Lưu 2 mặt hàng',exact:true});await expect(save).toBeEnabled();await page.screenshot({path:out+'/shared-code.png',fullPage:true});await save.click();const modal=page.getByRole('dialog',{name:'Xác nhận thay đổi danh mục',exact:true});await modal.getByLabel('Xác nhận thay đổi danh mục',{exact:true}).fill('Tôi đồng ý');await modal.getByRole('button',{name:'Xác nhận thay đổi',exact:true}).click();await expect(modal).not.toBeVisible();
  const saved=(await runtimeRead('directory')).items.filter(i=>pair.some(p=>p.id===i.id));expect(saved).toHaveLength(2);expect(new Set(saved.map(i=>i.code)).size).toBe(1);
 });
 await check('reject an ambiguous opening code and accept an exact item name',async()=>{
  const shared=code+'-AO-NAM-TAY-DAI';let file=await workbook(['Mã vật tư','Số lượng','Ngày mở sổ'],[[shared,1,'01/12/2026']]);let stage=await requestPreview('opening',file,'qa_opening.xlsx');expect(stage.failed).toBe(1);expect(stage.preview[0].errors.join()).toContain('nhiều mặt hàng');
  file=await workbook(['Mã vật tư','Số lượng','Ngày mở sổ','Tên vật tư'],[[shared,1,'01/12/2026',pair[1].name]]);stage=await requestPreview('opening',file,'qa_opening_named.xlsx');expect(stage.failed).toBe(0);expect(JSON.parse(stage.stage).payload.rows[0].item_id).toBe(pair[1].id);
 });
 await check('overwrite a 131-letter spreadsheet with reviewed counts and stable record identifiers',async()=>{
  const headers=['Ngày gửi','Người gửi','Mã phòng ban','Công ty nhận','Người nhận','Địa chỉ nhận','Mã vận đơn','Cước VND'];
  const rows=Array.from({length:131},(_,i)=>['26/11/2026','qa_Người gửi '+suffix,'NSHC','qa_Công ty','qa_Người nhận '+i,'qa_Địa chỉ',code+'-TG-'+i,25000]);
  const original=await workbook(headers,rows),stage=await requestPreview('shipments',original,'qa_131.xlsx');expect(stage.failed).toBe(0);const created=await commit(stage);expect(created.created).toBe(131);
  const before=(await runtimeRead('shipments',{year:2026,q:code,limit:200})).rows;expect(before).toHaveLength(131);
  const same=await requestPreview('shipments',original,'qa_131.xlsx');expect(same.updates).toBe(131);expect((await commit(same)).created).toBe(0);
  const changed=await workbook(headers,rows.map(row=>[...row.slice(0,-1),45000]));await page.goto(base+'/cai-dat/nhap-du-lieu?kind=shipments');await page.getByLabel('Chọn tệp Excel để nhập dữ liệu',{exact:true}).setInputFiles({name:'qa_131_corrected.xlsx',mimeType:'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',buffer:changed});await page.getByRole('button',{name:'Kiểm tra tệp',exact:true}).click();
  await expect(page.getByText('131 dòng · 131 hợp lệ · 0 có lỗi · 131 ghi đè thư cũ, 0 thêm mới',{exact:true})).toBeVisible();await expect(page.locator('.import-preview tbody tr')).toHaveCount(50);await page.getByRole('button',{name:'Trang sau',exact:true}).click();await page.getByRole('button',{name:'Trang sau',exact:true}).click();await expect(page.locator('.import-preview tbody tr')).toHaveCount(31);await page.screenshot({path:out+'/mail-overwrite-preview.png',fullPage:true});
  await page.getByRole('button',{name:'Nhập 131 dòng',exact:true}).click();await expect(page.getByRole('heading',{name:'Đã nhập 131 dòng',exact:true})).toBeVisible({timeout:30000});await expect(page.getByText(/Thêm mới 0 · Ghi đè 131 · Giữ nguyên 0/)).toBeVisible();
  const after=(await runtimeRead('shipments',{year:2026,q:code,limit:200})).rows;expect(after).toHaveLength(131);expect(after.every(row=>Number(row.cost_amount)===45000)).toBe(true);expect(after.map(r=>r.id).sort()).toEqual(before.map(r=>r.id).sort());
 });
 await check('update untracked mail by internal code from an exported-style header layout',async()=>{
  const template=await workbook(['Ngày gửi','Người gửi','Mã phòng ban','Người nhận','Địa chỉ nhận'],[['26/11/2026','qa_Người không vận đơn '+suffix,'NSHC','qa_Nhận','qa_Địa chỉ']]);await commit(await requestPreview('shipments',template,'qa_no_tracking.xlsx'));
  const old=(await runtimeRead('shipments',{year:2026,q:'qa_Người không vận đơn '+suffix,limit:50})).rows[0];expect(old.tracking_code).toBeNull();
  const corrected=await workbook(['Mã nội bộ','Ngày gửi','Người gửi','Phòng ban','Người nhận','Địa chỉ','Cước VND'],[[old.code,'26/11/2026',old.sender_name,'NSHC','qa_Đã sửa không vận đơn','qa_Địa chỉ',55000]]),stage=await requestPreview('shipments',corrected,'qa_internal.xlsx');expect(stage.failed).toBe(0);expect(stage.updates).toBe(1);await commit(stage);const updated=await runtimeRead('shipment',{id:old.id});expect(updated.recipient_name).toBe('qa_Đã sửa không vận đơn');expect(Number(updated.cost_amount)).toBe(55000);
 });
 expect(errors).toEqual([]);await writeFile(out+'/results.json',JSON.stringify({checks,errors},null,2));console.log('PASS '+checks.length+' feedback flows');
}catch(error){await page.screenshot({path:out+'/failure.png',fullPage:true});throw error;}finally{await browser.close();}
