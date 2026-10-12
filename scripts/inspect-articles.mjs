import {chromium} from 'playwright';
import fs from 'node:fs/promises';
const browser=await chromium.launch({headless:true,channel:'chromium'});
const page=await browser.newPage();
const slugs=['muscle-recovery-after-workout-2','muscle-recovery-time-chart','what-does-rpe-mean','what-is-progressive-overload','rest-between-sets-for-muscle-growth','training-frequency-for-hypertrophy','muscle-soreness-vs-injury'];
for(const slug of slugs){try{const response=await page.goto(`https://www.builtworkout.com/blog/${slug}`,{waitUntil:'domcontentloaded'});const text=await page.locator('body').innerText();await fs.writeFile(`.tools/article-${slug}.txt`,text);console.log(slug,response.status(),text.length);}catch(e){console.log(slug,e.message);}}
await page.goto('https://www.builtworkout.com/blog',{waitUntil:'domcontentloaded'});
console.log(await page.locator('a').evaluateAll(es=>es.filter(e=>/volume|plateau|soreness|pain/.test(e.href)).map(e=>({text:e.textContent,url:e.href}))));
await page.goto('https://apps.apple.com/us/app/built-workout/id6746733696',{waitUntil:'domcontentloaded'});
await page.screenshot({path:'docs/reference/app-store-listing.png',fullPage:true});
console.log(await page.locator('img').evaluateAll(es=>es.map(e=>({alt:e.alt,src:e.currentSrc})).filter(e=>/screenshot/i.test(e.alt))));
await browser.close();
