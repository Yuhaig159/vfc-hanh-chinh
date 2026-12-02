import {chromium,expect} from '@playwright/test';
import {mkdir,writeFile} from 'node:fs/promises';
import {randomUUID} from 'node:crypto';

// Run against an isolated sample instance started with VFC_TEST_DATA=true.
const base=process.env.WATER_TEST_URL??'http://127.0.0.1:3016';
if(!(await(await fetch(base+'/api/health')).json()).sandbox)throw Error('Requires an isolated sample instance');
const out='.local/evidence/water-simplified';await mkdir(out,{recursive:true});
const browser=await chromium.launch({channel:'chrome',headless:true});
const context=await browser.newContext({viewport:{width:1440,height:1000}}),page=await context.newPage(),errors=[];
page.on('pageerror',e=>errors.push(e.message));
const api=async(kind,params={})=>{const r=await context.request.get(base+'/api/read?'+new URLSearchParams({kind,...params}));expect(r.ok()).toBe(true);return r.json();};
const water=()=>api('water',{section:'summary'}),dialog=()=>page.getByRole('dialog').filter({visible:true});
const checks=[];
const check=async(name,fn)=>{await fn();checks.push(name);console.log('PASS',name);};
try{
 await page.goto(base+'/login');await page.getByLabel('Email',{exact:true}).fill('huy@vfc.local');await page.locator('input[name=password]').fill('VfcLocal!2026');await page.getByRole('button',{name:'Đăng nhập',exact:true}).click();await page.waitForURL(base+'/');
 const name='qa_Nước '+randomUUID().slice(0,8),phone='0901234567';let supplier;
 await check('add and edit suppliers using only name and phone',async()=>{
  await page.goto(base+'/cai-dat/nuoc-uong');
  expect(await page.locator('#nha-cung-cap').evaluate(e=>e.compareDocumentPosition(document.querySelector('.water-settings'))&Node.DOCUMENT_POSITION_FOLLOWING)).toBeTruthy();
  await page.getByRole('button',{name:'Thêm nhà cung cấp',exact:true}).click();let f=dialog();
  await expect(f.locator('input:visible')).toHaveCount(2);await expect(f.locator('input[name=opening_tap]')).toHaveCount(0);
  await f.getByLabel('Tên nhà cung cấp *',{exact:true}).fill(name);await f.getByLabel('Số điện thoại *',{exact:true}).fill(phone);
  await f.getByRole('button',{name:'Lưu nhà cung cấp',exact:true}).click();await expect(f).toHaveCount(0);
  supplier=(await water()).suppliers.find(s=>s.name===name);expect(supplier.phone).toBe(phone);
  const row=page.getByRole('row').filter({hasText:name});await row.getByRole('button',{name:'Sửa',exact:true}).click();f=dialog();
  await expect(f.getByLabel('Số điện thoại *',{exact:true})).toHaveValue(phone);await f.getByLabel('Số điện thoại *',{exact:true}).fill('0907654321');
  await f.getByRole('button',{name:'Lưu nhà cung cấp',exact:true}).click();await expect(f).toHaveCount(0);
  expect((await water()).suppliers.find(s=>s.id===supplier.id).phone).toBe('0907654321');
 });
 await check('initialize water without entering any shell figures',async()=>{
  let data=await water();if(data.settings.initialized)return;
  await page.getByLabel('Số chai trong một thùng VFC 500 ml',{exact:true}).fill('24');await page.getByRole('button',{name:'Lưu thiết lập',exact:true}).click();await expect(page.getByText('Đã lưu quy cách và ngưỡng.',{exact:true})).toBeVisible();
  await expect(page.getByLabel('Vỏ rỗng tại kho *',{exact:true})).toHaveCount(0);
  for(const product of data.products){const fs=page.locator('fieldset').filter({has:page.locator('legend').getByText(product.name,{exact:true})});if(product.is_container)await fs.getByLabel('Bình đầy đang còn *',{exact:true}).fill('20');else{await fs.getByLabel('Thùng nước đang còn *',{exact:true}).fill('2');await fs.getByLabel('Chai lẻ đang còn *',{exact:true}).fill('0');}}
  await page.getByLabel('Tôi đã kiểm tra các số lượng và đồng ý chốt tồn ban đầu.').check();await page.getByRole('button',{name:'Chốt tồn ban đầu',exact:true}).click();await expect(page.getByText('Số đầu đã được giữ nguyên.',{exact:false})).toBeVisible();
  data=await water();expect(data.settings.initialized).toBe(true);expect(data.products.find(p=>p.id==='tap19').full).toBe(20);
 });
 await check('place an order from the calendar in the existing modal and return to the same month',async()=>{
  const before=await water(),month=before.today.slice(0,7);await page.goto(base+'/nuoc-uong/lich-dat?month='+month+'&view=list');
  await expect(page.getByRole('link',{name:'Đặt nước',exact:true})).toHaveCount(0);await expect(page.getByRole('link',{name:'Vỏ bình',exact:true})).toHaveCount(0);
  await page.getByRole('button',{name:'Đặt nước',exact:true}).click();const f=dialog();await expect(f.getByRole('heading',{name:'Đặt nước',exact:true})).toBeVisible();
  await f.getByLabel('Nhà cung cấp đơn nước',{exact:true}).selectOption(supplier.id);const product=before.products.find(p=>p.id==='tap19');await f.getByLabel(product.name,{exact:true}).check();await f.getByLabel('Số lượng '+product.name,{exact:true}).fill('3');
  await f.getByRole('button',{name:'Đã đặt',exact:true}).click();await page.waitForURL(/\/nuoc-uong\/don\//);expect((await water()).products.find(p=>p.id==='tap19').full).toBe(product.full);
  await page.getByRole('button',{name:'Ghi nhận hàng nhận',exact:true}).click();const receipt=dialog();await expect(receipt.locator('input[aria-label^="Vỏ trả"]')).toHaveCount(0);await receipt.getByRole('button',{name:'Ghi nhận phiếu',exact:true}).click();await page.waitForURL(/\/nuoc-uong\/phieu\//);
  expect((await water()).products.find(p=>p.id==='tap19').full).toBe(product.full+3);await expect(page.getByRole('columnheader',{name:'Vỏ giao lại',exact:true})).toHaveCount(0);
  await page.getByRole('link',{name:'Về Nước uống',exact:true}).click();await expect(page).toHaveURL(base+'/nuoc-uong/lich-dat?month='+month+'&view=list');await expect(page.getByRole('heading',{name:'Đơn đặt và tình hình nhận',exact:true})).toBeVisible();
  await page.screenshot({path:out+'/calendar.png',fullPage:true});
 });
 await check('issue and return intact water using the recipient instead of shell custody',async()=>{
  const before=await water(),product=before.products.find(p=>p.id==='tap19'),location='qa_Phòng họp '+randomUUID().slice(0,8);
  const submit=async(kind,quantity)=>{
   await page.goto(base+'/nuoc-uong/nhap-xuat');await page.getByRole('button',{name:kind,exact:true}).click();const f=dialog();
   await f.getByLabel('Cách chọn nơi nhận',{exact:true}).selectOption('location');await f.getByLabel('Khu vực nhận nước',{exact:true}).fill(location);
   await f.getByLabel(product.name,{exact:true}).check();await f.getByLabel('Số lượng '+product.name,{exact:true}).fill(String(quantity));
   await f.getByRole('button',{name:'Ghi nhận phiếu',exact:true}).click();await page.waitForURL(/\/nuoc-uong\/phieu\//);await expect(page.locator('main')).not.toContainText('Bình đã cấp chưa thu vỏ');
  };
  await submit('Cấp nước',2);expect((await water()).products.find(p=>p.id==='tap19').full).toBe(product.full-2);
  await submit('Nhận lại nước còn nguyên',1);expect((await water()).products.find(p=>p.id==='tap19').full).toBe(product.full-1);
 });
 await check('counts ask for usable water only and post without shell input',async()=>{
  await page.goto(base+'/nuoc-uong/kiem-ke');await page.getByRole('button',{name:'Tạo đợt kiểm kê',exact:true}).click();await dialog().getByRole('button',{name:'Chụp số sổ',exact:true}).click();await expect(dialog()).toHaveCount(0);
  await page.getByRole('button',{name:'Xem / nhập thực tế',exact:true}).first().click();const f=dialog(),data=await api('water',{section:'kiem-ke'}),count=data.counts.find(c=>c.status==='draft');
  const rows=count.lines.filter(l=>l.resource==='full');await expect(f.locator('input[type=number]')).toHaveCount(3);
  for(let i=0;i<rows.length;i++)await f.locator('input[type=number]').nth(i).fill(String(rows[i].quantity));
  await f.getByRole('button',{name:'Ghi nhận kiểm kê',exact:true}).click();await expect(f).toHaveCount(0);expect((await api('water',{section:'kiem-ke'})).counts.find(c=>c.id===count.id).status).toBe('posted');
 });
 await check('all simplified screens and old routes work at desktop widths',async()=>{
  const month=(await water()).today.slice(0,7);await page.goto(base+'/nuoc-uong/dat-nuoc?month='+month+'&view=list');await expect(page).toHaveURL(base+'/nuoc-uong/lich-dat?month='+month+'&view=list');await page.goto(base+'/nuoc-uong/vo-binh');await expect(page).toHaveURL(base+'/nuoc-uong');
  for(const width of [1440,1024]){await page.setViewportSize({width,height:1000});for(const path of ['/nuoc-uong','/nuoc-uong/nhap-xuat','/nuoc-uong/lich-dat','/nuoc-uong/bao-cao','/nuoc-uong/kiem-ke','/nuoc-uong/lich-su/tap19','/cai-dat/nuoc-uong']){const response=await page.goto(base+path);expect(response.status()).toBe(200);await expect(page.locator('h1')).toBeVisible();await expect(page.locator('main')).not.toContainText('Vỏ rỗng');expect(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth),path+' '+width).toBe(true);}}
  await page.getByRole('button',{name:'Thêm nhà cung cấp',exact:true}).click();await page.screenshot({path:out+'/supplier.png',fullPage:true});await page.keyboard.press('Escape');
 });
 expect(errors).toEqual([]);await writeFile(out+'/results.json',JSON.stringify({checks,errors},null,2));console.log('PASS '+checks.length+' checks');
}catch(error){await page.screenshot({path:out+'/failure.png',fullPage:true});throw error;}finally{await browser.close();}
