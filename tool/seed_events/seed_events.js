// Seeds the Firestore `events` collection from a JSON file.
//
// Usage (from this folder):
//   npm install
//   node seed_events.js events.json --dry-run          # validate only, no Firebase
//   node seed_events.js events.json --key service-account.json
//
// The service-account key gives FULL admin access to the project.
// Never commit it (it is git-ignored here) and delete the key in the
// Firebase console after seeding.
//
// Each event is written with set() (overwrite) to events/{slug of name},
// so running the script again updates the same documents. Renaming an
// event creates a new document; delete the old one in the console.
'use strict';

const fs = require('fs');
const path = require('path');

const STATE_CODES = new Set([
  'JHR', 'KDH', 'KTN', 'KUL', 'LBN', 'MLK', 'NSN', 'PHG',
  'PNG', 'PRK', 'PLS', 'PJY', 'SBH', 'SWK', 'SGR', 'TRG',
]);
const STATUSES = new Set(['open', 'closed', 'cancelled']);
const REQUIRED_TEXT = [
  'name', 'description', 'date', 'stateCode', 'city', 'venue',
  'organiserName', 'officialUrl', 'status',
];

function isDateKey(s) {
  if (typeof s !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(s)) return false;
  const [y, m, d] = s.split('-').map(Number);
  const dt = new Date(Date.UTC(y, m - 1, d));
  return dt.getUTCFullYear() === y && dt.getUTCMonth() === m - 1 && dt.getUTCDate() === d;
}

function isHttpsUrl(s) {
  try {
    return new URL(s).protocol === 'https:';
  } catch (_) {
    return false;
  }
}

function slug(name) {
  return name.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, '');
}

function todayInMalaysia() {
  const my = new Date(Date.now() + 8 * 3600 * 1000);
  return my.toISOString().slice(0, 10);
}

/** Returns { docs: [{id, data}], errors: [], warnings: [] }. */
function validate(events) {
  const errors = [];
  const warnings = [];
  const docs = [];
  const ids = new Set();
  const today = todayInMalaysia();

  if (!Array.isArray(events)) {
    return { docs, errors: ['Top level must be a JSON array'], warnings };
  }

  events.forEach((e, i) => {
    const where = `#${i + 1} ${e && e.name ? `"${e.name}"` : ''}`;
    const err = (msg) => errors.push(`${where}: ${msg}`);
    const warn = (msg) => warnings.push(`${where}: ${msg}`);

    for (const k of REQUIRED_TEXT) {
      if (typeof e[k] !== 'string' || e[k].trim() === '') err(`missing or empty "${k}"`);
    }
    if (!isDateKey(e.date)) err(`"date" must be yyyy-MM-dd, got ${JSON.stringify(e.date)}`);
    if (!STATE_CODES.has(e.stateCode)) err(`unknown stateCode ${JSON.stringify(e.stateCode)}`);
    if (!STATUSES.has(e.status)) err(`status must be open/closed/cancelled, got ${JSON.stringify(e.status)}`);
    if (e.officialUrl && !isHttpsUrl(e.officialUrl)) err('officialUrl must be an https URL');
    if (e.imageUrl != null && !isHttpsUrl(e.imageUrl)) err('imageUrl must be an https URL');

    const dl = e.registrationDeadline;
    if (dl !== undefined && dl !== null) {
      if (!isDateKey(dl)) err(`"registrationDeadline" must be yyyy-MM-dd, got ${JSON.stringify(dl)}`);
      else if (isDateKey(e.date) && dl > e.date) err('registrationDeadline is after the race date');
      else if (dl < today && e.status === 'open') {
        warn(`deadline ${dl} has passed; the app will show "Registration closed"`);
      }
    }

    if (!Array.isArray(e.categories) || e.categories.length === 0) {
      err('"categories" must be a non-empty array');
    } else {
      e.categories.forEach((c, j) => {
        if (!c || typeof c.name !== 'string' || !c.name.trim()) err(`category ${j + 1}: missing name`);
        const d = c ? c.distanceKm : undefined;
        if (!(d === null || (typeof d === 'number' && d > 0 && d < 1000))) {
          err(`category ${j + 1}: distanceKm must be a positive number or null, got ${JSON.stringify(d)}`);
        }
        if (c && c.registrationUrl != null && !isHttpsUrl(c.registrationUrl)) {
          err(`category ${j + 1}: registrationUrl must be an https URL`);
        }
      });
    }

    const isPast = isDateKey(e.date) && e.date < today;
    const isTest = typeof e.name === 'string' && e.name.startsWith('[TEST]');
    if (isPast && !isTest) warn('race date is in the past; add the [TEST] prefix or remove it');

    const id = typeof e.name === 'string' ? slug(e.name) : '';
    if (!id) err('cannot build a document id from the name');
    else if (ids.has(id)) err(`duplicate document id "${id}"`);
    ids.add(id);

    const data = {
      name: (e.name || '').trim(),
      description: (e.description || '').trim(),
      date: e.date,
      stateCode: e.stateCode,
      city: (e.city || '').trim(),
      venue: (e.venue || '').trim(),
      organiserName: (e.organiserName || '').trim(),
      officialUrl: (e.officialUrl || '').trim(),
      status: e.status,
      categories: (e.categories || []).map((c) => ({
        name: (c.name || '').trim(),
        distanceKm: c.distanceKm === undefined ? null : c.distanceKm,
        registrationUrl: c.registrationUrl ? c.registrationUrl.trim() : null,
      })),
    };
    if (isDateKey(dl)) data.registrationDeadline = dl;
    if (e.imageUrl) data.imageUrl = e.imageUrl.trim();
    docs.push({ id, data });

    const known = new Set([...REQUIRED_TEXT, 'registrationDeadline', 'categories', 'imageUrl']);
    for (const k of Object.keys(e)) if (!known.has(k)) warn(`unknown field "${k}" will be ignored`);
  });

  return { docs, errors, warnings };
}

async function main() {
  const args = process.argv.slice(2);
  const file = args.find((a) => !a.startsWith('--'));
  const dryRun = args.includes('--dry-run');
  const keyIdx = args.indexOf('--key');
  const keyPath = keyIdx >= 0 ? args[keyIdx + 1] : null;

  if (!file) {
    console.error('Usage: node seed_events.js <events.json> [--dry-run] [--key service-account.json]');
    process.exit(2);
  }

  let events;
  try {
    events = JSON.parse(fs.readFileSync(file, 'utf8'));
  } catch (e) {
    console.error(`Cannot read ${file} as JSON: ${e.message}`);
    process.exit(1);
  }

  const { docs, errors, warnings } = validate(events);
  for (const w of warnings) console.log(`WARN  ${w}`);
  for (const e of errors) console.log(`ERROR ${e}`);
  console.log(`\n${docs.length} events, ${errors.length} errors, ${warnings.length} warnings.`);
  if (errors.length) {
    console.log('Nothing was written. Fix the errors first.');
    process.exit(1);
  }
  for (const d of docs) console.log(`  events/${d.id}`);

  if (dryRun) {
    console.log('\nDry run: nothing was written.');
    return;
  }
  if (!keyPath) {
    console.error('\nPass --key <service-account.json> to write, or --dry-run to only validate.');
    process.exit(2);
  }

  const { initializeApp, cert } = require('firebase-admin/app');
  const { getFirestore, FieldValue } = require('firebase-admin/firestore');
  const serviceAccount = JSON.parse(fs.readFileSync(path.resolve(keyPath), 'utf8'));
  initializeApp({ credential: cert(serviceAccount) });
  const db = getFirestore();

  const batch = db.batch();
  for (const d of docs) {
    batch.set(db.collection('events').doc(d.id), {
      ...d.data,
      updatedAt: FieldValue.serverTimestamp(),
    });
  }
  await batch.commit();
  console.log(`\nWrote ${docs.length} documents to project "${serviceAccount.project_id}".`);
}

if (require.main === module) {
  main().catch((e) => {
    console.error(e);
    process.exit(1);
  });
}

module.exports = { validate, slug, isDateKey };
