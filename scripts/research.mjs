import { chromium } from 'playwright';
import fs from 'node:fs/promises';
const browser = await chromium.launch({headless:true,channel:"chromium"});
const page = await browser.newPage({viewport:{width:390,height:844},deviceScaleFactor:1});
await page.goto('https://www.builtworkout.com/demo', {waitUntil:'networkidle'});
await page.screenshot({path:'docs/reference/built-demo-front.png',fullPage:true});
await fs.writeFile('docs/reference/demo-dom.txt',await page.locator('body').innerText());
console.log(await page.locator('button').evaluateAll(es=>es.map(e=>({text:e.textContent,aria:e.getAttribute('aria-label'),title:e.title}))));
await browser.close();
