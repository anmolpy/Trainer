import {chromium} from 'playwright';
import {pathToFileURL} from 'node:url';
const b=await chromium.launch({headless:true,channel:'chromium'});
const p=await b.newPage({viewport:{width:1024,height:1024},deviceScaleFactor:1});
await p.goto(pathToFileURL(process.cwd()+'/Assets/AppIcon.svg').href);
await p.locator('svg').screenshot({path:'Assets/AppIcon.png'});
await b.close();
