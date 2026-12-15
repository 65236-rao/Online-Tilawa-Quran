# Latest applied UI update: Tilawa redesign (reference image)
- App renamed from the NOOR placeholder to **Tilawa** (`lib/theme/app_brand.dart`, Android label, web title/manifest, pubspec description).
- NEW lib/theme/app_theme.dart, app_brand.dart, ornaments.dart (emerald / ivory / gold design system).
- NEW Splash, Welcome and combined Login/Register screens; startup flow in main.dart (guest access kept).
- Home redesigned: greeting, data-driven Continue Reading card, Quick Access, Daily Goal, Learning list.
- Surah list: search, star badges, Last read highlight. Bookmarks: search + ornate rows.
- Reader: surah selector, bookmark-current-verse, bottom player (prev / play / next + progress), ornate verse markers, boxed translations. Playback logic untouched.
- Teacher dashboard: Manage button opens course manager, real Student Progress section.
- UserStateService: welcomeSeen, remembered email, daily reading counter.
- AuthService.isAvailable is now safe when Firebase is not initialised.
- Updated test/widget_test.dart for the new Home.

# Changes in this build

NEW
- Quran reader: 114 surahs, 6,236 verses; Arabic + English (Saheeh International) + Urdu (Maududi), offline.
- Surah list + filter, verse reader (bookmark, copy, text size, translation toggles), verse/translation search and "2:255" jump.
- Bookmarks and "Continue reading" (stored on device only).
- Bottom navigation: Home, Quran, Courses, Teacher, Profile. Teacher hub links the 6 existing teacher screens.
- Sources and licenses screen (attribution).
- Login (Firebase Authentication, email + password): sign up, sign in, password reset, email verification, sign out, delete account (Play requirement). Reading the Quran needs no account. Profile tab shows the account.
- Android: INTERNET permission, app label "Online Quran".
- lib/main.dart replaced (was the counter demo). Existing screens are unchanged.

NOT DONE (needs decisions / real devices)
- applicationId still com.example.online_quran_flutter (Play rejects it; needs new Firebase app + google-services.json).
- Release signing still uses the debug key (create a keystore; never lose it).
- No backend integration; no student/teacher roles yet. Courses/teacher/profile screens still use in-code sample data.
- Not compiled here: run `flutter pub get && flutter analyze && flutter test && flutter run`.

LICENSING TO CONFIRM BEFORE ANY PUBLIC RELEASE
- quran-json dataset is CC BY-SA 4.0 (package.json says CC-BY-4.0, its README/LICENSE say BY-SA): keep attribution; BY-SA may require sharing the data under the same license.
- Saheeh International and Maududi translations are third-party copyrighted works distributed via Tanzil; confirm their terms permit use in your app.

# Backend update
- Added Firestore backend (rules, indexes, API layer, seed + role scripts). See BACKEND.md.
- Connected: Courses list, Course details (enroll), Teacher attendance (load roster + save), profile creation on login.
- Course model now has an optional `id`.
- Run `flutter pub add cloud_firestore` before building (not compiled in the authoring environment).

# Recitation + account deletion
- NEW: Quran audio recitation (verse by verse, streamed from everyayah.com). Play/pause on every verse, "Play whole surah" headphones button, auto-advance and auto-scroll, 5 selectable reciters (Reading settings). Needs internet; text reading stays offline.
- Run `flutter pub add just_audio` before building.
- Delete account now also removes the user's profile, synced state and enrollments from Firestore.
- Confirm the audio terms of use before a public release.

# Teacher backend wiring + role gating
- NEW lib/services/backend/teacher_data.dart: loads the teacher's courses, enrolled students and assignments from Firestore in the screens' existing shape.
- Teacher My Courses, Students and Assignments now show live data (sample fallback); assignment status changes are saved.
- Teacher tab only shows for teacher/admin accounts; `--dart-define=SHOW_TEACHER=true` shows it to everyone.
- tools/seed.js takes the teacher UID so seeded courses belong to that teacher.
- Frontend zip (df232ed6) verified: older snapshot, every file already included here.

# Student assignments + quizzes
- NEW student screens (Home tab): My assignments (view, submit, see grade) and Quizzes (take, score, review).
- NEW Teacher > Quizzes: create / delete quizzes and view student scores.
- Backend: QuizzesApi, assignments.forCourses / mySubmission, submissions now merge (resubmit keeps grade), quiz attempts removed on account deletion.
- Firestore rules: quizzes + quizAttempts; students can no longer write their own grade; teachers can now grade (was blocked);
  FIXED reads of not-yet-existing enrollment/attempt docs (Enroll would have been denied).
- Frontend zip (df232ed6) had no login or quiz code; login was added earlier in this project.

# Removed all dummy data
- Teacher Dashboard, Teacher Profile, student Profile now use real data; Teacher My Courses / Students / Assignments / Attendance and the Courses tab no longer fall back to sample lists (they show empty states).
- Teacher profile edits are saved to Firestore (users/{uid}).
- Student profile shows real courses, lessons done, progress and quizzes taken.
