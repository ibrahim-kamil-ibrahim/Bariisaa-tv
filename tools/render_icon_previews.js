#!/usr/bin/env node
/**
 * Render contact sheets for the generated Bariisaa icon set.
 *
 *   node tools/render_icon_previews.js
 *
 * Requires the backend's `sharp` install (already used by the upload service).
 * Outputs docs/assets/icons-mono.png and docs/assets/icons-kids.png.
 */
const fs = require('fs');
const path = require('path');

const root = path.resolve(__dirname, '..');
const sharp = require(path.join(root, 'backend', 'node_modules', 'sharp'));
const manifest = JSON.parse(
  fs.readFileSync(path.join(root, 'tools', 'icon_manifest.json'), 'utf8')
);

const names = Object.keys(manifest).sort();
const COLS = 7;
const CELL_W = 190;
const CELL_H = 116;
const MARGIN = 28;
const HEADER = 84;
const rows = Math.ceil(names.length / COLS);
const width = MARGIN * 2 + COLS * CELL_W;
const height = MARGIN * 2 + HEADER + rows * CELL_H;

function esc(s) {
  return s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
}

function inner(svg, tint) {
  let body = svg
    .replace(/^<\?xml[^>]*>\s*/i, '')
    .replace(/^<svg[^>]*>/i, '')
    .replace(/<\/svg>\s*$/i, '');
  if (tint) body = body.replace(/currentColor/g, tint);
  return body;
}

function sheet(style, title, subtitle, tint) {
  const parts = [
    `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" viewBox="0 0 ${width} ${height}">`,
    `<rect width="100%" height="100%" fill="#FFFDF7"/>`,
    `<text x="${MARGIN}" y="${MARGIN + 24}" font-family="Arial, sans-serif" font-size="26" font-weight="700" fill="#12233F">${esc(title)}</text>`,
    `<text x="${MARGIN}" y="${MARGIN + 46}" font-family="Arial, sans-serif" font-size="13" fill="#5B6B82">${esc(subtitle)}</text>`,
  ];

  names.forEach((name, i) => {
    const row = Math.floor(i / COLS);
    const col = i % COLS;
    const x = MARGIN + col * CELL_W;
    const y = MARGIN + HEADER + row * CELL_H;
    const svgPath = path.join(root, 'mobile', manifest[name][style]);
    const svg = fs.readFileSync(svgPath, 'utf8');
    parts.push(
      `<rect x="${x + 4}" y="${y + 4}" width="${CELL_W - 8}" height="${CELL_H - 8}" rx="14" fill="#FFFFFF" stroke="#E8EDF3"/>`,
      `<svg x="${x + (CELL_W - 72) / 2}" y="${y + 14}" width="72" height="72" viewBox="0 0 24 24">${inner(svg, tint)}</svg>`,
      `<text x="${x + CELL_W / 2}" y="${y + 101}" font-family="Arial, sans-serif" font-size="9" fill="#5B6B82" text-anchor="middle">${esc(name)}</text>`
    );
  });

  parts.push('</svg>');
  return parts.join('\n');
}

async function render(style, title, subtitle, tint, out) {
  const svg = sheet(style, title, subtitle, tint);
  await sharp(Buffer.from(svg), { density: 144 })
    .png({ compressionLevel: 9 })
    .toFile(path.join(root, 'docs', 'assets', out));
  console.log(`${out}: ${width}x${height}, ${names.length} icons`);
}

(async () => {
  await render(
    'mono',
    'Bariisaa TV - Mono icon set',
    `${names.length} icon names (138 unique files), currentColor tintable, generated from Material glyph outlines`,
    '#12233F',
    'icons-mono.png'
  );
  await render(
    'kids',
    'Bariisaa TV - Kids sticker set',
    `${names.length} icon names (138 unique files) in the brand palette`,
    null,
    'icons-kids.png'
  );
})();
