import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { readFile } from 'node:fs/promises';

const projectId = process.env.GCLOUD_PROJECT || process.env.GOOGLE_CLOUD_PROJECT || 'demo-nookra';
if (!process.env.FIRESTORE_EMULATOR_HOST && !process.argv.includes('--production')) {
  throw new Error('Set FIRESTORE_EMULATOR_HOST for local seeding, or explicitly pass --production with ADC and GCLOUD_PROJECT.');
}
if (!process.env.FIRESTORE_EMULATOR_HOST && projectId.startsWith('demo-')) {
  throw new Error('Set GCLOUD_PROJECT to your own Firebase project.');
}
initializeApp({ projectId });
const db = getFirestore();
const products = JSON.parse(await readFile(new URL('../../seed/products.json', import.meta.url), 'utf8'));
const batch = db.batch();
for (const { id, ...data } of products) {
  const ref = db.collection('products').doc(id);
  // create() refuses to overwrite live stock or edits on a second run.
  batch.create(ref, data);
}
await batch.commit();
console.log('Created ' + products.length + ' products in ' + projectId + '.');
