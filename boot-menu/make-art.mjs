// Draws the boot menu pictures, like "Choose your system." in the web preview.
// Run: node boot-menu/make-art.mjs   (needs playwright with chromium)
import { createRequire } from 'node:module';
import fs from 'node:fs';
import path from 'node:path';
const { chromium } = createRequire(import.meta.url)(process.env.PLAYWRIGHT || 'playwright');
const here = path.dirname(new URL(import.meta.url).pathname), root = path.join(here, '..');
const out = path.join(here, 'files/boot/grub/themes/dotos-menu');
const ICONS = (await import(path.join(root, 'tools/icons.mjs'))).default;
const uri = f => 'data:image/svg+xml;base64,' + fs.readFileSync(path.join(here, 'assets', f)).toString('base64');
const font = w => `@font-face{font-family:DM;font-weight:${w};src:url(data:font/ttf;base64,${fs.readFileSync(path.join(root, `config/includes.chroot/usr/share/fonts/truetype/dm-sans/DMSans-${{ 400: 'Regular', 700: 'Bold' }[w]}.ttf`)).toString('base64')})}`;
const browser = await chromium.launch();
async function draw(name, w, h, html) {
  const page = await browser.newPage({ viewport: { width: w, height: h } });
  await page.setContent(`<style>${font(400)}${font(700)}*{margin:0;box-sizing:border-box}html,body{width:${w}px;height:${h}px;overflow:hidden}body{font-family:DM;color:#ecedf2}</style>${html}`);
  await page.evaluate(() => document.fonts.ready);
  fs.mkdirSync(path.join(out, 'icons'), { recursive: true });
  await page.screenshot({ path: path.join(out, name + '.png'), omitBackground: true });
  await page.close();
}
const line = (n, c) => `<svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="${c}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${ICONS[n].replace(/currentColor/g, c)}</svg>`;
const circle = (ic, bg = '#171a22') => `<span style="width:44px;height:44px;border-radius:50%;background:${bg};display:grid;place-items:center;flex:none">${ic}</span>`;

await draw('background', 1920, 1080, '<div style="position:absolute;inset:0;background:radial-gradient(60% 50% at 50% 112%,#2a2d38,#0a0b0f)"></div>');
const head = t => `<div style="display:flex;flex-direction:column;align-items:center"><img src="${uri('logo-white.svg')}" style="width:72px;height:72px;margin-bottom:14px"><h1 style="font-size:42px;letter-spacing:-.03em;line-height:46px;white-space:nowrap">${t}<i style="color:#6d7284;font-style:normal">.</i></h1></div>`;
await draw('head', 640, 134, head('Choose your system'));
await draw('head-more', 640, 134, head('More options'));
// GRUB cannot draw two lines or two fonts in one row, so a row's circle, title and subtitle are one picture.
const rows = {
  'dotos-kubuntu': ['Kubuntu', 'Start normally', circle(`<img src="${uri('kubuntu.svg')}" style="width:26px;height:26px">`, '#0079c1')],
  'dotos-windows': ['Windows', 'Your other system', circle(line('windows', '#2f93d6'))],
  'dotos-more': ['Kubuntu, more options', 'Older versions and recovery', circle(line('sliders', '#8b4af0'))],
  'dotos-setup': ['Computer setup', 'UEFI firmware settings', circle(line('cpu', '#f2b01e'))],
};
for (const [k, [t, sub, ic]] of Object.entries(rows))
  await draw(`icons/${k}`, 400, 64, `<div style="display:flex;align-items:center;gap:14px;height:64px">${ic}<div style="line-height:1.3"><b style="display:block;font-size:17px">${t}</b><small style="font-size:14px;color:#9a9fb0">${sub}</small></div></div>`);
// The selected row: left, middle and right slices only, exactly one row high, so GRUB never stretches the
// corners or the dot and never shifts the rows. The right slice carries the dot.
for (const [name, H] of [['select', 64], ['pick', 44]]) {
  const L = 14, R = 34, W = L + 20 + R;
  const box = `<div style="width:${W}px;height:${H}px;border-radius:14px;background:#111319;border:1px solid #ecedf229;position:relative"><i style="position:absolute;right:18px;top:${H / 2 - 4.5}px;width:7px;height:7px;border-radius:50%;background:#ecedf2"></i></div>`;
  for (const [k, x, w] of [['w', 0, L], ['c', L, 20], ['e', W - R, R]]) await draw(`${name}_${k}`, w, H, `<div style="position:absolute;left:${-x}px;top:0">${box}</div>`);
}
// The timer. Secure Boot does not let GRUB load fonts, so the hint is part of the track's picture;
// it disappears with the timer when a key is pressed.
const track = c => `<div style="height:3px;border-radius:3px;background:${c}"></div>`;
await draw('track_c', 560, 48, `${track('#171a22')}<p style="margin-top:13px;text-align:center;font-size:14px;line-height:20px;color:#9a9fb0">Starts when the line fills up. Press an arrow key to stop the timer.</p>`);
await draw('fill_c', 560, 48, track('#ecedf2'));
await browser.close();
