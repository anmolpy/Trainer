import {chromium} from 'playwright';
import {pathToFileURL} from 'node:url';
const b=await chromium.launch({headless:true,channel:'chromium'});
const p=await b.newPage({viewport:{width:900,height:740}});
await p.goto(pathToFileURL(process.cwd()+'/docs/anatomy-preview.html').href);
await p.screenshot({path:'docs/anatomy-preview.png'});
await b.close();
