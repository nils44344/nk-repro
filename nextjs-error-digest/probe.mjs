// Opens each page in headless Chromium and prints what a visitor sees: status, page text, browser console.
import { chromium } from 'playwright';
const base = process.argv[2];
const browser = await chromium.launch();
for (const path of ['/boom', '/caught', '/custom', '/client-boom', '/action']) {
  const page = await browser.newPage();
  const logs = [];
  page.on('console', m => logs.push(`console.${m.type()}: ${m.text()}`));
  page.on('pageerror', e => logs.push(`pageerror: ${e.message}`));
  let status = 'none';
  try {
    const r = await page.goto(base + path, { waitUntil: 'networkidle', timeout: 30000 });
    status = r ? r.status() : 'none';
    if (path === '/action') { await page.click('#go'); await page.waitForTimeout(2500); }
    await page.waitForTimeout(1500);
  } catch (e) { logs.push('goto failed: ' + e.message); }
  const text = await page.evaluate(() => document.body ? document.body.innerText : '(no body)').catch(e => 'eval failed ' + e.message);
  console.log(`\n### ${path}  status=${status}`);
  console.log('--- page text ---\n' + text.trim());
  console.log('--- browser console ---\n' + (logs.join('\n') || '(none)'));
  await page.close();
}
await browser.close();
