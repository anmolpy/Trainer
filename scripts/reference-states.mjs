import { chromium } from 'playwright';
import fs from 'node:fs/promises';
const browser = await chromium.launch({headless:true,channel:'chromium'});
const page = await browser.newPage({viewport:{width:375,height:812},deviceScaleFactor:1});
await page.goto('https://www.builtworkout.com/demo',{waitUntil:'networkidle'});
await page.evaluate(()=>document.fonts.ready);
const capture=async name=>{await page.screenshot({path:`docs/reference/${name}.png`,fullPage:true});};
await capture('built-mini-front');
console.log(await page.locator('svg').evaluateAll(es=>es.map(e=>({id:e.id,cls:e.getAttribute('class'),rect:e.getBoundingClientRect().toJSON(),paths:e.querySelectorAll('path').length}))));
await fs.writeFile('.tools/demo.html',await page.content());
const measurements=await page.locator('button').evaluateAll(es=>es.filter(e=>e.checkVisibility()).map(e=>({text:e.textContent.trim(),title:e.title,box:e.getBoundingClientRect().toJSON(),background:getComputedStyle(e).backgroundColor,color:getComputedStyle(e).color,radius:getComputedStyle(e).borderRadius,font:getComputedStyle(e).fontSize})));
await fs.writeFile('docs/reference/measurements.json',JSON.stringify({date:new Date().toISOString(),viewport:{width:375,height:812},buttons:measurements},null,2));
for(const body of ['Male','Female']){await page.getByRole('button',{name:body,exact:true}).click();for(const view of ['Front','Side','Back']){await page.getByRole('button',{name:view,exact:true}).click();await capture(`built-${body.toLowerCase()}-${view.toLowerCase()}`);}}
await page.getByTitle('Toggle Heatmap').click();await capture('built-heatmap-off');
await page.getByTitle('Toggle Heatmap').click();
await page.getByTitle('Reset All').click();await capture('built-reset-dialog');
console.log((await page.locator('body').innerText()).slice(-3500));
await browser.close();
