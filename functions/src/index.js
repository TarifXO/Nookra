import { createHash } from 'node:crypto';
import { initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { FieldValue, Timestamp, getFirestore } from 'firebase-admin/firestore';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import {
  CommerceError, normalizeCheckout, calculateOrder,
  normalizeProduct, assertTransition, text,
} from './commerce.js';

initializeApp();
const db = getFirestore();
const options = {
  region: 'europe-west1', maxInstances: 10,
  enforceAppCheck: process.env.FUNCTIONS_EMULATOR !== 'true',
};
function uid(request) {
  if (!request.auth) { throw new HttpsError('unauthenticated', 'Sign in to continue.'); }
  return request.auth.uid;
}
function admin(request) {
  uid(request);
  if (request.auth.token.admin !== true) { throw new HttpsError('permission-denied', 'Merchant access required.'); }
}
function serialize(id, data) {
  return { ...data, id, createdAt: data.createdAt.toDate().toISOString() };
}
function callable(handler) {
  return onCall(options, async (request) => {
    try { return await handler(request); }
    catch (error) {
      if (error instanceof HttpsError) { throw error; }
      if (error instanceof CommerceError) { throw new HttpsError(error.code, error.message); }
      console.error('Nookra operation failed', error.code || error.name);
      throw new HttpsError('internal', 'The operation could not be completed. Please retry.');
    }
  });
}
export const placeOrder = callable(async (request) => {
  const userId = uid(request);
  const input = normalizeCheckout(request.data);
  const digest = createHash('sha256').update(userId + '/' + input.requestId).digest('hex');
  const orderId = 'NK-' + digest.substring(0, 24);
  const fingerprint = createHash('sha256').update(JSON.stringify(input)).digest('hex');
  const ref = db.collection('orders').doc(orderId);
  const rateRef = db.doc('users/' + userId + '/private/checkout');
  const refs = input.items.map((item) => db.collection('products').doc(item.productId));
  return db.runTransaction(async (transaction) => {
    const previous = await transaction.get(ref);
    if (previous.exists) {
      if (previous.data().fingerprint !== fingerprint) {
        throw new HttpsError('failed-precondition', 'This request id was used for a different bag.');
      }
      return serialize(orderId, previous.data());
    }
    // All reads precede writes; stock and order creation commit atomically.
    const [rate, ...snapshots] = await transaction.getAll(rateRef, ...refs);
    const now = Timestamp.now();
    const rateData = rate.data();
    const sameHour = rateData?.windowStart?.toMillis() > now.toMillis() - 3600000;
    const count = sameHour ? (rateData.count || 0) : 0;
    if (count >= 20) { throw new HttpsError('resource-exhausted', 'Order limit reached. Try again later.'); }
    const products = new Map(snapshots.map((snapshot) => [snapshot.id, snapshot.data()]));
    const totals = calculateOrder(input.items, products, input.coupon);
    const data = {
      ...totals, userId, address: input.address, status: 'placed',
      coupon: input.coupon, fingerprint, createdAt: now, updatedAt: now,
    };
    for (let i = 0; i < refs.length; i++) {
      transaction.update(refs[i], {
        stock: products.get(input.items[i].productId).stock - input.items[i].quantity,
        updatedAt: now,
      });
    }
    transaction.create(ref, data);
    transaction.set(rateRef, {
      count: count + 1, windowStart: sameHour ? rateData.windowStart : now,
    });
    return serialize(orderId, data);
  });
});
export const saveProduct = callable(async (request) => {
  admin(request);
  const { id, ...data } = normalizeProduct(request.data);
  await db.collection('products').doc(id).set({ ...data, updatedAt: FieldValue.serverTimestamp() });
  return { id };
});
export const updateOrderStatus = callable(async (request) => {
  admin(request);
  const id = text(request.data?.id, 'id', 1, 100);
  if (!/^NK-[a-zA-Z0-9-]+$/.test(id)) { throw new HttpsError('invalid-argument', 'Invalid order id.'); }
  const status = text(request.data?.status, 'status', 1, 20);
  const ref = db.collection('orders').doc(id);
  await db.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(ref);
    if (!snapshot.exists) { throw new HttpsError('not-found', 'Order not found.'); }
    const order = snapshot.data();
    assertTransition(order.status, status);
    if (order.status === status) { return; }
    if (status === 'cancelled') {
      const refs = order.items.map((item) => db.collection('products').doc(item.productId));
      const products = await transaction.getAll(...refs);
      for (let i = 0; i < products.length; i++) {
        if (products[i].exists) {
          transaction.update(refs[i], { stock: FieldValue.increment(order.items[i].quantity) });
        }
      }
    }
    transaction.update(ref, { status, updatedAt: FieldValue.serverTimestamp() });
  });
  return { id, status };
});
export const deleteAccount = callable(async (request) => {
  const userId = uid(request);
  if (Date.now() / 1000 - Number(request.auth.token.auth_time) > 300) {
    throw new HttpsError('failed-precondition', 'Sign in again before deleting your account.');
  }
  // Redact fulfillment PII while retaining anonymized order totals and item history.
  for (;;) {
    const orders = await db.collection('orders').where('userId', '==', userId).limit(400).get();
    if (orders.empty) { break; }
    const batch = db.batch();
    for (const order of orders.docs) {
      batch.update(order.ref, {
        userId: 'deleted', address: { name: '', phone: '', city: '', street: '' },
        fingerprint: FieldValue.delete(), accountDeleted: true,
      });
    }
    await batch.commit();
  }
  await db.recursiveDelete(db.collection('users').doc(userId));
  await getAuth().deleteUser(userId);
  return { deleted: true };
});
