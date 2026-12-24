// tools/split_hadith.js
// Splits the bundled hadith corpus into small pages for the website, so a
// book opens after fetching ~50 hadiths instead of the whole collection.
//   node tools/split_hadith.js <out-dir>     (default: build/web/hadith)
// Output: <out>/<book>/meta.json {count, pageSize}, <out>/<book>/<page>.json
// with [{n, a, e}] (number, cleaned Arabic, English). Same Arabic clean-up as
// AhadeesData.cleanHadithArabic in the app.
const fs = require('fs');
const path = require('path');

const PAGE = 50;
const books = ['bukhari', 'muslim', 'tirmidhi', 'abudawud', 'nasai', 'ibnmajah'];
const out = process.argv[2] || path.join('build', 'web', 'hadith');

function cleanArabic(t) {
  return (t || '')
    // Quoted ayahs: {...} -> ﴿...﴾, ayahs inside separated by ۝ not *.
    .replace(/\{\s*\u200f?/g, '﴿')
    .replace(/\u200f?\s*\}/g, '﴾')
    .replace(/\s*\*+\s*/g, ' ۝ ')
    .replace(/[ \t]{2,}/g, ' ')
    .trim();
}

for (const b of books) {
  const read = (l) =>
    JSON.parse(fs.readFileSync(path.join('assets', 'corpus', `hadith_${l}_${b}.json`), 'utf8')).hadiths;
  const eng = read('eng');
  const ara = new Map(read('ara').map((h) => [String(h.hadithnumber), h.text]));
  const rows = eng.map((h) => ({
    n: String(h.hadithnumber),
    a: cleanArabic(ara.get(String(h.hadithnumber))),
    e: (h.text || '').trim(),
  }));
  const dir = path.join(out, b);
  fs.mkdirSync(dir, { recursive: true });
  fs.writeFileSync(path.join(dir, 'meta.json'), JSON.stringify({ count: rows.length, pageSize: PAGE }));
  for (let p = 0; p * PAGE < rows.length; p++) {
    fs.writeFileSync(path.join(dir, `${p}.json`), JSON.stringify(rows.slice(p * PAGE, (p + 1) * PAGE)));
  }
  console.log(`${b}: ${rows.length} hadiths, ${Math.ceil(rows.length / PAGE)} pages`);
}
