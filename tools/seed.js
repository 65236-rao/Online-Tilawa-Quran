// Seeds sample courses. Run:  cd tools && npm i firebase-admin && node seed.js <teacherUid>
// <teacherUid> = the UID of your teacher account, so the courses show under Teacher > My Courses.
// Needs a service-account key: Firebase Console > Project settings > Service accounts
// Save it as tools/serviceAccountKey.json  (NEVER commit this file)
const admin = require('firebase-admin');
admin.initializeApp({ credential: admin.credential.cert(require('./serviceAccountKey.json')) });
const db = admin.firestore();
const teacherId = process.argv[2] || 'SEED';

const courses = [
  { title: 'Quran Reading - Level 1', category: 'Quran Reading', level: 'Beginner', duration: '8 weeks',
    description: 'Improve Quran reading and pronunciation.', instructorName: 'Ustadh Ahmed', instructorBio: '' },
  { title: 'Tajweed Fundamentals', category: 'Tajweed', level: 'Beginner', duration: '10 weeks',
    description: 'Basic rules of Tajweed and recitation.', instructorName: 'Ustadh Ahmed', instructorBio: '' },
  { title: 'Hifz Practice', category: 'Memorization', level: 'Intermediate', duration: '12 weeks',
    description: 'Structured Quran memorization.', instructorName: 'Ustadh Ahmed', instructorBio: '' },
  { title: 'Arabic for Beginners', category: 'Arabic', level: 'Beginner', duration: '8 weeks',
    description: 'Arabic letters, words and basic grammar.', instructorName: 'Ustadh Ahmed', instructorBio: '' },
];

(async () => {
  for (const c of courses) {
    const ref = await db.collection('courses').add({
      ...c, published: true, studentCount: 0, teacherId,
      createdAt: admin.firestore.FieldValue.serverTimestamp() });
    for (let i = 1; i <= 5; i++)
      await ref.collection('lessons').add({ title: `Lesson ${i}`, duration: '15 min', isPreview: i === 1, order: i });
    console.log('Added', c.title);
  }
  process.exit(0);
})();
