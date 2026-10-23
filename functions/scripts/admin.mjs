import { initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
const uid = process.argv[2];
if (!uid || /[\/\s]/.test(uid)) { throw new Error('Usage: npm run admin -- FIREBASE_AUTH_UID'); }
const projectId = process.env.GCLOUD_PROJECT || process.env.GOOGLE_CLOUD_PROJECT;
if (!projectId) { throw new Error('Set GCLOUD_PROJECT to your Firebase project.'); }
initializeApp({ projectId });
const auth = getAuth();
const user = await auth.getUser(uid);
await auth.setCustomUserClaims(uid, { ...user.customClaims, admin: true });
console.log('Merchant claim granted. Sign out and sign in to refresh the token.');
