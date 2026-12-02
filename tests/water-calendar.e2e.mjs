import {chromium,expect} from '@playwright/test';
import {mkdir,writeFile} from 'node:fs/promises';

const base=process.env.WATER_TEST_URL??'http://127.0.0.1:3016',out='.local/evidence/water-calendar';
if(!(await(await fetch(base+'/api/health')).json()).sandbox)throw Error('Requires an isolated sample instance');
await mkdir(out,{recursive:true});
const browser=await chromium.launch({channel:'chrome',headless:true}),context=await browser.newContext({viewport:{width:1440,height:1000}}),page=await context.newPage(),errors=[],checks=[];
page.on('pageerror',error=>errors.push(error.message));
const day=value=>new Intl.DateTimeFormat('vi-VN',{day:'2-digit',month:'2-digit',year:'numeric',timeZone:'Asia/Ho_Chi_Minh'}).format(new Date(value+'T00:00:00+07:00'));
try{
 await page.goto(base+'/login');await page.getByLabel('Email',{exact:true}).fill('huy@vfc.local');await page.locator('input[name=password]').fill('VfcLocal!2026');await page.getByRole('button',{name:'Đăng nhập',exact:true}).click();await page.waitForURL(base+'/');
 const response=await context.request.get(base+'/api/read?kind=water&section=lich-dat');expect(response.ok()).toBe(true);const data=await response.json(),order=data.orders.find(o=>!['cancelled','skipped'].includes(o.state));if(!order)throw Error('Requires a sample water order');
 const colors=[];
 for(const [kind,value]of [['order',order.order_date],['delivery',order.due_date]]){
  await page.goto(base+'/nuoc-uong/lich-dat?month='+value.slice(0,7));
  const marker=page.locator('.water-calendar-day[data-date="'+value+'"] .water-calendar-'+kind).filter({has:page.locator('strong')}).and(page.locator('a[href*="/don/'+order.id+'?"]'));
  await expect(marker).toHaveCount(1);await marker.hover();let tip=page.getByRole('tooltip');await expect(tip).toBeVisible();
  await expect(tip).toContainText(order.code);await expect(tip).toContainText(day(order.order_date));await expect(tip).toContainText(day(order.due_date));
  for(const [id,label]of [['plain19','Bình không vòi'],['tap19','Bình có vòi']]){const quantity=Number(order.lines.find(l=>l.product_id===id)?.quantity??0);await expect(tip.locator('dl>div').filter({has:page.getByText(label,{exact:true})})).toContainText(new Intl.NumberFormat('vi-VN').format(quantity)+' bình');}
  colors.push(await marker.evaluate(element=>({background:getComputedStyle(element).backgroundColor,border:getComputedStyle(element).borderLeftColor})));
  await tip.hover();await page.waitForTimeout(200);await expect(tip).toBeVisible();const box=await tip.boundingBox();expect(box.x).toBeGreaterThanOrEqual(0);expect(box.x+box.width).toBeLessThanOrEqual(1440);
  await page.screenshot({path:out+'/'+kind+'-hover.png'});await page.keyboard.press('Escape');await expect(tip).toHaveCount(0);
  await page.locator('h1').click();await marker.focus();await expect(page.getByRole('tooltip')).toBeVisible();await page.keyboard.press('Escape');await expect(page.getByRole('tooltip')).toHaveCount(0);
  checks.push(kind+' marker, dates, quantities, hover persistence, focus and Escape');
 }
 expect(colors[0].background).not.toBe(colors[1].background);expect(colors[0].border).not.toBe(colors[1].border);checks.push('distinct order and delivery colors');
 await page.setViewportSize({width:1024,height:768});await page.goto(base+'/nuoc-uong/lich-dat?month='+order.due_date.slice(0,7));await page.locator('.water-calendar-day[data-date="'+order.due_date+'"] .water-calendar-delivery').and(page.locator('a[href*="/don/'+order.id+'?"]')).hover();
 const box=await page.getByRole('tooltip').boundingBox();expect(box.x).toBeGreaterThanOrEqual(0);expect(box.x+box.width).toBeLessThanOrEqual(1024);expect(box.y).toBeGreaterThanOrEqual(0);expect(box.y+box.height).toBeLessThanOrEqual(768);expect(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth)).toBe(true);checks.push('tooltip stays within smaller viewport');
 expect(errors).toEqual([]);await writeFile(out+'/results.json',JSON.stringify({checks,errors,order:order.code},null,2));console.log('PASS '+checks.length+' calendar checks');
}catch(error){await page.screenshot({path:out+'/failure.png',fullPage:true});throw error;}finally{await context.close();await browser.close();}
