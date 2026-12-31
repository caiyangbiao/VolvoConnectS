// Lysview - draws the line icons and the car (car.svg) with Chromium: node art/draw.js <folder for car.png>. Needs Playwright.
// build.py takes the icons from art/icons; art/car.py makes the page's pictures from car.png.
const { chromium } = require('playwright'), fs = require('fs'), path = require('path')
const icons = {
  turn: '<path d="M14 43V25q0-6 6-6h16M28 10l9 9-9 9"/>',
  phone: '<rect x="13" y="4" width="22" height="40" rx="5"/><path d="M21 38h6"/>',
  web: '<circle cx="24" cy="24" r="19"/><ellipse cx="24" cy="24" rx="8" ry="19"/><path d="M5 24h38"/>',
  news: '<path d="M6 9h30v27a4 4 0 0 0 4 4H10a4 4 0 0 1-4-4zM36 17h7v19a4 4 0 0 1-4 4"/><path d="M12 16h9v8h-9zM26 16h5M26 24h5M12 32h19"/>',
  wiki: '<path d="M4 12h9M8 12l10 26 7-18M20 12h9M25 12l9 26 9-26M38 12h7"/>',
  game: '<rect x="6" y="6" width="9" height="9" rx="2"/><rect x="19" y="6" width="9" height="9" rx="2" fill="#fff"/><rect x="33" y="6" width="9" height="9" rx="2"/><rect x="6" y="19" width="9" height="9" rx="2" fill="#fff"/><rect x="19" y="19" width="9" height="9" rx="2"/><rect x="33" y="19" width="9" height="9" rx="2" fill="#fff"/><rect x="6" y="33" width="9" height="9" rx="2"/><rect x="19" y="33" width="9" height="9" rx="2" fill="#fff"/><rect x="33" y="33" width="9" height="9" rx="2"/>',
  setup: '<path d="M5 14h22M37 14h6M5 34h6M21 34h22"/><circle cx="32" cy="14" r="5"/><circle cx="16" cy="34" r="5"/>',
  back: '<path d="M29 9 14 24l15 15"/>',
  forward: '<path d="M19 9l15 15-15 15"/>',
  up: '<path d="M9 29l15-15 15 15"/>',
  down: '<path d="M9 19l15 15 15-15"/>',
  home: '<path d="M7 22 24 7l17 15v18a2 2 0 0 1-2 2H9a2 2 0 0 1-2-2zM19 42V28h10v14"/>',
  sites: '<path d="M17 12h25M17 24h25M17 36h25M7 12h.1M7 24h.1M7 36h.1"/>',
  search: '<circle cx="21" cy="21" r="14"/><path d="M31 31l11 11"/>',
  stop: '<path d="M11 11l26 26M37 11 11 37"/>',
  pump: '<path d="M9 42V11a4 4 0 0 1 4-4h12a4 4 0 0 1 4 4v31M5 42h28M14 13h10v9H14z"/><path d="M29 27h3a3 3 0 0 1 3 3v5a3.500 3.500 0 0 0 7 0V19l-7-7"/>',
  reload: '<path d="M40 24a16 16 0 1 1-5-11.500M36 5v9h-9"/>',
}
const sky = {
  sun: '<circle cx="24" cy="24" r="8.500"/><path d="M24 5v5M24 38v5M5 24h5M38 24h5M10.600 10.600l3.500 3.500M33.900 33.900l3.500 3.500M10.600 37.400l3.500-3.500M33.900 14.100l3.500-3.500"/>',
  moon: '<path d="M39 29A17 17 0 1 1 20 8a14 14 0 0 0 19 21z"/>',
  partly: '<path d="M17 40h18a7 7 0 0 0 1-14 11 11 0 0 0-21-1 7.500 7.500 0 0 0 2 15z"/><path d="M10 25a8 8 0 1 1 13-9M17 4v3M5 9l2.300 2.300M2 20h3M29 9l-2.300 2.300"/>',
  cloud: '<path d="M15 35h19a8 8 0 0 0 1-16 12 12 0 0 0-23-1 8.500 8.500 0 0 0 3 17z"/>',
  rain: '<path d="M15 28h19a7 7 0 0 0 1-14 12 12 0 0 0-23-1 7.500 7.500 0 0 0 3 15z"/><path d="M15 34l-3 7M25 34l-3 7M35 34l-3 7"/>',
  snow: '<path d="M15 28h19a7 7 0 0 0 1-14 12 12 0 0 0-23-1 7.500 7.500 0 0 0 3 15z"/><path d="M14 35h.1M24 35h.1M34 35h.1M19 42h.1M29 42h.1" stroke-width="3.500"/>',
  fog: '<path d="M15 28h19a7 7 0 0 0 1-14 12 12 0 0 0-23-1 7.500 7.500 0 0 0 3 15z"/><path d="M8 35h32M13 42h22"/>',
  storm: '<path d="M15 28h19a7 7 0 0 0 1-14 12 12 0 0 0-23-1 7.500 7.500 0 0 0 3 15z"/><path d="M26 31l-6 7h8l-6 7"/>',
}
;(async () => {
  const browser = await chromium.launch(), page = await browser.newPage({ viewport: { width: 2200, height: 1560 } })
  const draw = async (svg, to) => { await page.setContent('<body style="margin:0;background:transparent">' + svg); await page.screenshot({ path: to, omitBackground: true }) }
  if (process.argv[2]) await draw(fs.readFileSync(path.join(__dirname, 'car.svg'), 'utf8'), path.join(process.argv[2], 'car.png'))
  await page.setViewportSize({ width: 56, height: 56 })
  for (const name in icons) await draw(`<svg style="display:block" width="56" height="56" viewBox="0 0 48 48" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${icons[name]}</svg>`, path.join(__dirname, 'icons', name + '.png'))
  for (const [size, end] of [[56, ''], [128, '-big']]) {      // the weather's also large
    await page.setViewportSize({ width: size, height: size })
    for (const name in sky) await draw(`<svg style="display:block" width="${size}" height="${size}" viewBox="0 0 48 48" fill="none" stroke="#fff" stroke-width="${end ? 1.500 : 2}" stroke-linecap="round" stroke-linejoin="round">${sky[name]}</svg>`, path.join(__dirname, 'icons', name + end + '.png'))
  }
  await browser.close()
})()
