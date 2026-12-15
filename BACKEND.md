# Backend (Firebase / Firestore)

No separate server: the backend is Cloud Firestore + Firebase Auth (project `online-quran-system`).

## One-time setup
1. `flutter pub add cloud_firestore`
2. Firebase Console > Build > Firestore Database > Create database (production mode).
3. Deploy rules + indexes:  `npm i -g firebase-tools && firebase login && firebase deploy --only firestore`
4. (Optional) seed courses:  `cd tools && npm i firebase-admin && node seed.js <teacherUid>`
   (needs `tools/serviceAccountKey.json` from Project settings > Service accounts)
5. Make a teacher: sign up in the app, copy the UID from Firebase Console > Authentication,
   then `node tools/set_role.js <uid> teacher`

## Collections
| Path | Purpose |
|---|---|
| users/{uid} | name, email, role (student/teacher/admin) |
| users/{uid}/state/main | synced bookmarks, last read, settings |
| courses/{id} + /lessons/{id} | course catalogue |
| enrollments/{courseId_uid} | student progress per course |
| assignments/{id} + /submissions/{uid} | homework + submissions/grades |
| attendance/{courseId_yyyyMMdd} | per-day attendance records |
| quizzes/{id} | title, courseId, teacherId, questions[{text, options, answerIndex}] |
| quizAttempts/{quizId_uid} | best score, total, attempts count per student |

## API (lib/services/backend/backend.dart)
`Backend.instance.users | courses | enrollments | assignments | attendance | quizzes | state`
See the file for each method (watchPublished, enroll, create, submit, grade, save, push/pull ...).

## Security
Rules in `firestore.rules`: users can't promote themselves; students only touch their own data;
only teachers write courses/assignments/attendance. Roles are set via admin script only.

## Screens connected to the backend
| Screen | Behaviour |
|---|---|
| Courses list | Live published courses; sample courses shown if none/offline |
| Course details | Loads lessons; **Enroll** button writes an enrollment (needs sign-in) |
| Teacher > Attendance | Loads your courses + enrolled students; **Save Attendance** stores the day's register |
| Login / Sign-up | Creates `users/{uid}` profile (role = student) |

| Teacher > My Courses / Students / Assignments | Live data via `services/backend/teacher_data.dart`; sample data shown if you have none. Assignment Pending/Submitted is saved. |
| Teacher tab | Visible only to teacher/admin accounts (or run with `--dart-define=SHOW_TEACHER=true`) |

| Home > My assignments (student) | Lists assignments of enrolled courses, submit text, see grade + feedback |
| Home > Quizzes (student) | Quizzes of enrolled courses, one question at a time, score + review, best score saved |
| Teacher > Quizzes | Create quizzes (any number of questions), delete, tap a quiz to see student scores |

Known limits: quiz answers are stored in the quiz document, so a technically skilled student could read them,
and scores are computed in the app. Fine for classroom practice; use Cloud Functions if you need exam-grade security.
There is no teacher screen yet to grade submissions (backend `assignments.grade` exists).

## Sample data
None. Every screen reads live Firestore data and shows an empty state when there is nothing yet.
Teacher Dashboard, Teacher Profile (saved to users/{uid}) and the student Profile (real progress) are all live.

## Platforms
Firebase is configured for **Android only** (lib/firebase_options.dart). To run on Chrome/web, run
`dart pub global activate flutterfire_cli` then `flutterfire configure --project=online-quran-system` (tick Web).

## Firebase Console checklist
1. Authentication > Sign-in method > Email/Password = ON
2. Firestore Database created
3. `firebase deploy --only firestore`

## Not compiled here
Run: `flutter pub add cloud_firestore && flutter pub get && flutter analyze && flutter run`
