import test from 'node:test';
import assert from 'node:assert/strict';
import { normalizeCheckout, calculateOrder, normalizeProduct, assertTransition } from '../src/commerce.js';
const base = () => ({
  requestId: '1234567890abcdef12345678',
  items: [{ productId: 'arc-chair', quantity: 1 }],
  address: { name: 'Test Customer', phone: '+201001234567', city: 'Cairo', street: '12 Garden Street' },
  coupon: '',
});
const product = (changes = {}) => ({
  id: 'arc-chair', nameAr: 'كرسي آرك', nameEn: 'Arc chair',
  priceMinor: 100001, stock: 5, active: true,
  category: 'seating', kind: 'chair', colorValue: 0xFFB97550,
  descriptionAr: 'كرسي مريح', descriptionEn: 'A comfortable chair',
  ...changes,
});
test('rejects empty bags, invalid IDs, noninteger quantities, and malformed addresses', () => {
  for (const patch of [
    { items: [] }, { items: [{ productId: '../orders', quantity: 1 }] },
    { items: [{ productId: 'arc-chair', quantity: 1.5 }] },
    { items: [{ productId: 'arc-chair', quantity: -1 }] },
    { address: {} }, { requestId: 'x' }, { coupon: 'FREEEVERYTHING' },
  ]) { assert.throws(() => normalizeCheckout({ ...base(), ...patch })); }
});
test('merges duplicate SKUs and prevents quantity limit bypass', () => {
  const input = base();
  input.items.push({ productId: 'arc-chair', quantity: 2 });
  assert.equal(normalizeCheckout(input).items[0].quantity, 3);
  input.items.push({ productId: 'arc-chair', quantity: 20 });
  assert.throws(() => normalizeCheckout(input));
});
test('uses catalog prices and integer money; ignores client supplied totals', () => {
  const input = normalizeCheckout({ ...base(), totalMinor: 1,
    items: [{ productId: 'arc-chair', quantity: 2, priceMinor: 1 }] });
  const quote = calculateOrder(input.items, new Map([['arc-chair', product()]]), 'WELCOME10');
  assert.equal(quote.subtotalMinor, 200002);
  assert.equal(quote.discountMinor, 20000);
  assert.equal(quote.shippingMinor, 0);
  assert.equal(quote.totalMinor, 180002);
});
test('free shipping applies after the discount and at its exact threshold', () => {
  const input = normalizeCheckout(base());
  const quote = (price, coupon = '') => calculateOrder(input.items,
    new Map([['arc-chair', product({ priceMinor: price })]]), coupon);
  assert.equal(quote(150000).shippingMinor, 0);
  assert.equal(quote(149999).shippingMinor, 6500);
  assert.equal(quote(150000, 'WELCOME10').shippingMinor, 6500);
});
test('rejects missing, inactive, or insufficient stock', () => {
  const input = normalizeCheckout(base());
  assert.throws(() => calculateOrder(input.items, new Map()));
  for (const p of [product({ active: false }), product({ stock: 0 }), product({ priceMinor: -1 })]) {
    assert.throws(() => calculateOrder(input.items, new Map([['arc-chair', p]])));
  }
});
test('validates merchant product input and image transport', () => {
  assert.equal(normalizeProduct(product()).stock, 5);
  for (const changes of [{ priceMinor: NaN }, { stock: 1.2 },
    { imageUrl: 'javascript:alert(1)' }, { category: 'unknown' },
    { compareAtMinor: 1 }, { nameAr: '' }]) {
    assert.throws(() => normalizeProduct(product(changes)));
  }
});
test('enforces order progression and terminal states', () => {
  assertTransition('placed', 'confirmed');
  assertTransition('confirmed', 'cancelled');
  assertTransition('shipped', 'delivered');
  assertTransition('cancelled', 'cancelled');
  for (const [from, to] of [['placed', 'delivered'], ['delivered', 'cancelled'],
    ['cancelled', 'confirmed'], ['shipped', 'cancelled']]) {
    assert.throws(() => assertTransition(from, to));
  }
});
