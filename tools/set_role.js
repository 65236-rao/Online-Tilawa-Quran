// Make a user a teacher/admin:  node set_role.js <uid> teacher
const admin = require('firebase-admin');
admin.initializeApp({ credential: admin.credential.cert(require('./serviceAccountKey.json')) });
const [uid, role] = process.argv.slice(2);
admin.firestore().collection('users').doc(uid).set({ role }, { merge: true })
  .then(() => { console.log(uid, '->', role); process.exit(0); });
