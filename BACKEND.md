# Backend (Firebase / Firestore)

No separate server: the backend is Cloud Firestore + Firebase Auth (project `online-quran-system`).

## One-time setup
1. `flutter pub add cloud_firestore`
2. Firebase Console > Build > Firestore Database > Create database (production mode).
3. Deploy rules + indexes:  `npm i -g firebase-tools && firebase login && firebase deploy --only firestore`
4. Seed the four initial courses, 20 course lessons, and seven free introductory lessons
   (optional teacher UID must belong to an active teacher):
   `cd tools && npm i firebase-admin && node seed.js [activeTeacherUid]`
   The seed script uses stable document IDs and creates only missing documents. It needs
   `tools/serviceAccountKey.json` from Project settings > Service accounts; keep this key private.

## Collections
| Path | Purpose |
|---|---|
| users/{uid} | name, email, role (student/teacher/admin) |
| users/{uid}/state/main | synced bookmarks, last read, settings |
| courses/{id} + /lessons/{id} | Admin-managed catalogue, teacher assignments, lessons and review status |
| publicLessons/{id} | Published introductory lessons readable without enrollment |
| enrollments/{courseId_uid} | Enrollment request status and student progress |
| assignments/{id} + /submissions/{uid} | homework + submissions/grades |
| attendance/{courseId_yyyyMMdd} | per-day attendance records |
| quizzes/{id} | title, courseId, teacherId, questions[{text, options, answerIndex}] |
| quizAttempts/{quizId_uid} | best score, total, attempts count per student |

## API (lib/services/backend/backend.dart)
`Backend.instance.users | courses | enrollments | assignments | attendance | quizzes | state`
See the file for each method (watchPublished, enroll, create, submit, grade, save, push/pull ...).

## Course and lesson approval workflow
- A teacher account is created with `status: pending`. The account must be approved from
  Administration > Teachers before the app exposes teacher tools.
- Admins create and publish courses and assign only active teachers from Administration >
  Courses & Lessons.
- An assigned active teacher may create and edit their own unpublished lesson drafts, then
  submit them for review. A submitted lesson is locked for that teacher. Rejected lessons
  include admin feedback and can be revised.
- Admins review submissions, edit them, approve/reject them, and publish approved lessons.
- Active students request enrollment; the request is stored as pending in the existing
  Firestore `enrollments/{courseId_uid}` collection. Only admin-approved enrollments unlock
  published course lessons. Duplicate active requests are not created.
- Students read the live published course list; guests and pending users can open published
  `publicLessons` but cannot read restricted course lessons.
- Student progress and the last completed lesson are stored on their enrollment document.

Rules in `firestore.rules` enforce active admin/teacher status, assignment, lesson ownership,
review transitions, enrollment approval, public lesson access, and enrolled published-only
course lesson reads. Assignment, quiz, submission, attendance, and progress access is scoped
to the signed-in student or an active teacher assigned to that course. Student display names
shown to teachers are limited snapshots on course-scoped records; other user profiles are
readable only by that user and admins. The Flutter screens are not the authorization boundary;
deploy the rules and indexes before using the workflow.

## Screens connected to the backend
| Screen | Behaviour |
|---|---|
| Explore Courses | Live published Firestore courses, with course details and enrollment requests |
| Free Introductory Lessons | Published `publicLessons` in Firestore; available to guests |
| Course details | Reads published Firestore lessons only after enrollment approval |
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

## Initial course data
`tools/seed.js` contains four foundational courses with five educational lessons each and
seven public introductory lessons. It uses deterministic IDs and never overwrites an existing
course or lesson document. The original seed text uses no fabricated Quran verses or
attributed translations.

## Storage and learning materials
Firebase Storage is not currently configured in this project. Lesson editors support
descriptions, objectives, Arabic text, glosses, examples, exercises, and URL fields for
materials/video. Uploading files is not enabled; configure Firebase Storage and add upload
rules before exposing file uploads.
Teacher Dashboard, Teacher Profile (saved to users/{uid}) and the student Profile (real progress) are all live.

## Platforms
Firebase is configured for **Android only** (lib/firebase_options.dart). To run on Chrome/web, run
`dart pub global activate flutterfire_cli` then `flutterfire configure --project=online-quran-system` (tick Web).

## Firebase Console checklist
1. Authentication > Sign-in method > Email/Password = ON
2. Firestore Database created
3. `firebase deploy --only firestore`

## Setup after code changes
1. Deploy Firestore rules and indexes: `firebase deploy --only firestore:rules,firestore:indexes`
2. Set an existing admin profile in `users/{uid}` to `role: admin`, `status: active` using
   the trusted Firebase Console/admin process.
3. Use that admin account to approve teacher accounts, create courses, assign active teachers,
   and review lessons; or run `tools/seed.js` with a private service-account key.
4. Verify with two accounts: an active admin and a teacher whose profile is active and assigned
   to a course. Test student reads with a student account.
5. Course deletion removes lesson documents in bounded batches; the course is marked as deleting
   first so the deployed rules can prevent concurrent lesson writes.

Run `flutter analyze` and `flutter test` after installing the Flutter SDK and dependencies.
