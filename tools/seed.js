// Seeds the initial Firestore catalogue without overwriting existing content.
// Run from this directory after installing firebase-admin:
//   npm install firebase-admin
//   node seed.js [activeTeacherUid]
// Put the Firebase service-account key in this directory as
// serviceAccountKey.json and never commit or share it.
const admin = require('firebase-admin');

admin.initializeApp({
  credential: admin.credential.cert(require('./serviceAccountKey.json')),
});

const db = admin.firestore();
const teacherId = process.argv[2] || null;
let instructorName = 'Tilawa Academy';

function lesson(title, explanation, example, practice, arabicText = '', translation = '') {
  return {
    title,
    description: explanation,
    content: `Explanation:\n${explanation}\n\nExample:\n${example}\n\nPractice activity:\n${practice}`,
    learningObjectives: `By the end of this lesson, learners can explain and practise ${title.toLowerCase()}.`,
    examples: example,
    exercises: practice,
    arabicText,
    translation,
    materials: [],
    videoUrl: '',
  };
}

const courses = [
  {
    id: 'quran-reading-foundations',
    title: 'Quran Reading for Beginners',
    category: 'Quran Reading',
    description: 'Build confident Quran reading through letter recognition, vowel marks, joining rules, and guided practice with a qualified teacher.',
    objectives: 'Recognize Arabic letters, read short vowel marks, apply sukoon and tanween, and join letters into simple words.',
    level: 'Beginner',
    duration: '8 weeks',
    lessons: [
      lesson('Introduction to Arabic Letters', 'Arabic is written from right to left and uses 28 basic letters. Each letter has a name and a sound; learning the sound is more useful than relying on its English name alone.', 'Start with Alif (ا), Ba (ب), and Ta (ت). Notice the shared basic shape of Ba and Ta and use the dots to tell them apart.', 'Make a three-column chart for letter name, sound, and shape. Read the letters aloud slowly with a teacher, checking articulation rather than speed.', 'ا ب ت', 'Letter examples: Alif, Ba, Ta.'),
      lesson('Recognizing Arabic Letter Shapes', 'Many Arabic letters connect to neighboring letters and change their written form depending on position. Some letters do not connect to the letter that follows them. The dots are essential parts of a letter, not decoration.', 'Compare ب, بـ, ـبـ, and ـب. Trace each form from right to left and identify where the letter connects.', 'Sort a set of letter cards by isolated, initial, medial, and final forms. Then read short teacher-provided combinations without guessing from context.', 'ب بـ ـبـ ـب', 'Shape examples for the letter Ba.'),
      lesson('Harakat: Fatha, Kasra and Damma', 'Short vowel marks guide the vowel sound after a consonant. Fatha is written above, kasra below, and damma above. Read the consonant and its mark together as one short syllable.', 'Practise بَ, بِ, and بُ slowly. The marks are shown here as pronunciation practice, not as a Quranic quotation.', 'Read a row of teacher-prepared letters with all three marks. Record yourself and check that each vowel is short and distinct.', 'بَ بِ بُ', 'Practice syllables: ba, bi, bu.'),
      lesson('Sukoon and Tanween', 'Sukoon indicates that a consonant has no vowel after it. Tanween is a final n-sound represented by paired vowel marks. Their recitation depends on the surrounding letters, so study examples with a qualified teacher.', 'Compare بَ with بْ to hear the difference between a short vowel and a consonant ending. For tanween, practise teacher-provided non-verse syllables before reading Quranic examples.', 'Underline sukoon and circle tanween in a practice sheet. Read each item carefully, pausing to identify the mark before pronouncing it.', 'بَ بْ بٌ بٍ بً', 'Pronunciation symbols only; no verse text.'),
      lesson('Joining Letters and Reading Basic Words', 'To read connected writing, identify each letter, its dots, its position, and any vowel marks. Move from right to left and blend the sounds without inserting extra vowels.', 'Join familiar practice letters such as ب and ت using a teacher-prepared worksheet. Check that the joins do not hide or change the dots.', 'Read a short list of non-scriptural classroom examples. Mark each letter boundary, then repeat the list with correct direction and steady pacing.', 'ب ت', 'Letter names: Ba and Ta.'),
    ],
  },
  {
    id: 'basic-tajweed',
    title: 'Basic Tajweed',
    category: 'Tajweed',
    description: 'Study foundational recitation principles and practise applying them carefully with a qualified Quran teacher.',
    objectives: 'Understand the purpose of tajweed, improve articulation, and recognize introductory rules for noon, meem, qalqalah, and madd.',
    level: 'Beginner',
    duration: '10 weeks',
    lessons: [
      lesson('Introduction to Tajweed', 'Tajweed is the disciplined study of Quranic pronunciation and recitation. A learner builds accuracy gradually: first identify letters and marks, then practise rules with a qualified teacher and a reliable recitation.', 'Compare a careful, measured reading with a rushed reading of the same teacher-selected passage. Focus on clarity, not ornament or speed.', 'Choose a short passage already studied in class. Note one pronunciation goal, listen to a trusted reciter, and ask a teacher to check the practice.', '', ''),
      lesson('Makharij al-Huruf', 'Makharij are the articulation points from which Arabic letters are produced. Letters may be formed in the throat, tongue, lips, or nasal passage. Careful listening and guided correction are important because some sounds have no exact English equivalent.', 'Practise distinguishing س and ص with a teacher. Notice the tongue position and sound quality rather than substituting an English approximation.', 'Use a teacher-approved articulation chart. Practise a small group of related letters, record a short sample, and request feedback before moving on.', 'س ص', 'Letter examples: Sin and Sad.'),
      lesson('Noon Sakinah and Tanween', 'Noon sakinah and tanween have four well-known rule groups: izhar, idgham, iqlab, and ikhfa. The following letter determines the rule. Learn the categories first, then practise authentic examples with a teacher.', 'Take a teacher-selected example and identify the following letter before naming the rule. Do not infer a rule from memory without checking the written text.', 'Create four headings for the rule groups. With a teacher or reliable workbook, sort examples under the correct heading and recite them slowly.', 'نْ', 'Symbol example: noon with sukoon.'),
      lesson('Meem Sakinah', 'Meem sakinah is a meem with sukoon. Introductory study covers ikhfa shafawi before ba, idgham shafawi before another meem, and izhar shafawi before other letters. A qualified teacher should demonstrate the nasal sound and lip closure.', 'Compare a teacher-demonstrated meem sakinah before ba and before meem. Listen for the difference and observe the lips without forcing the sound.', 'Mark meem sakinah in a practice passage supplied by your teacher. Identify the next letter and explain which rule applies.', 'مْ', 'Symbol example: meem with sukoon.'),
      lesson('Qalqalah and Basic Madd Rules', 'Qalqalah is a light echoing quality on certain letters when they carry sukoon. Madd lengthens a vowel according to the letter and recitation context. The exact timing should be learned by listening and correction, not guessed.', 'Practise the qalqalah letters قطب جد in isolated drills, then compare a short and extended vowel in a teacher-selected example.', 'Make a list of the qalqalah letters and practise them with sukoon. Count madd evenly with a teacher and keep a record of corrections.', 'ق ط ب ج د', 'Common classroom mnemonic letters for qalqalah.'),
    ],
  },
  {
    id: 'quran-understanding',
    title: 'Quran Understanding',
    category: 'Quran Understanding',
    description: 'Build a careful beginner approach to Quran understanding through context, reliable tafsir, vocabulary, and reflection.',
    objectives: 'Use context and trusted explanations, recognize the structure of short surahs, study common vocabulary, and reflect responsibly.',
    level: 'Intermediate',
    duration: '8 weeks',
    lessons: [
      lesson('Introduction to Understanding the Quran', 'Understanding begins with careful reading, awareness of a surah and its context, and consultation of reliable translation and tafsir. A short translation is not a substitute for the Arabic text or scholarly explanation.', 'When studying a passage, note its surah and nearby verses before reading a translation. Ask what the passage says in context rather than isolating one phrase.', 'Choose a short passage with a teacher. Compare two trusted explanations, write down one shared theme, and list questions for further study.', '', ''),
      lesson('Surah Al-Fatihah: Overview and Explanation', 'Al-Fatihah is the opening surah of the Quran and is central to Muslim prayer. Study its themes through a trusted tafsir: praise of Allah, worship, seeking help, and asking for guidance. Interpretive details should be learned from qualified sources.', 'Create a theme map from a reliable tafsir rather than relying on a paraphrase. Keep each theme linked to its place in the surah and note where scholars give additional explanation.', 'Read Al-Fatihah with a trusted translation and tafsir. Summarize the main themes in your own words and ask a teacher to review your understanding.', '', ''),
      lesson('Understanding Short Surahs', 'Short surahs can be studied by noticing their main subject, repeated ideas, and how the verses connect. Begin with a reliable translation and context, then use an established tafsir for meanings that are not clear from a translation alone.', 'For a teacher-selected short surah, write a one-sentence summary after reading a trusted tafsir. Do not treat the summary as a replacement for the surah.', 'Choose one short surah from your course. Identify its broad theme, note two key words using a reliable source, and discuss the context with a teacher.', '', ''),
      lesson('Common Quranic Vocabulary', 'Learning frequent Arabic words can support reading, but a word may have different shades of meaning in different contexts. Record the Arabic form, a careful gloss, and the source. Check meanings in a reliable dictionary or tafsir.', 'Keep a vocabulary card for a word studied in class: Arabic spelling, pronunciation support, a source-checked gloss, and the passage context. Avoid assigning a single gloss to every occurrence.', 'Review five class vocabulary cards using spaced repetition. For each, locate a trusted reference and explain how context supports the selected gloss.', 'هُدًى', 'Example vocabulary item often glossed as guidance; check a trusted tafsir for context.'),
      lesson('Quranic Teachings in Daily Life', 'Reflect on Quranic teachings through reliable scholarship and sound context. Connect a lesson to personal conduct without claiming that a personal reflection is the only interpretation or a formal ruling.', 'After studying a theme with a teacher, write one practical action inspired by that theme and distinguish it from the scholarly explanation of the passage.', 'Choose one class theme, find its explanation in a trusted tafsir, and write a respectful reflection plus one question for a teacher.', '', ''),
    ],
  },
  {
    id: 'quran-memorization',
    title: 'Quran Memorization',
    category: 'Memorization',
    description: 'Develop a sustainable memorization routine with accurate recitation, spaced review, and encouragement.',
    objectives: 'Plan a realistic routine, memorize short passages in small portions, connect verses, and maintain revision.',
    level: 'Intermediate',
    duration: '12 weeks',
    lessons: [
      lesson('Introduction to Quran Memorization', 'Memorization combines accurate recitation, steady repetition, and consistent revision. A learner should choose an attainable amount and recite to a qualified teacher to catch errors before they become fixed.', 'Start with a short passage already familiar from class. Listen to a trusted reciter, follow the text, then recite a small section from memory and check it.', 'Set a weekly goal with your teacher. Record the selected passage and one specific pronunciation or recall goal for each session.', '', ''),
      lesson('Preparing a Memorization Routine', 'A reliable routine has a regular time, a manageable new portion, and dedicated review. Sleep, attention, and repetition affect recall, so adjust the amount to maintain accuracy rather than rushing to meet a large target.', 'Use a simple schedule: brief previous review, focused new memorization, then a final recitation of both. Keep the portion small enough to recite correctly.', 'Plan seven days of short sessions. Include a rest or lighter review day and bring your schedule to a teacher for feedback.', '', ''),
      lesson('Memorizing Short Surahs', 'Learn short passages in small connected units. Listen and read together, repeat each unit with attention to pronunciation, then connect it to the next unit. Confirm every memorized portion against the text.', 'Memorize a teacher-assigned short surah one verse or phrase at a time. Use the surah order and meaning as memory aids without changing any wording.', 'Recite the selected portion to a teacher, note corrections, and repeat the corrected passage at the next session.', '', ''),
      lesson('Revision and Repetition Techniques', 'Spaced review strengthens recall. Review recent material frequently and schedule older portions so that memorized passages remain active. When a mistake appears, isolate the transition and practise it accurately.', 'Use a revision tracker with columns for date, passage, confident sections, and sections needing attention. Review the difficult transition before reciting the full passage.', 'Create a weekly revision plan for current and older portions. Ask a teacher to test recall in a different order from your memorization sequence.', '', ''),
      lesson('Maintaining Memorized Portions', 'Long-term maintenance needs regular recitation, accurate correction, and realistic goals. If recall weakens, return to smaller sections and rebuild accuracy. Progress is measured by dependable recitation, not by speed.', 'After a passage has been memorized, schedule it in a recurring review plan and recite it in full to a teacher at suitable intervals.', 'Choose a maintenance schedule for the next month. Track completed reviews and note any sections that need renewed practice.', '', ''),
    ],
  },
];

const publicLessons = [
  lesson('Introduction to the Quran', 'The Quran is the holy book of Islam, revealed in Arabic to Prophet Muhammad. It is organized into 114 surahs and contains guidance for belief, worship, character, and reflection. Study its meaning with reliable translations and qualified explanations.', 'A student may begin by learning the names and broad themes of a surah, then read its Arabic with a teacher and consult a trusted translation and tafsir.', 'Write down what you already know about the Quran, then list three questions to explore with a teacher. Distinguish the Arabic text from translations and commentary.'),
  lesson('Arabic Alphabet', 'Arabic is written from right to left. The alphabet contains 28 basic letters, and dots distinguish several letters that share a similar outline. Learn each letter name together with its sound and written shape.', 'Compare ب (Ba), ت (Ta), and ث (Tha): their basic shape is similar but their dots differ. The letter examples are isolated for alphabet study.', 'Practise writing five letters from right to left. Cover the names and identify each by its shape and dots.', 'ا ب ت ث', 'Isolated letter examples: Alif, Ba, Ta, Tha.'),
  lesson('Arabic Letter Recognition', 'Letters may appear in isolated, initial, medial, or final forms depending on their position and whether they connect to neighbors. Some Arabic letters do not connect to the letter that follows them. Dots remain essential for recognition.', 'Compare the forms ب, بـ, ـبـ, and ـب. Follow the example right to left and identify the dots before naming the letter.', 'Sort a set of letter cards by position. Read short classroom combinations supplied by a teacher, checking every dot and connection.'),
  lesson('Basic Harakat: Fatha, Kasra, Damma, Sukoon', 'Harakat are marks that guide pronunciation. Fatha, kasra, and damma indicate short vowels; sukoon marks the absence of a vowel after a consonant. Accurate reading requires noticing the mark and keeping short vowels brief.', 'Practise بَ, بِ, بُ, and بْ as pronunciation syllables. These are letter drills, not quotations from the Quran.', 'Read a practice sheet aloud and identify the mark before each sound. Ask a teacher to check that the short vowels are not lengthened.', 'بَ بِ بُ بْ', 'Practice syllables: ba, bi, bu, and a consonant with sukoon.'),
  lesson('Introduction to Quran Reading', 'Begin Quran reading by recognizing letters, dots, and vowel marks, then connect sounds carefully from right to left. Read slowly and seek correction from a qualified teacher; fluent reading develops through consistent practice.', 'Take a short teacher-assigned line, identify each word boundary, and mark unfamiliar letter forms before reciting it.', 'Practise for ten minutes with a teacher-approved reading passage. Record one improvement and one question for the next session.'),
  lesson('Introduction to Tajweed', 'Tajweed is the study of precise Quranic pronunciation and recitation rules. Start with clear letter articulation and a measured pace. Learn each rule from a qualified teacher and authentic examples rather than applying a memorized label without context.', 'Listen to a trusted recitation of a short passage while following the text. Note one articulation point or stopping mark to ask about in class.', 'Choose one recitation goal for a short passage and request teacher feedback. Repeat the passage after making the correction.'),
  lesson('Basic Quran Learning Etiquette', 'Approach Quran learning with care, respect, patience, and humility. Prepare to listen, ask sincere questions, and accept correction. Distinguish personal reflection from established interpretation and consult knowledgeable teachers when unsure.', 'When an unfamiliar explanation arises, write down the question and its source rather than sharing an unverified claim. Discuss it respectfully with a qualified teacher.', 'Set a study intention, prepare a quiet learning space, and keep notes separating the Arabic text, translation, and commentary.'),
];

async function createIfMissing(ref, data) {
  return db.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(ref);
    if (snapshot.exists) return false;
    transaction.create(ref, data);
    return true;
  });
}

(async () => {
  if (teacherId) {
    const teacher = await db.collection('users').doc(teacherId).get();
    if (!teacher.exists ||
        teacher.data().role !== 'teacher' ||
        teacher.data().status !== 'active') {
      throw new Error('Assigned teacher must be an active approved teacher.');
    }
    instructorName = teacher.data().name || teacher.data().email || instructorName;
  }

  let coursesAdded = 0;
  let lessonsAdded = 0;
  for (let courseOrder = 0; courseOrder < courses.length; courseOrder++) {
    const course = courses[courseOrder];
    const courseRef = db.collection('courses').doc(course.id);
    const courseCreated = await createIfMissing(courseRef, {
      title: course.title,
      description: course.description,
      imageUrl: '',
      category: course.category,
      published: true,
      order: courseOrder + 1,
      level: course.level,
      duration: course.duration,
      objectives: course.objectives,
      teacherId,
      instructorName,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    if (courseCreated) coursesAdded++;

    for (let lessonOrder = 0; lessonOrder < course.lessons.length; lessonOrder++) {
      const sourceLesson = course.lessons[lessonOrder];
      const lessonRef = courseRef
        .collection('lessons')
        .doc(`lesson-${String(lessonOrder + 1).padStart(2, '0')}`);
      const lessonCreated = await createIfMissing(lessonRef, {
        ...sourceLesson,
        order: lessonOrder + 1,
        published: true,
        reviewStatus: 'published',
        teacherId: null,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      if (lessonCreated) lessonsAdded++;
    }
  }

  let publicAdded = 0;
  for (let index = 0; index < publicLessons.length; index++) {
    const publicLesson = publicLessons[index];
    const ref = db.collection('publicLessons').doc(`intro-${String(index + 1).padStart(2, '0')}`);
    const created = await createIfMissing(ref, {
      ...publicLesson,
      order: index + 1,
      published: true,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    if (created) publicAdded++;
  }

  console.log(`Created ${coursesAdded} courses, ${lessonsAdded} course lessons, and ${publicAdded} public lessons; existing documents were left unchanged.`);
  await admin.app().delete();
})().catch(async (error) => {
  console.error('Firestore seed failed:', error.message);
  await admin.app().delete();
  process.exitCode = 1;
});
