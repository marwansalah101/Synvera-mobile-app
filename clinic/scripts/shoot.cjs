/* Headless visual-evidence capture: serve dist/, drive Chrome, screenshot each screen. */
const http = require('http');
const fs = require('fs');
const path = require('path');
const puppeteer = require('puppeteer-core');

const DIST = path.join(__dirname, '..', 'dist');
const OUT = path.join(__dirname, '..', 'screenshots');
const PORT = 8099;
const CHROME = 'C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe';

const MIME = {
  '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css',
  '.json': 'application/json', '.ttf': 'font/ttf', '.otf': 'font/otf',
  '.png': 'image/png', '.jpg': 'image/jpeg', '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon', '.map': 'application/json',
};

function resolveFile(urlPath) {
  let p = decodeURIComponent(urlPath.split('?')[0]);
  if (p === '/') return path.join(DIST, 'index.html');
  const direct = path.join(DIST, p);
  if (fs.existsSync(direct) && fs.statSync(direct).isFile()) return direct;
  const html = path.join(DIST, p + '.html');
  if (fs.existsSync(html)) return html;
  if (p.startsWith('/patient/')) return path.join(DIST, 'patient', '[id].html');
  return path.join(DIST, 'index.html');
}

const server = http.createServer((req, res) => {
  const file = resolveFile(req.url);
  fs.readFile(file, (err, data) => {
    if (err) { res.writeHead(404); res.end('404'); return; }
    res.writeHead(200, { 'Content-Type': MIME[path.extname(file)] || 'application/octet-stream' });
    res.end(data);
  });
});

const SHOTS = [
  { name: '1-dashboard-doctor', url: '/', wait: 'صباح' },
  { name: '2-appointments', url: '/appointments', wait: 'مواعيدي' },
  { name: '3-patients', url: '/patients', wait: 'المرضى' },
  { name: '4-billing', url: '/billing', wait: 'الكشف' },
  { name: '5-settings', url: '/settings', wait: 'اللغة' },
  { name: '6-book', url: '/book', wait: 'حجز' },
];

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

(async () => {
  if (!fs.existsSync(OUT)) fs.mkdirSync(OUT, { recursive: true });
  await new Promise((r) => server.listen(PORT, r));
  console.log('server up on', PORT);

  const browser = await puppeteer.launch({
    executablePath: CHROME,
    headless: 'new',
    args: ['--no-sandbox', '--force-device-scale-factor=2'],
  });
  const page = await browser.newPage();
  await page.setViewport({ width: 402, height: 874, deviceScaleFactor: 2, isMobile: true });

  for (const s of SHOTS) {
    try {
      await page.goto(`http://localhost:${PORT}${s.url}`, { waitUntil: 'networkidle0', timeout: 30000 });
      await page.waitForFunction(
        (t) => document.body && document.body.innerText.includes(t),
        { timeout: 20000 },
        s.wait
      );
      await sleep(900); // let fonts settle + toast/layout
      await page.screenshot({ path: path.join(OUT, `${s.name}.png`) });
      console.log('OK   ', s.name);
    } catch (e) {
      await page.screenshot({ path: path.join(OUT, `${s.name}-FAIL.png`) });
      console.log('FAIL ', s.name, '-', String(e.message).split('\n')[0]);
    }
  }

  // Bonus: toggle to English on settings to prove bilingual + LTR flip
  try {
    await page.goto(`http://localhost:${PORT}/settings`, { waitUntil: 'networkidle0', timeout: 30000 });
    await page.waitForFunction(() => document.body.innerText.includes('اللغة'), { timeout: 15000 });
    await page.evaluate(() => {
      const els = [...document.querySelectorAll('div')];
      const en = els.find((e) => e.children.length === 0 && e.innerText.trim() === 'English');
      if (en) en.click();
    });
    await sleep(900);
    await page.screenshot({ path: path.join(OUT, '7-settings-english.png') });
    console.log('OK    7-settings-english');
  } catch (e) {
    console.log('FAIL  english toggle -', String(e.message).split('\n')[0]);
  }

  await browser.close();
  server.close();
  console.log('done');
})();
