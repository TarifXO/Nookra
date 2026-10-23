import test, {before, after} from 'node:test';
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {initializeTestEnvironment, assertFails, assertSucceeds} from '@firebase/rules-unit-testing';
import {doc, setDoc, updateDoc, getDoc, getDocs, collection, query, where, runTransaction,
  serverTimestamp, deleteField, writeBatch} from 'firebase/firestore';

let env;
const address={name:'Integration Buyer',phone:'01001234567',city:'Cairo',street:'12 Test Street'};
const product={nameAr:'كرسي الاختبار',nameEn:'Test chair',descriptionAr:'قطعة للاختبار',
  descriptionEn:'A test piece',priceMinor:100001,stock:20,active:true,featured:false,
  compareAtMinor:null,imageUrl:'',category:'seating',kind:'chair',colorValue:0xff203f36};
const uid='spark-buyer';
const db=()=>env.authenticatedContext(uid).firestore();
before(async()=>{
  env=await initializeTestEnvironment({projectId:'demo-nookra',firestore:{
    rules:await readFile(new URL('../../firestore.rules',import.meta.url),'utf8'),
  }});
  await env.withSecurityRulesDisabled(async context=>{
    for(let i=0;i<8;i++)await setDoc(doc(context.firestore(),'products/spark-'+i),product);
    await setDoc(doc(context.firestore(),'products/spark-last'),{...product,stock:1});
    await setDoc(doc(context.firestore(),'products/spark-free'),{...product,priceMinor:0});
  });
});
after(async()=>{await env?.cleanup();});
let sequence=0;
async function place(client,{ids=['spark-0'],quantities=ids.map(()=>1),coupon='',requestId,
    mutate=()=>{},omitStock=false,omitRate=false,owner=uid}={}) {
  requestId??='spark-test-request-'+(++sequence).toString().padStart(8,'0');
  const id='NK-'+requestId, ref=doc(client,'orders/'+id);
  return runTransaction(client,async tx=>{
    const previous=await tx.get(ref);
    if(previous.exists())return {id,...previous.data()};
    const rateRef=doc(client,'users/'+owner+'/private/checkout');
    const rate=await tx.get(rateRef);
    const refs=ids.map(id=>doc(client,'products/'+id));
    const snapshots=await Promise.all(refs.map(ref=>tx.get(ref)));
    const items=snapshots.map((s,i)=>({productId:ids[i],quantity:quantities[i],
      priceMinor:s.data().priceMinor,nameAr:s.data().nameAr,nameEn:s.data().nameEn}));
    const subtotalMinor=items.reduce((sum,line)=>sum+line.priceMinor*line.quantity,0);
    const discountMinor=coupon==='WELCOME10'?Math.floor(subtotalMinor/10):0;
    const shippingMinor=subtotalMinor===0||subtotalMinor-discountMinor>=150000?0:6500;
    const order={schemaVersion:2,requestId,fingerprint:'a'.repeat(64),items,
      userId:owner,address,status:'placed',currency:'EGP',paymentMethod:'cash_on_delivery',
      coupon,subtotalMinor,discountMinor,shippingMinor,totalMinor:subtotalMinor-discountMinor+shippingMinor,
      createdAt:serverTimestamp(),updatedAt:serverTimestamp()};
    mutate(order);
    if(!omitStock)for(let i=0;i<refs.length;i++)tx.update(refs[i],{
      stock:snapshots[i].data().stock-quantities[i],stockOrderId:id,stockOrderIndex:i,stockUpdatedAt:serverTimestamp()});
    tx.set(ref,order);
    if(!omitRate)tx.set(rateRef,{count:(rate.data()?.count??0)+1,
      windowStart:rate.data()?.windowStart??serverTimestamp(),orderId:id,updatedAt:serverTimestamp()});
    return {id,...order};
  });
}
test('Spark checkout is atomic, correctly priced, and retries do not decrement stock twice',async()=>{
  const client=db();
  const options={requestId:'spark-idempotent-request-00001',coupon:'WELCOME10'};
  const first=await assertSucceeds(place(client,options));
  const second=await assertSucceeds(place(client,options));
  assert.equal(first.id,second.id);
  assert.equal(first.totalMinor,96501);
  assert.equal((await getDoc(doc(client,'products/spark-0'))).data().stock,19);
});
test('all eight distinct pieces fit the security-rule access budget',async()=>{
  await assertSucceeds(place(db(),{ids:Array.from({length:8},(_,i)=>'spark-'+i)}));
});
test('price, totals, currency, coupons and customer identity cannot be forged',async()=>{
  for(const mutate of [
    o=>{o.items[0].priceMinor=1; o.subtotalMinor=1;o.totalMinor=6501;},
    o=>{o.totalMinor=1;},o=>{o.discountMinor=100000;},
    o=>{o.shippingMinor=0;},o=>{o.currency='USD';},o=>{o.coupon='FREE';},
    o=>{o.userId='another-user';},o=>{o.status='delivered';},
    o=>{o.items[0].nameEn='Forged';},o=>{o.admin=true;},
  ]) await assertFails(place(db(),{mutate}));
});
test('orders require stock and rate writes; stock cannot be changed independently',async()=>{
  await assertFails(place(db(),{omitStock:true}));
  await assertFails(place(db(),{omitRate:true}));
  await assertFails(updateDoc(doc(db(),'products/spark-0'),{stock:999}));
  await assertFails(updateDoc(doc(db(),'products/spark-0'),{priceMinor:1}));
});
test('duplicate lines, excessive quantities and negative stock are rejected',async()=>{
  await assertFails(place(db(),{ids:['spark-1','spark-1']}));
  await assertFails(place(db(),{quantities:[21]}));
  await assertFails(place(db(),{quantities:[-1]}));
  await assertFails(place(db(),{quantities:[0.5]}));
  await assertFails(place(db(),{ids:['spark-last'],quantities:[2]}));
});
test('competing transactions cannot oversell the last piece',async()=>{
  const results=await Promise.allSettled([place(db(),{ids:['spark-last']}),place(db(),{ids:['spark-last']})]);
  assert.equal(results.filter(result=>result.status==='fulfilled').length,1);
  assert.equal((await getDoc(doc(db(),'products/spark-last'))).data().stock,0);
});
test('free products and discount rounding use exactly the displayed quote',async()=>{
  const order=await assertSucceeds(place(db(),{ids:['spark-free']}));
  assert.equal(order.totalMinor,0);
});
test('a customer cannot access someone else orders or grant admin access',async()=>{
  const order=await place(db());
  const outsider=env.authenticatedContext('spark-outsider').firestore();
  await assertFails(getDoc(doc(outsider,'orders/'+order.id)));
  await assertFails(getDocs(collection(outsider,'orders')));
  await assertFails(setDoc(doc(outsider,'users/spark-outsider'),{admin:true}));
  await assertFails(updateDoc(doc(db(),'orders/'+order.id),{status:'confirmed',updatedAt:serverTimestamp()}));
});
test('only admin claims grant catalog and order management',async()=>{
  const merchant=env.authenticatedContext('spark-admin',{admin:true}).firestore();
  await assertSucceeds(setDoc(doc(merchant,'products/spark-admin-product'),product));
  const order=await place(db());
  await assertSucceeds(updateDoc(doc(merchant,'orders/'+order.id),{status:'confirmed',updatedAt:serverTimestamp()}));
  await assertFails(updateDoc(doc(merchant,'orders/'+order.id),{status:'delivered',updatedAt:serverTimestamp()}));
  await assertFails(updateDoc(doc(merchant,'orders/'+order.id),{totalMinor:1,updatedAt:serverTimestamp()}));
  await assertSucceeds(getDocs(collection(merchant,'orders')));
});
test('rate limit cannot be reset, detached from orders, or bypassed above twenty per hour',async()=>{
  const client=env.authenticatedContext('spark-limited').firestore();
  await env.withSecurityRulesDisabled(async context=>{
    await setDoc(doc(context.firestore(),'users/spark-limited/private/checkout'),{
      count:19,windowStart:new Date(),orderId:'old',updatedAt:new Date()});
  });
  await assertSucceeds(place(client,{owner:'spark-limited',ids:['spark-6']}));
  await assertFails(place(client,{owner:'spark-limited',ids:['spark-6']}));
  await assertFails(setDoc(doc(client,'users/spark-limited/private/checkout'),{
    count:1,windowStart:serverTimestamp(),orderId:'reset',updatedAt:serverTimestamp()}));
});
test('account redaction removes only the owner PII and preserves fulfillment totals',async()=>{
  const client=db(),order=await place(client);
  const ref=doc(client,'orders/'+order.id);
  await assertFails(updateDoc(ref,{userId:'deleted',totalMinor:1,accountDeleted:true,
    address:{name:'',phone:'',city:'',street:''},fingerprint:deleteField()}));
  await assertSucceeds(updateDoc(ref,{userId:'deleted',accountDeleted:true,
    address:{name:'',phone:'',city:'',street:''},fingerprint:deleteField()}));
  await assertFails(getDoc(ref));
});
