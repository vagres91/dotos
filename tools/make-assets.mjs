// Draws the wallpaper, boot screen and boot menu pictures from assets/logo-white.png.
// Run: node tools/make-assets.mjs   (needs playwright with chromium)
import { createRequire } from 'node:module';
import fs from 'node:fs';
import path from 'node:path';
const require = createRequire(import.meta.url);
const { chromium } = require(process.env.PLAYWRIGHT || 'playwright');

const root = path.resolve(path.dirname(new URL(import.meta.url).pathname), '..');
const inc = path.join(root, 'config/includes.chroot');
const logo = 'data:image/png;base64,' + fs.readFileSync(path.join(root, 'assets/logo-white.png')).toString('base64');
const browser = await chromium.launch();

async function draw(out, w, h, html, transparent = true) {
  const page = await browser.newPage({ viewport: { width: w, height: h } });
  await page.setContent(`<style>*{margin:0;box-sizing:border-box}html,body{width:${w}px;height:${h}px;overflow:hidden;background:${transparent ? 'transparent' : '#0a0b0f'}}</style>${html}`);
  await page.waitForTimeout(100);
  const file = path.join(inc, out);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  await page.screenshot({ path: file, omitBackground: transparent });
  await page.close();
}

const glow = (x, y, r, c, a) => `radial-gradient(circle at ${x}% ${y}%, ${c}${a} 0%, transparent ${r}%)`;
const night = `background:${[
  glow(8, 18, 42, '#2f93d6', '2e'), glow(62, 0, 46, '#8b4af0', '2b'),
  glow(94, 70, 44, '#19c0e6', '1f'), glow(30, 104, 46, '#ff5b37', '29'),
].join(',')},#0a0b0f`;
const worlds = ['#2f93d6', '#ff5b37', '#8b4af0', '#19c0e6', '#5d67ee', '#6a2ae0', '#e5242f', '#f2b01e', '#e2449a'];

// Wallpaper: the night canvas, the logo, and one dot for each world.
await draw('usr/share/wallpapers/Dotos/contents/images/3840x2160.png', 3840, 2160, `
<div style="position:absolute;inset:0;${night}"></div>
<img src="${logo}" style="position:absolute;left:1700px;top:760px;width:440px;opacity:.92">
<div style="position:absolute;left:0;right:0;top:1290px;display:flex;justify-content:center;gap:34px">
${worlds.map((c) => `<i style="width:18px;height:18px;border-radius:50%;background:${c}"></i>`).join('')}</div>`, false);

// Logo as an app icon and for the login and loading screens.
await draw('usr/share/icons/hicolor/256x256/apps/dotos.png', 256, 256, `<img src="${logo}" style="width:220px;margin:22px 18px">`);
await draw('usr/share/plasma/look-and-feel/org.dotos.desktop/contents/splash/images/logo.png', 400, 400, `<img src="${logo}" style="width:400px">`);

// Boot screen (Plymouth).
const ply = 'usr/share/plymouth/themes/dotos/';
await draw(ply + 'logo.png', 260, 260, `<img src="${logo}" style="width:260px">`);
await draw(ply + 'ball.png', 512, 512, '<div style="width:512px;height:512px;border-radius:50%;background:#fff"></div>');
for (let i = 0; i < worlds.length; i++) await draw(`${ply}dot${i}.png`, 14, 14, `<div style="width:14px;height:14px;border-radius:50%;background:${worlds[i]}"></div>`);
await draw(ply + 'entry.png', 420, 48, '<div style="width:420px;height:48px;border-radius:12px;background:#07080b;border:1px solid #2a2c33"></div>');
await draw(ply + 'bullet.png', 10, 10, '<div style="width:10px;height:10px;border-radius:50%;background:#ecedf2"></div>');

// Boot menu (GRUB).
const grub = 'usr/share/grub/themes/dotos/';
await draw(grub + 'background.png', 1920, 1080, `<div style="position:absolute;inset:0;${night}"></div>`, false);
await draw(grub + 'logo.png', 150, 150, `<img src="${logo}" style="width:150px">`);
// The selected row is a 9-slice rounded box with a 2px light under it, like a DotBase door.
const s = 14;
const box = `<div style="width:${s * 3}px;height:${s * 3}px;border-radius:${s}px;background:#1d212b;border:1px solid #3a3e4a"></div>`;
const parts = { nw: [0, 0], n: [s, 0], ne: [2 * s, 0], w: [0, s], c: [s, s], e: [2 * s, s], sw: [0, 2 * s], s: [s, 2 * s], se: [2 * s, 2 * s] };
for (const [k, [x, y]] of Object.entries(parts)) await draw(`${grub}select_${k}.png`, s, s, `<div style="position:absolute;left:${-x}px;top:${-y}px">${box}</div>`);
const icon = (svg) => `<svg width="32" height="32" viewBox="0 0 32 32">${svg}</svg>`;
await draw(grub + 'icons/dotos.png', 32, 32, `<img src="${logo}" style="width:30px;margin:1px">`);
await draw(grub + 'icons/windows.png', 32, 32, icon('<g fill="#2f93d6"><rect x="4" y="4" width="11" height="11" rx="2"/><rect x="17" y="4" width="11" height="11" rx="2"/><rect x="4" y="17" width="11" height="11" rx="2"/><rect x="17" y="17" width="11" height="11" rx="2"/></g>'));
await draw(grub + 'icons/gnu-linux.png', 32, 32, icon('<circle cx="16" cy="16" r="11" fill="none" stroke="#f2b01e" stroke-width="3"/><circle cx="16" cy="16" r="4" fill="#f2b01e"/>'));
await browser.close();
