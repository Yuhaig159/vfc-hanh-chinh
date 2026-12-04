import {chromium,expect as baseExpect} from '@playwright/test';
const expect=baseExpect.configure({timeout:20000});
import {readFile,mkdir,writeFile} from 'node:fs/promises';
const env=JSON.parse(await readFile('.local/analysis/allocation-workflow-env.json','utf8')),base='http://127.0.0.1:'+env.port,out='.local/evidence/allocation-workflow';
if(!(await(await fetch(base+'/api/health')).json()).sandbox)throw Error('Requires an isolated sample instance');
await mkdir(out,{recursive:true});
const browser=await chromium.launch({channel:'chrome',headless:true}),context=await browser.newContext({viewport:{width:1440,height:1000}}),page=await context.newPage(),errors=[],checks=[];
page.setDefaultTimeout(30000);page.on('pageerror',e=>errors.push(e.message));
const api=async(kind,params={})=>{const r=await context.request.get(base+'/api/read?'+new URLSearchParams({kind,...params}));expect(r.ok()).toBe(true);return r.json();};
const stock=()=>api('stock'),amount=(data,id)=>Number(data.find(i=>i.id===id).on_hand),dialog=()=>page.getByRole('dialog',{name:'Cấp theo đợt',exact:true});
const check=async(name,fn)=>{try{await fn();checks.push(name);console.log('PASS',name);}catch(error){await page.screenshot({path:out+'/failure.png',fullPage:true});throw error;}};
const saveWork=async(scope)=>{const details=scope.locator('.allocation-inline-profile');if(!await details.evaluate(e=>e.open))await details.locator('summary').click();await scope.getByLabel('Ngành / khối',{exact:true}).selectOption('NOD');await scope.getByLabel('Công việc đang làm',{exact:true}).selectOption('office');await scope.getByRole('button',{name:'Lưu công việc',exact:true}).click();await expect(details).not.toHaveJSProperty('open',true);};
const chooseItem=async(scope,name)=>{const picker=scope.getByRole('combobox',{name:/Mặt hàng/});await picker.fill(name);await scope.getByRole('option',{name:new RegExp(name)}).click();};
let dailyCampaign,batchCampaign;
try{
 await page.goto(base+'/login');await page.getByLabel('Email',{exact:true}).fill('huy@vfc.local');await page.locator('input[name=password]').fill('VfcLocal!2026');await page.getByRole('button',{name:'Đăng nhập',exact:true}).click();await page.waitForURL(base+'/');
 await check('daily issuance repairs missing work and chooses two categories inline',async()=>{
  await page.goto(base+'/kho/dong-phuc/cap-le');await expect(page.getByRole('heading',{name:'Việc cần làm trước khi cấp',exact:true})).toBeVisible();
  const picker=page.getByRole('combobox',{name:'Nhân sự cần cấp đồng phục',exact:true});await picker.fill('WF-DAILY');await page.getByRole('option',{name:/Nguyễn Văn An/}).click();
  await saveWork(page.locator('.allocation-person-sheet'));await expect(page.locator('.allocation-person-table tbody tr')).toHaveCount(4);
  const blue=page.locator('#allocation-row-blue_shirt'),rain=page.locator('#allocation-row-raincoat');
  await blue.getByLabel(/Cỡ Áo xanh/).fill('M');await chooseItem(blue,'Áo xanh VFC nam cỡ M');await chooseItem(rain,'Áo mưa VFC');
  await blue.getByRole('checkbox',{name:'Cấp Áo xanh thương hiệu VFC',exact:true}).check();await blue.getByRole('spinbutton',{name:'Số lượng cấp Áo xanh thương hiệu VFC',exact:true}).fill('1');await rain.getByRole('checkbox',{name:'Cấp Áo mưa',exact:true}).check();
  const before=await stock();await page.getByRole('button',{name:'Ghi một phiếu xuất cho 2 món',exact:true}).click();await expect(page.getByRole('link',{name:'In và ký nhận',exact:true})).toBeVisible();
  const href=await page.getByRole('link',{name:'In và ký nhận',exact:true}).getAttribute('href');dailyCampaign=href.split('/')[3];
  const deliveries=await api('allocation_deliveries',{id:dailyCampaign});expect(deliveries.rows).toHaveLength(2);expect(new Set(deliveries.rows.map(r=>r.document_id)).size).toBe(1);
  const after=await stock();expect(amount(after,env.items[0].id)).toBe(amount(before,env.items[0].id)-1);expect(amount(after,env.items[1].id)).toBe(amount(before,env.items[1].id)-1);
  const data=await api('allocation_workflow',{person:env.staff[0].id}),row=data.rows[0];expect(row.snapshot.size_profile.blue_shirt).toBe('M');expect(row.evaluations.find(e=>e.category.id==='blue_shirt').evaluation.remaining).toBe(3);
  await page.screenshot({path:out+'/person.png',fullPage:true});
 });
 await check('one-person receipt contains every issued item and a signature column',async()=>{
  await page.getByRole('link',{name:'In và ký nhận',exact:true}).click();await expect(page.locator('.allocation-receipt tbody tr')).toHaveCount(1);await expect(page.getByRole('columnheader',{name:'Chữ ký người nhận',exact:true})).toBeVisible();
  const receipt=await api('allocation_receipt',{id:dailyCampaign});expect(receipt.rows[0].quantities).toEqual({blue_shirt:1,raincoat:1});expect(receipt.rows[0].acknowledged).toBe(false);await page.screenshot({path:out+'/person-receipt.png',fullPage:true});
 });
 await check('campaign readiness repairs missing work, size and items inside the wizard',async()=>{
  await page.goto(base+'/kho/dong-phuc/cap-le');await page.getByRole('button',{name:'Cấp theo đợt',exact:true}).click();const f=dialog();
  await f.getByRole('button',{name:'Đơn vị cần cấp',exact:true}).click();await f.getByRole('textbox',{name:'Tìm đơn vị trong cơ cấu',exact:true}).fill('Đơn vị cấp đồng phục mẫu');await f.getByRole('button',{name:'Đơn vị cấp đồng phục mẫu',exact:true}).click();
  await f.getByLabel('Tên đợt (có thể để trống)',{exact:true}).fill('Đợt cấp thử theo đơn vị');await f.getByLabel('Áo xanh thương hiệu VFC',{exact:true}).check();await f.getByRole('button',{name:'Kiểm tra sẵn sàng',exact:true}).click();
  await expect(f.locator('.allocation-readiness-summary')).toContainText('2 người trong đợt');await expect(f.locator('.allocation-readiness-person')).toHaveCount(1);await saveWork(f.locator('.allocation-readiness-person'));
  await f.getByLabel(/Cỡ Áo xanh.*WF-BATCH-B/).fill('M');await expect(f.getByRole('combobox',{name:/Mặt hàng.*WF-BATCH-B/})).toHaveValue('Áo xanh VFC nam cỡ M');
  await f.getByRole('button',{name:'Lưu mặt hàng và cỡ',exact:true}).click();await expect(f.getByRole('button',{name:'Sang bảng giao',exact:true})).toBeEnabled();await expect(f).toContainText('Danh sách đã sẵn sàng.');
  await f.screenshot({path:out+'/readiness.png'});await f.getByRole('button',{name:'Sang bảng giao',exact:true}).click();await expect(f.locator('.allocation-matrix tbody tr')).toHaveCount(2);
 });
 await check('matrix records two people in one call and prints the complete signature list',async()=>{
  const f=dialog();await f.getByRole('spinbutton',{name:'Số giao Áo xanh thương hiệu VFC WF-BATCH-A',exact:true}).fill('2');await f.getByRole('spinbutton',{name:'Số giao Áo xanh thương hiệu VFC WF-BATCH-B',exact:true}).fill('3');await f.getByLabel('Người nhận thay đơn vị *',{exact:true}).fill('Đầu mối nhận đồ mẫu');
  await f.screenshot({path:out+'/matrix.png'});const before=await stock();await f.getByRole('button',{name:'Ghi giao một lần cho 2 người',exact:true}).click();await expect(page.getByRole('heading',{name:'Đã ghi giao đồng phục',exact:true})).toBeVisible();
  const print=page.getByRole('link',{name:'In danh sách ký nhận',exact:true});batchCampaign=(await print.getAttribute('href')).split('/')[3];expect(amount(await stock(),env.items[0].id)).toBe(amount(before,env.items[0].id)-5);await print.click();
  await expect(page.locator('.allocation-receipt tbody tr')).toHaveCount(2);const receipt=await api('allocation_receipt',{id:batchCampaign});expect(receipt.rows.map(r=>r.quantities.blue_shirt).sort()).toEqual([2,3]);await page.screenshot({path:out+'/batch-receipt.png',fullPage:true});
  const beforeAck=await stock();await page.getByLabel('Tôi đã đối chiếu đủ chữ ký người nhận trên danh sách này',{exact:true}).check();await page.getByRole('button',{name:'Xác nhận đã thu đủ chữ ký',exact:true}).click();await expect(page.getByText('Đã ghi nhận ký nhận của danh sách này.',{exact:true})).toBeVisible();expect(await stock()).toEqual(beforeAck);
 });
 await check('settings group policy switches under Advanced and show accepted separate quotas',async()=>{
  await page.goto(base+'/cai-dat/cap-phat');const advanced=page.locator('#nang-cao');await advanced.locator('summary').click();await expect(advanced).toContainText('Thủ kho PCO được 3 bộ');await expect(advanced).toContainText('trưởng trạm Khử trùng được 2 bộ');await expect(advanced).toContainText('do thủ kho quyết định');
  for(const width of [1440,1024]){await page.setViewportSize({width,height:1000});await page.goto(base+'/kho/dong-phuc?person='+env.staff[0].id);await expect(page.locator('.allocation-person-table tbody tr')).toHaveCount(4);expect(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth)).toBe(true);await expect(page.getByRole('combobox',{name:/Mặt hàng Áo xanh.*WF-DAILY/})).toHaveValue('Áo xanh VFC nam cỡ M');}
 });
 const extra=await api('allocation_workflow',{person:env.staff[0].id,issue_kind:'supplemental'});expect(extra.rows[0].evaluations.find(e=>e.category.id==='blue_shirt').evaluation.status).toBe('as_needed');
 expect(errors).toEqual([]);await writeFile(out+'/results.json',JSON.stringify({checks,errors,dailyCampaign,batchCampaign},null,2));console.log('PASS '+checks.length+' workflow checks');
}finally{await context.close();await browser.close();}
