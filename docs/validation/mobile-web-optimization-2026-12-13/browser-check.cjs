// Usage: node tools/check_web_performance.cjs <export-dir> <playwright-module> <browser-exe> <report.json>
// The export must use tests/web_performance_check.tscn in an isolated project.
const fs = require('node:fs');
const path = require('node:path');
const http = require('node:http');
const { once } = require('node:events');
const [directory, modulePath, executablePath, reportPath] = process.argv.slice(2);
const startupOnly = process.argv.includes('--startup');
const portrait = process.argv.includes('--portrait');
const mobile = process.argv.includes('--mobile');
if (!reportPath) throw new Error('Supply export directory, Playwright module, browser executable and report path');
const root = path.resolve(directory);
const { chromium } = require(path.resolve(modulePath));
const messages = [];
const errors = [];
let browser;
const server = http.createServer((req, res) => {
  const name = decodeURIComponent(new URL(req.url, 'http://localhost').pathname);
  const file = path.resolve(root, '.' + (name === '/' ? '/index.html' : name));
  if (!file.startsWith(root + path.sep) || !fs.existsSync(file) || !fs.statSync(file).isFile()) {
    res.writeHead(404).end();
    return;
  }
  const mime = { '.html': 'text/html', '.js': 'application/javascript', '.wasm': 'application/wasm', '.png': 'image/png' };
  res.writeHead(200, { 'Content-Type': mime[path.extname(file)] || 'application/octet-stream', 'Cache-Control': 'no-store' });
  fs.createReadStream(file).pipe(res);
});
(async () => {
  server.listen(0, '127.0.0.1');
  await once(server, 'listening');
  browser = await chromium.launch({ executablePath, headless: true,
    args: ['--use-angle=d3d11', '--autoplay-policy=no-user-gesture-required'] });
  const page = await browser.newPage({ viewport: portrait ? { width: 390, height: 844 } : { width: 1280, height: 720 }, ...(mobile ? {isMobile:true,hasTouch:true,userAgent:'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36'} : {}) });
  page.on('console', message => {
    const text = message.text();
    messages.push(text);
    if (/^PERF |WEB_PERFORMANCE_RESULT|HUD_ICON_RESULT|^FAIL /.test(text)) console.log(text);
    if (text.startsWith('PERF entry_ms=')) page.screenshot({path:reportPath.replace(/\.json$/, '-game.png')}).catch(error=>errors.push(String(error)));
    if (text.startsWith('HUD_CAPTURE ')) {
      const label = text.slice('HUD_CAPTURE '.length).replace(/[^a-z0-9-]/gi, '');
      page.screenshot({ path: reportPath.replace(/\.json$/, '-' + label + '.png') }).catch(error => errors.push(String(error)));
    }
    if (/SCRIPT ERROR|Parse Error/.test(text)) errors.push(text);
  });
  page.on('pageerror', error => errors.push(String(error)));
  await page.goto(`http://127.0.0.1:${server.address().port}/`, { waitUntil: 'domcontentloaded' });
  await page.waitForFunction(() => document.querySelector('canvas'), null, { timeout: 30000 });
  let result;
  if (startupOnly) {
    await page.locator('#status').waitFor({ state: 'detached', timeout: 120000 });
    await page.waitForTimeout(3000);
    await page.screenshot({ path: reportPath.replace(/\.json$/, '.png') });
    result = 'PRODUCTION_STARTUP_READY';
  } else {
    const deadline = Date.now() + 180000;
    while (!messages.some(text => /WEB_PERFORMANCE_RESULT|HUD_ICON_RESULT/.test(text)) && Date.now() < deadline) {
      await page.waitForTimeout(500);
      if (errors.length) break;
    }
    result = messages.find(text => /WEB_PERFORMANCE_RESULT|HUD_ICON_RESULT/.test(text)) || 'TIMEOUT';
  }
  const deviceCorrect = startupOnly || messages.some(text=>mobile ? /PERF device_mobile=true default_render_scale=0.5 applied_render_scale=0.5/.test(text) : /PERF device_mobile=false default_render_scale=1.0 applied_render_scale=1.0/.test(text));
  const passed = deviceCorrect && (result === 'PRODUCTION_STARTUP_READY' || /(?:WEB_PERFORMANCE_RESULT|HUD_ICON_RESULT) (\d+)\/\1\b/.test(result)) && !errors.length;
  const report = { mobileEmulation: mobile, browser: await browser.version(), viewport: portrait ? '390x844' : '1280x720', result, passed, errors, messages };
  fs.mkdirSync(path.dirname(path.resolve(reportPath)), { recursive: true });
  fs.writeFileSync(reportPath, JSON.stringify(report, null, 2) + '\n');
  if (!passed) process.exitCode = 1;
})().catch(error => { console.error(error); process.exitCode = 1; })
  .finally(async () => { await browser?.close(); server.close(); });
