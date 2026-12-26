// Draws the boot screen and boot menu pictures from assets/logo-white.png.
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

// Logo as an app icon and for the login and loading screens.
await draw('usr/share/icons/hicolor/256x256/apps/dotos.png', 256, 256, `<img src="${logo}" style="width:220px;margin:22px 18px">`);
await draw('usr/share/plasma/look-and-feel/org.dotos.desktop/contents/splash/images/logo.png', 400, 400, `<img src="${logo}" style="width:400px">`);

// The Dotos mark: a ring with a dot in the middle (128 px box, ring r 55.9 stroke 6.8, dot r 15.55).
const mark = (c, px) => `<svg xmlns="http://www.w3.org/2000/svg" width="${px}" height="${px}" viewBox="0 0 128 128"><circle cx="64" cy="64" r="55.9" fill="none" stroke="${c}" stroke-width="6.8"/><circle cx="64" cy="64" r="15.55" fill="${c}"/></svg>`;
const ui = 'usr/lib/x86_64-linux-gnu/qt6/qml/org/dotos/ui/';
await draw(ui + 'logo-ink.png', 256, 256, mark('#ecedf2', 256));
await draw(ui + 'logo-night.png', 256, 256, mark('#0a0b0f', 256));

// Boot screen (Plymouth).
const ply = 'usr/share/plymouth/themes/dotos/';
await draw(ply + 'logo.png', 260, 260, `<img src="${logo}" style="width:260px">`);
// The ring draws itself in 30 steps, then the dot appears
for (let i = 0; i < 30; i++) {
  const len = 2 * Math.PI * 55.9, part = len * (i + 1) / 30;
  await draw(`${ply}ring${String(i).padStart(2, '0')}.png`, 260, 260, `<svg width="260" height="260" viewBox="0 0 128 128"><circle cx="64" cy="64" r="55.9" fill="none" stroke="#ecedf2" stroke-width="6.8" stroke-dasharray="${part} ${len}" transform="rotate(-90 64 64)"/></svg>`);
}
await draw(ply + 'core.png', 260, 260, '<svg width="260" height="260" viewBox="0 0 128 128"><circle cx="64" cy="64" r="15.55" fill="#ecedf2"/></svg>');
for (let i = 0; i < worlds.length; i++) await draw(`${ply}dot${i}.png`, 14, 14, `<div style="width:14px;height:14px;border-radius:50%;background:${worlds[i]}"></div>`);
await draw(ply + 'entry.png', 420, 48, '<div style="width:420px;height:48px;border-radius:12px;background:#07080b;border:1px solid #2a2c33"></div>');
await draw(ply + 'bullet.png', 10, 10, '<div style="width:10px;height:10px;border-radius:50%;background:#ecedf2"></div>');

// Boot menu (GRUB), like the preview's "Choose your system." (#s-boot in os.css).
// GRUB cannot draw two lines or two fonts in one row, so each row's circle, title and
// subtitle are one picture (the row's icon); the row's own text is see-through.
const grub = 'usr/share/grub/themes/dotos/';
for (const f of fs.readdirSync(path.join(inc, grub, 'icons'))) fs.unlinkSync(path.join(inc, grub, 'icons', f));
const dm = w => `@font-face{font-family:DM;font-weight:${w};src:url(data:font/ttf;base64,${fs.readFileSync(path.join(inc, 'usr/share/fonts/truetype/dm-sans/DMSans-' + { 400: 'Regular', 700: 'Bold' }[w] + '.ttf')).toString('base64')})}`;
const fonts = `<style>${dm(400)}${dm(700)}body{font-family:DM;color:#ecedf2}</style>`;
const ICONS = (await import(path.join(root, 'tools/icons.mjs'))).default;
const line = (n, c, size = 24) => `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="${c}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${ICONS[n].replace(/currentColor/g, c)}</svg>`;
await draw(grub + 'background.png', 1920, 1080, '<div style="position:absolute;inset:0;background:radial-gradient(60% 50% at 50% 112%,#2a2d38,#0a0b0f)"></div>', false);
await draw(grub + 'head.png', 640, 132, `${fonts}<div style="display:flex;flex-direction:column;align-items:center"><img src="${logo}" style="width:72px;height:72px;object-fit:contain;margin-bottom:14px"><h1 style="font-size:42px;font-weight:700;letter-spacing:-.03em;line-height:46px;white-space:nowrap">Choose your system<i style="color:#6d7284;font-style:normal">.</i></h1></div>`);
const rows = {
  dotos: ['Dotos', 'Start normally', `<img src="${logo}" style="width:26px;height:26px;object-fit:contain;margin-top:2px">`],
  windows: ['Windows', 'Your other system', line('windows', '#2f93d6')],
  os: ['Other system', 'Another system on this computer', line('cpu', '#9a9fb0')],
  more: ['Dotos, more options', 'Safe graphics and recovery', line('sliders', '#8b4af0')],
  safe: ['Dotos, safe graphics', 'If the screen stays black', line('monitor', '#19c0e6')],
  recovery: ['Dotos, recovery', 'Repair the system', line('shield', '#ff5b37')],
  back: ['Back', 'All systems', line('left', '#ecedf2')],
  setup: ['Computer setup', 'UEFI firmware settings', line('cpu', '#f2b01e')],
};
for (const [k, [t, sub, ic]] of Object.entries(rows))
  await draw(`${grub}icons/${k}.png`, 480, 64, `${fonts}<div style="display:flex;align-items:center;gap:14px;height:64px;padding-left:10px"><span style="width:44px;height:44px;border-radius:50%;background:#171a22;display:grid;place-items:center;flex:none">${ic}</span><div style="line-height:1.3"><b style="display:block;font-size:17px">${t}</b><small style="font-size:14px;color:#9a9fb0">${sub}</small></div></div>`);
// The selected row: left, middle and right slices only, exactly one row high, so GRUB never stretches the
// corners or the dot and never shifts the rows (n/s slices make the row grow). The right slice carries the dot.
for (const f of fs.readdirSync(path.join(inc, grub))) if (/^select_/.test(f)) fs.unlinkSync(path.join(inc, grub, f));
{
  const H = 64, L = 14, R = 34, W = L + 20 + R;
  const box = `<div style="width:${W}px;height:${H}px;border-radius:14px;background:#111319;border:1px solid #ecedf229;position:relative"><i style="position:absolute;right:18px;top:${H / 2 - 3.5}px;width:7px;height:7px;border-radius:50%;background:#ecedf2"></i></div>`;
  for (const [k, x, w] of [['w', 0, L], ['c', L, 20], ['e', W - R, R]]) await draw(`${grub}select_${k}.png`, w, H, `<div style="position:absolute;left:${-x}px;top:0">${box}</div>`);
}
// The timer: a 3 px line with the hint under it, as pictures (with Secure Boot GRUB cannot load fonts,
// and a progress bar without pictures is at least 28 px thick). The hint goes away with the timer.
const track = c => `<div style="height:3px;border-radius:3px;background:${c}"></div>`;
await draw(grub + 'track_c.png', 560, 48, `${fonts}${track('#171a22')}<p style="margin-top:13px;text-align:center;font-size:14px;line-height:20px;color:#9a9fb0">Dotos starts when the line fills up. Press an arrow key to stop the timer.</p>`);
await draw(grub + 'fill_c.png', 560, 48, track('#ecedf2'));

// Installer (Calamares) pictures
const cal = 'etc/calamares/branding/dotos/';
await draw(cal + 'logo.png', 256, 256, `<img src="${logo}" style="width:220px;margin:18px">`);
await draw(cal + 'welcome.png', 640, 200, `${fonts}<div style="display:flex;flex-direction:column;align-items:center;padding-top:10px"><img src="${logo}" style="width:84px;height:84px;object-fit:contain;margin-bottom:16px"><h1 style="font-size:44px;font-weight:700;letter-spacing:-.03em;line-height:50px;white-space:nowrap">Welcome to Dotos<i style="color:#6d7284;font-style:normal">.</i></h1></div>`);
await browser.close();
