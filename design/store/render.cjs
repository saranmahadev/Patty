// Draws the Google Play images and the site's icons from this folder:
//   docs/store/feature-graphic.png  1024 x 500, no transparency
//   docs/store/icon-512.png         512 x 512, square (Play rounds it)
// Run: node design/store/render.cjs (needs Playwright)
const { chromium } = require('playwright');
const path = require('path');
const root = path.join(__dirname, '..', '..');
const file = (p) => path.join(root, p);

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1024, height: 500 } });
  await page.goto('file://' + file('design/store/feature.html'));
  await page.evaluate(() => document.fonts.ready);
  await page.screenshot({ path: file('docs/store/feature-graphic.png') });
  await page.screenshot({ path: file('site/media/share.jpg'), type: 'jpeg', quality: 88 });
  for (const [size, out] of [
    [512, 'docs/store/icon-512.png'],
    [180, 'site/icons/apple-touch-icon.png'],
    [32, 'site/icons/favicon-32.png'],
  ]) {
    await page.setViewportSize({ width: size, height: size });
    await page.setContent(
      `<style>body{margin:0}svg{display:block;width:${size}px;height:${size}px}</style>` +
        require('fs').readFileSync(file('design/store/icon.svg'), 'utf8'),
    );
    await page.screenshot({ path: file(out) });
  }
  await browser.close();
})();
