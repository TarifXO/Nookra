/** Domain logic is independent of Firebase so price and validation tests are deterministic. */
export class CommerceError extends Error {
  constructor(code, message) { super(message); this.code = code; }
}
const fail = (message) => { throw new CommerceError('invalid-argument', message); };
export function text(value, field, min = 1, max = 300) {
  if (typeof value !== 'string' || value.trim().length < min || value.trim().length > max) {
    fail('Invalid ' + field + '.');
  }
  return value.trim();
}
export function integer(value, field, min = 0, max = 100000000) {
  if (!Number.isSafeInteger(value) || value < min || value > max) { fail('Invalid ' + field + '.'); }
  return value;
}
export function normalizeCheckout(data) {
  if (!data || typeof data !== 'object') { fail('Invalid checkout.'); }
  const requestId = text(data.requestId, 'requestId', 16, 80);
  if (!/^[a-zA-Z0-9-]+$/.test(requestId)) { fail('Invalid requestId.'); }
  if (!Array.isArray(data.items) || data.items.length < 1 || data.items.length > 30) {
    fail('The bag must contain between 1 and 30 lines.');
  }
  const quantities = new Map();
  for (const item of data.items) {
    if (!item || typeof item !== 'object') { fail('Invalid item.'); }
    const id = text(item.productId, 'productId', 1, 100);
    if (!/^[a-zA-Z0-9-]+$/.test(id)) { fail('Invalid productId.'); }
    const quantity = integer(item.quantity, 'quantity', 1, 20);
    quantities.set(id, (quantities.get(id) || 0) + quantity);
    if (quantities.get(id) > 20) { fail('Maximum quantity per piece is 20.'); }
  }
  const address = data.address;
  if (!address || typeof address !== 'object') { fail('Delivery address is required.'); }
  const normalized = {
    name: text(address.name, 'name', 2, 100),
    phone: text(address.phone, 'phone', 7, 24),
    city: text(address.city, 'city', 2, 100),
    street: text(address.street, 'street', 2, 300),
  };
  if (normalized.phone.replace(/\D/g, '').length < 7) { fail('Invalid phone number.'); }
  const coupon = typeof data.coupon === 'string' ? data.coupon.trim().toUpperCase() : '';
  if (coupon && coupon !== 'WELCOME10') { fail('This promo code is not available.'); }
  return {
    requestId, address: normalized, coupon,
    items: [...quantities].sort(([a], [b]) => a.localeCompare(b))
      .map(([productId, quantity]) => ({ productId, quantity })),
  };
}
export function calculateOrder(items, products, coupon = '') {
  let subtotalMinor = 0;
  const lines = items.map((item) => {
    const product = products.get(item.productId);
    if (!product || product.active !== true) {
      throw new CommerceError('failed-precondition', 'A piece is no longer available.');
    }
    integer(product.priceMinor, 'stored price', 0);
    integer(product.stock, 'stored stock', 0, 1000000);
    if (product.stock < item.quantity) {
      throw new CommerceError('failed-precondition', 'Not enough stock for ' + product.nameEn + '.');
    }
    subtotalMinor += product.priceMinor * item.quantity;
    return {
      productId: item.productId, quantity: item.quantity,
      priceMinor: product.priceMinor,
      nameAr: product.nameAr, nameEn: product.nameEn,
    };
  });
  if (!Number.isSafeInteger(subtotalMinor) || subtotalMinor > 100000000) {
    fail('Order exceeds the supported amount.');
  }
  const discountMinor = coupon === 'WELCOME10' ? Math.floor(subtotalMinor * 10 / 100) : 0;
  const shippingMinor = subtotalMinor - discountMinor >= 150000 ? 0 : 6500;
  return {
    items: lines, subtotalMinor, discountMinor, shippingMinor,
    totalMinor: subtotalMinor - discountMinor + shippingMinor, currency: 'EGP',
    paymentMethod: 'cash_on_delivery',
  };
}
export function normalizeProduct(data) {
  if (!data || typeof data !== 'object') { fail('Invalid product.'); }
  const id = text(data.id, 'id', 1, 100);
  if (!/^[a-zA-Z0-9-]+$/.test(id)) { fail('Invalid product id.'); }
  const categories = ['seating', 'lighting', 'tables', 'decor', 'storage'];
  const kinds = ['chair', 'sofa', 'lamp', 'table', 'vase', 'shelf'];
  if (!categories.includes(data.category) || !kinds.includes(data.kind)) { fail('Invalid category or illustration.'); }
  const imageUrl = typeof data.imageUrl === 'string' ? data.imageUrl.trim() : '';
  if (imageUrl && (imageUrl.length > 2000 || !/^https:\/\/[^\s]+$/i.test(imageUrl))) {
    fail('Product image must use HTTPS.');
  }
  const priceMinor = integer(data.priceMinor, 'priceMinor');
  const compareAtMinor = data.compareAtMinor == null ? null :
    integer(data.compareAtMinor, 'compareAtMinor', priceMinor);
  return {
    id, nameAr: text(data.nameAr, 'Arabic name', 2, 100),
    nameEn: text(data.nameEn, 'English name', 2, 100),
    category: data.category, kind: data.kind, priceMinor, compareAtMinor,
    stock: integer(data.stock, 'stock', 0, 1000000),
    colorValue: integer(data.colorValue, 'colorValue', 0, 0xFFFFFFFF),
    descriptionAr: text(data.descriptionAr, 'Arabic description', 2, 2000),
    descriptionEn: text(data.descriptionEn, 'English description', 2, 2000),
    imageUrl, featured: data.featured === true, active: data.active !== false,
  };
}
export function assertTransition(previous, next) {
  const transitions = {
    placed: ['confirmed', 'cancelled'],
    confirmed: ['shipped', 'cancelled'],
    shipped: ['delivered'],
    delivered: [], cancelled: [],
  };
  if (previous === next) { return; }
  if (!transitions[previous]?.includes(next)) {
    throw new CommerceError('failed-precondition', 'This order status transition is not allowed.');
  }
}
