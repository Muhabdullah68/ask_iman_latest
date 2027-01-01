// tools/split_quran.js
// Splits the bundled Quran (assets/corpus/quran_{ara,eng,urd}.json: the
// alquran.cloud quran-uthmani-hafs, en.sahih and ur.ahmedali editions,
// verified identical to the live API on 1 Jan 2027) into one small file per
// surah for the website, so a surah opens from the site's own CDN instead of
// three requests to a third-party API.
//   node tools/split_quran.js <out-dir>     (default: build/web/quran-text)
// Output: <out>/<surah>.json = [{n, a, t, u}] (ayah number, Arabic as in the
// edition, English, Urdu). Text is copied unchanged; the app applies the
// same Arabic clean-up and official KFGQPC text as for API responses.
const fs = require('fs');
const path = require('path');

const out = process.argv[2] || path.join('build', 'web', 'quran-text');
const read = (l) =>
  JSON.parse(fs.readFileSync(path.join('assets', 'corpus', `quran_${l}.json`), 'utf8')).data.surahs;
const ara = read('ara');
const eng = read('eng');
const urd = read('urd');
if (ara.length !== 114 || eng.length !== 114 || urd.length !== 114) {
  throw new Error('expected 114 surahs in every edition');
}
fs.mkdirSync(out, { recursive: true });
let total = 0;
for (let s = 0; s < 114; s++) {
  const a = ara[s].ayahs;
  if (eng[s].ayahs.length !== a.length || urd[s].ayahs.length !== a.length) {
    throw new Error(`ayah count mismatch in surah ${s + 1}`);
  }
  const rows = a.map((ayah, i) => ({
    n: String(ayah.numberInSurah),
    a: ayah.text,
    t: eng[s].ayahs[i].text,
    u: urd[s].ayahs[i].text,
  }));
  total += rows.length;
  fs.writeFileSync(path.join(out, `${s + 1}.json`), JSON.stringify(rows));
}
if (total !== 6236) throw new Error(`expected 6236 ayahs, got ${total}`);
console.log(`quran-text: 114 surahs, ${total} ayahs -> ${out}`);
