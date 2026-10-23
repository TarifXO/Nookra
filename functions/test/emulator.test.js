import test, { before, after } from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { initializeTestEnvironment, assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { initializeApp, deleteApp } from 'firebase/app';
import { getAuth, connectAuthEmulator, signInAnonymously, getIdToken } from 'firebase/auth';
import { getFunctions, connectFunctionsEmulator, httpsCallable } from 'firebase/functions';
import { doc, setDoc, getDoc, collection, query, where, getDocs } from 'firebase/firestore';
import { ref, uploadBytes } from 'firebase/storage';
import { initializeApp as initializeAdmin, deleteApp as deleteAdmin } from 'firebase-admin/app';
import { getAuth as getAdminAuth } from 'firebase-admin/auth';

const projectId = 'demo-nookra';
let env, client, auth, functions, adminApp;
const baseProduct = {
  nameAr: 'كرسي آرك', nameEn: 'Arc chair', active: true, stock: 4, priceMinor: 100000,
  category: 'seating', kind: 'chair', colorValue: 0xFFB97550,
  descriptionAr: 'كرسي مريح', descriptionEn: 'A comfortable chair', imageUrl: '',
};
const payload = (id, quantity = 1) => ({
  requestId: id, items: [{ productId: 'arc-chair', quantity, priceMinor: 1 }],
  address: { name: 'Test Buyer', phone: '+201001234567', city: 'Cairo', street: '12 Garden Street' },
  coupon: '',
});
before(async () => {
  if (!process.env.FIRESTORE_EMULATOR_HOST) {
    throw new Error('Run this suite through firebase emulators:exec --project demo-nookra.');
  }
  env = await initializeTestEnvironment({ projectId, firestore: {
    rules: await readFile(new URL('../../firestore.rules', import.meta.url), 'utf8'),
  }, storage: {host:'127.0.0.1',port:9199,
    rules:await readFile(new URL('../../storage.rules',import.meta.url),'utf8') } });
  adminApp = initializeAdmin({ projectId }, 'nookra-test-admin');
  client = initializeApp({ projectId, apiKey: 'demo-key', appId: 'demo-app' }, 'nookra-test');
  auth = getAuth(client);
  connectAuthEmulator(auth, 'http://127.0.0.1:9099', { disableWarnings: true });
  functions = getFunctions(client, 'europe-west1');
  connectFunctionsEmulator(functions, '127.0.0.1', 5001);
  await signInAnonymously(auth);
  await env.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'products/arc-chair'), baseProduct);
    await setDoc(doc(context.firestore(), 'products/hidden'), { ...baseProduct, active: false });
  });
});
after(async () => {
  if (client) { await deleteApp(client); }
  if (adminApp) { await deleteAdmin(adminApp); }
  if (env) { await env.cleanup(); }
});
test('public catalog is readable, hidden products and all direct writes are denied', async () => {
  const db = env.unauthenticatedContext().firestore();
  await assertSucceeds(getDoc(doc(db, 'products/arc-chair')));
  await assertFails(getDoc(doc(db, 'products/hidden')));
  await assertSucceeds(getDocs(query(collection(db, 'products'), where('active', '==', true))));
  await assertFails(setDoc(doc(db, 'products/injected'), baseProduct));
  await assertFails(setDoc(doc(db, 'orders/injected'), { totalMinor: 1 }));
});
test('checkout ignores client prices and is idempotent', async () => {
  const call = httpsCallable(functions, 'placeOrder');
  const input = payload('idempotent-1234567890');
  const first = (await call(input)).data;
  const second = (await call(input)).data;
  assert.equal(first.id, second.id);
  assert.equal(first.totalMinor, 106500);
  const db = env.authenticatedContext(auth.currentUser.uid).firestore();
  await assertSucceeds(getDoc(doc(db, 'orders/' + first.id)));
  await assertFails(getDoc(doc(env.authenticatedContext('other-user').firestore(), 'orders/' + first.id)));
  const stock = await getDoc(doc(db, 'products/arc-chair'));
  assert.equal(stock.data().stock, 3);
  await assert.rejects(() => call({ ...input, coupon: 'WELCOME10' }));
});
test('concurrent orders cannot oversell or partially write', async () => {
  const call = httpsCallable(functions, 'placeOrder');
  const results = await Promise.allSettled([
    call(payload('concurrent-1234567890-a', 3)),
    call(payload('concurrent-1234567890-b', 3)),
  ]);
  assert.equal(results.filter((r) => r.status === 'fulfilled').length, 1);
  const stock = await getDoc(doc(env.unauthenticatedContext().firestore(), 'products/arc-chair'));
  assert.equal(stock.data().stock, 0);
});
test('customer cannot mutate catalog; admin can cancel once and restore stock once', async () => {
  const save = httpsCallable(functions, 'saveProduct');
  await assert.rejects(() => save({ id: 'arc-chair', ...baseProduct }));
  await getAdminAuth(adminApp).setCustomUserClaims(auth.currentUser.uid, { admin: true });
  await getIdToken(auth.currentUser, true);
  await save({ id: 'arc-chair', ...baseProduct });
  const order = (await httpsCallable(functions, 'placeOrder')(
    payload('cancel-once-1234567890', 2))).data;
  const cancel = httpsCallable(functions, 'updateOrderStatus');
  await cancel({ id: order.id, status: 'cancelled' });
  await cancel({ id: order.id, status: 'cancelled' });
  await assert.rejects(() => cancel({ id: order.id, status: 'confirmed' }));
  const stock = await getDoc(doc(env.unauthenticatedContext().firestore(), 'products/arc-chair'));
  assert.equal(stock.data().stock, 4);
});

test('Storage accepts merchant image uploads and rejects customer or non-image uploads', async () => {
  const bytes = new Uint8Array([137,80,78,71]);
  const customer = env.authenticatedContext('image-customer').storage();
  const merchant = env.authenticatedContext('image-merchant', {admin:true}).storage();
  await assertFails(uploadBytes(ref(customer,'products/blocked.png'),bytes,{contentType:'image/png'}));
  await assertFails(uploadBytes(ref(merchant,'products/blocked.txt'),bytes,{contentType:'text/plain'}));
  await assertSucceeds(uploadBytes(ref(merchant,'products/allowed.png'),bytes,{contentType:'image/png'}));
});
test('account deletion removes Auth and redacts fulfillment data from retained orders', async () => {
  const uid=auth.currentUser.uid;
  let refs=[];
  await env.withSecurityRulesDisabled(async (context) => {
    const result=await getDocs(query(collection(context.firestore(),'orders'),where('userId','==',uid)));
    refs=result.docs.map(doc=>doc.id);
  });
  assert.ok(refs.length>0);
  await httpsCallable(functions,'deleteAccount')({});
  await assert.rejects(()=>getAdminAuth(adminApp).getUser(uid));
  await env.withSecurityRulesDisabled(async (context)=>{
    for(const id of refs){
      const order=await getDoc(doc(context.firestore(),'orders/'+id));
      assert.equal(order.data().userId,'deleted');
      assert.equal(order.data().address.phone,'');
      assert.equal(order.data().address.street,'');
    }
  });
});
