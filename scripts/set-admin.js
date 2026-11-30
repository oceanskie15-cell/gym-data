// Run on YOUR computer only. Never commit serviceAccountKey.json.
//   npm i firebase-admin
//   node scripts/set-admin.js you@gmail.com        (grant)
//   node scripts/set-admin.js you@gmail.com revoke (remove)
// Key: Firebase console > Project settings > Service accounts > Generate new private key
const admin = require('firebase-admin');
admin.initializeApp({ credential: admin.credential.cert(require('./serviceAccountKey.json')) });

const [email, action] = process.argv.slice(2);
if (!email) { console.error('Usage: node scripts/set-admin.js <email> [revoke]'); process.exit(1); }

(async () => {
  const user = await admin.auth().getUserByEmail(email);
  if (!user.emailVerified) throw new Error('That account\'s e-mail is not verified.');
  const grant = action !== 'revoke';
  await admin.auth().setCustomUserClaims(user.uid, grant ? { admin: true } : { admin: null });
  if (!grant) await admin.auth().revokeRefreshTokens(user.uid);
  console.log((grant ? 'Granted' : 'Revoked') + ' admin for ' + email + ' (' + user.uid + '). Sign out and in again.');
})().catch(e => { console.error(e.message); process.exit(1); });
