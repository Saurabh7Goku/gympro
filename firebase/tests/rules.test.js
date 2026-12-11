// Runs the security rules against a local Firestore. No account, no cost:
//   npm install
//   npm test
import { after, before, beforeEach, test } from 'node:test';
import fs from 'node:fs';
import { assertFails, assertSucceeds, initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { collection, deleteDoc, doc, getDoc, getDocs, limit, orderBy, query, setDoc, updateDoc, where, writeBatch } from 'firebase/firestore';

let env;
const at = (uid) => env.authenticatedContext(uid).firestore();
const G = 'gyms/owner';

before(async () => {
  env = await initializeTestEnvironment({ projectId: 'demo-gympro', firestore: { rules: fs.readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8') } });
});
after(() => env.cleanup());
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (c) => {
    const put = (path, data) => setDoc(doc(c.firestore(), path), data);
    await put(G, { name: 'Iron Yard', ownerUid: 'owner', code: 'ABC234' });
    await put('gymCodes/ABC234', { gymId: 'owner', name: 'Iron Yard' });
    await put(`${G}/access/owner`, { role: 'owner', name: 'Owner' });
    await put(`${G}/access/coach`, { role: 'trainer', name: 'Coach' });
    await put(`${G}/access/ana`, { role: 'member', memberId: 'm1', name: 'Ana' });
    await put(`${G}/access/ben`, { role: 'member', memberId: 'm2', name: 'Ben' });
    await put(`${G}/requests/cara`, { name: 'Cara', email: 'c@x.test', phone: '9000000000', date: '2026-12-01' });
    await put(`${G}/members/m1`, { name: 'Ana', uid: 'ana', due: 500, endsOn: '2026-12-31', planId: 'monthly' });
    await put(`${G}/members/m2`, { name: 'Ben', uid: 'ben', due: 0 });
    await put(`${G}/payments/p1`, { memberId: 'm1', amount: 100, status: 'confirmed', date: '2026-12-01' });
    await put(`${G}/payments/p2`, { memberId: 'm2', amount: 100, status: 'confirmed', date: '2026-12-01' });
    await put(`${G}/attendance/2026-12-01_m1`, { memberId: 'm1', date: '2026-12-01', via: 'desk' });
    await put(`${G}/expenses/e1`, { name: 'Rent', amount: 1 });
    await put(`${G}/plans/monthly`, { name: 'Monthly', price: 1000 });
    await put(`${G}/programs/x`, { name: 'Strength' });
    await put(`${G}/bookings/c1_2026-12-02_m2`, { classId: 'c1', date: '2026-12-02', memberId: 'm2' });
    await put('users/ana', { name: 'Ana', gymId: 'owner', share: true });
    await put('users/ben', { name: 'Ben', gymId: 'owner', share: false });
    for (const u of ['ana', 'ben']) {
      await put(`users/${u}/workouts/w`, { startedAt: '2026-12-01' });
      await put(`users/${u}/meals/f`, { kcal: 1 });
      await put(`users/${u}/body/b`, { kg: 70 });
    }
  });
});

test('signed-out visitors read nothing', async () => {
  const db = env.unauthenticatedContext().firestore();
  for (const p of [G, 'gymCodes/ABC234', 'users/ana', `${G}/members/m1`, `${G}/programs/x`]) await assertFails(getDoc(doc(db, p)));
});

test('a stranger sees a gym only through its code, and cannot list codes', async () => {
  const db = at('zed');
  await assertSucceeds(getDoc(doc(db, 'gymCodes/ABC234')));
  await assertFails(getDocs(collection(db, 'gymCodes')));
  for (const p of [G, `${G}/members/m1`, `${G}/programs/x`, `${G}/plans/monthly`, `${G}/access/ana`, `${G}/attendance/none`]) await assertFails(getDoc(doc(db, p)));
});

test('joining: ask, cannot approve yourself, cancel', async () => {
  const db = at('zed');
  await assertFails(setDoc(doc(db, `${G}/access/zed`), { role: 'member', memberId: 'm1' }));
  await assertFails(setDoc(doc(db, `${G}/access/zed`), { role: 'owner' }));
  await assertSucceeds(getDoc(doc(db, `${G}/access/zed`)));
  await assertSucceeds(setDoc(doc(db, `${G}/requests/zed`), { name: 'Zed', email: 'z@x.test', phone: '9000000001', date: '2026-12-01' }));
  await assertFails(setDoc(doc(db, `${G}/requests/other`), { name: 'Zed', email: 'z@x.test', phone: '9000000001', date: '2026-12-01' }));
  await assertSucceeds(deleteDoc(doc(db, `${G}/requests/zed`)));
});

test('creating a gym the way the app does', async () => {
  const db = at('new');
  await assertSucceeds(setDoc(doc(db, 'gyms/new'), { name: 'New', phone: '1', ownerUid: 'new', code: 'XYZ234' }));
  const b = writeBatch(db);
  b.set(doc(db, 'gymCodes/XYZ234'), { gymId: 'new', name: 'New' });
  b.set(doc(db, 'gyms/new/access/new'), { role: 'owner', name: 'N' });
  b.set(doc(db, 'gyms/new/plans/monthly'), { name: 'Monthly', price: 1 });
  await assertSucceeds(b.commit());
  await assertFails(setDoc(doc(db, 'gyms/someone'), { name: 'Fake', ownerUid: 'someone' }));
  await assertFails(setDoc(doc(db, 'gymCodes/ABC234'), { gymId: 'new', name: 'Stolen' }));
});

test('owner runs the gym', async () => {
  const db = at('owner');
  await assertSucceeds(getDocs(collection(db, `${G}/members`)));
  await assertSucceeds(getDocs(query(collection(db, `${G}/payments`), where('date', '>=', '2026-07-01'), orderBy('date', 'desc'))));
  const b = writeBatch(db);
  b.set(doc(db, `${G}/payments/p9`), { memberId: 'm1', amount: 1000, status: 'confirmed', date: '2026-12-02' });
  b.update(doc(db, `${G}/members/m1`), { endsOn: '2027-01-31', due: 0 });
  await assertSucceeds(b.commit());
  await assertSucceeds(setDoc(doc(db, `${G}/expenses/e2`), { name: 'Power', amount: 2 }));
  await assertSucceeds(updateDoc(doc(db, G), { upiId: 'a@b' }));
  await assertFails(updateDoc(doc(db, G), { ownerUid: 'ana' }));
  const a = writeBatch(db);
  a.set(doc(db, `${G}/members/cara`), { uid: 'cara', name: 'Cara', due: 0 });
  a.set(doc(db, `${G}/access/cara`), { role: 'trainer', name: 'Cara' });
  a.delete(doc(db, `${G}/requests/cara`));
  await assertSucceeds(a.commit());
});

test('a trainer coaches but never touches money or roles', async () => {
  const db = at('coach');
  await assertSucceeds(getDocs(collection(db, `${G}/members`)));
  await assertSucceeds(setDoc(doc(db, `${G}/programs/y`), { name: 'Y' }));
  await assertSucceeds(updateDoc(doc(db, `${G}/members/m1`), { programId: 'y' }));
  await assertSucceeds(setDoc(doc(db, `${G}/members/n`), { name: 'New', phone: '1', notes: '', joinedOn: '2026-12-01', due: 0 }));
  await assertSucceeds(setDoc(doc(db, `${G}/attendance/2026-12-02_m1`), { memberId: 'm1', date: '2026-12-02', via: 'desk' }));
  const a = writeBatch(db);
  a.set(doc(db, `${G}/members/cara`), { uid: 'cara', email: 'c', name: 'Cara', phone: '9', joinedOn: '2026-12-01', due: 0 });
  a.set(doc(db, `${G}/access/cara`), { role: 'member', memberId: 'cara', name: 'Cara' });
  a.delete(doc(db, `${G}/requests/cara`));
  await assertSucceeds(a.commit());
  await assertFails(updateDoc(doc(db, `${G}/members/m1`), { due: 0 }));
  await assertFails(updateDoc(doc(db, `${G}/members/m1`), { endsOn: '2030-01-01' }));
  await assertFails(deleteDoc(doc(db, `${G}/members/m1`)));
  await assertFails(setDoc(doc(db, `${G}/access/zed`), { role: 'member', memberId: 'm9' }));
  await assertFails(updateDoc(doc(db, `${G}/access/coach`), { role: 'owner' }));
  for (const p of ['payments/p1', 'expenses/e1']) await assertFails(getDoc(doc(db, `${G}/${p}`)));
  await assertFails(getDocs(collection(db, `${G}/payments`)));
  await assertFails(setDoc(doc(db, `${G}/plans/monthly`), { price: 1 }));
  await assertFails(updateDoc(doc(db, G), { upiId: 'mine@upi' }));
});

test('a member sees their own record and no one else\'s', async () => {
  const db = at('ana');
  await assertSucceeds(getDoc(doc(db, G)));
  await assertSucceeds(getDoc(doc(db, `${G}/members/m1`)));
  await assertFails(getDoc(doc(db, `${G}/members/m2`)));
  await assertFails(getDocs(collection(db, `${G}/members`)));
  await assertFails(updateDoc(doc(db, `${G}/members/m1`), { endsOn: '2030-01-01' }));
  await assertSucceeds(getDocs(query(collection(db, `${G}/payments`), where('memberId', '==', 'm1'))));
  await assertFails(getDocs(query(collection(db, `${G}/payments`), where('memberId', '==', 'm2'))));
  await assertFails(getDocs(collection(db, `${G}/payments`)));
  await assertSucceeds(getDocs(query(collection(db, `${G}/attendance`), where('memberId', '==', 'm1'))));
  await assertFails(getDocs(collection(db, `${G}/attendance`)));
  for (const p of ['expenses/e1', 'requests/cara', 'access/ben', 'leads/l']) await assertFails(getDoc(doc(db, `${G}/${p}`)));
  await assertFails(setDoc(doc(db, `${G}/programs/x`), { name: 'Mine' }));
});

test('a member can report a payment but not confirm one', async () => {
  const db = at('ana');
  const pay = { memberId: 'm1', memberName: 'Ana', amount: 1000, method: 'UPI', status: 'submitted', ref: '402188371265', date: '2026-12-02' };
  await assertSucceeds(setDoc(doc(db, `${G}/payments/r`), pay));
  await assertFails(setDoc(doc(db, `${G}/payments/r2`), { ...pay, status: 'confirmed' }));
  await assertFails(setDoc(doc(db, `${G}/payments/r3`), { ...pay, memberId: 'm2' }));
  await assertFails(setDoc(doc(db, `${G}/payments/r4`), { ...pay, amount: -5 }));
  await assertFails(updateDoc(doc(db, `${G}/payments/r`), { status: 'confirmed' }));
});

test('a member checks in, books and scores only as themselves', async () => {
  const db = at('ana');
  await assertSucceeds(getDoc(doc(db, `${G}/attendance/2026-12-02_m1`)));
  await assertSucceeds(setDoc(doc(db, `${G}/attendance/2026-12-02_m1`), { memberId: 'm1', date: '2026-12-02', via: 'self' }));
  await assertFails(setDoc(doc(db, `${G}/attendance/2026-12-02_m2`), { memberId: 'm2', date: '2026-12-02', via: 'self' }));
  await assertFails(setDoc(doc(db, `${G}/attendance/2026-12-03_m1`), { memberId: 'm1', date: '2026-12-03', via: 'desk' }));
  await assertSucceeds(setDoc(doc(db, `${G}/bookings/c1_2026-12-02_m1`), { classId: 'c1', date: '2026-12-02', memberId: 'm1' }));
  await assertSucceeds(deleteDoc(doc(db, `${G}/bookings/c1_2026-12-02_m1`)));
  await assertFails(deleteDoc(doc(db, `${G}/bookings/c1_2026-12-02_m2`)));
  await assertSucceeds(setDoc(doc(db, `${G}/scores/ch_m1`), { challengeId: 'ch', memberId: 'm1', name: 'Ana', value: 4 }));
  await assertFails(setDoc(doc(db, `${G}/scores/ch_m2`), { challengeId: 'ch', memberId: 'm2', name: 'Ben', value: 4 }));
});

test('staff read workouts only while the member shares them, and never food or body', async () => {
  const recent = (db, u) => getDocs(query(collection(db, `users/${u}/workouts`), orderBy('startedAt', 'desc'), limit(12)));
  for (const who of ['owner', 'coach']) {
    const db = at(who);
    await assertSucceeds(recent(db, 'ana'));
    await assertFails(recent(db, 'ben'));
    await assertFails(getDoc(doc(db, 'users/ana')));
    await assertFails(getDoc(doc(db, 'users/ana/meals/f')));
    await assertFails(getDoc(doc(db, 'users/ana/body/b')));
    await assertFails(setDoc(doc(db, 'users/ana/workouts/w'), { startedAt: 'x' }));
  }
  await assertFails(recent(at('ben'), 'ana'));
  const mine = at('ana');
  await assertSucceeds(recent(mine, 'ana'));
  await assertSucceeds(setDoc(doc(mine, 'users/ana/meals/g'), { kcal: 2 }));
  await assertFails(setDoc(doc(mine, 'users/ana/other/g'), { a: 1 }));
});

test('someone deleting their account can remove everything that is theirs', async () => {
  const db = at('ana');
  for (const p of ['users/ana/workouts/w', 'users/ana/meals/f', 'users/ana/body/b', 'users/ana', `${G}/access/ana`]) await assertSucceeds(deleteDoc(doc(db, p)));
  await assertFails(getDoc(doc(db, G)));
});
