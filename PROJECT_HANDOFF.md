# Tilawa Quran App: project handoff

Flutter + Firebase app (Quran reader in Arabic / English / Urdu, audio recitation,
courses, assignments, quizzes, teacher tools). Dart package name is still
`online_quran_flutter` (renaming it would touch every test import). The visible
app name is **Tilawa** and is defined in one place: `lib/theme/app_brand.dart`.

## Design system (from the NOOR reference image)
- `lib/theme/app_theme.dart`: palette (emerald #0B563F, ivory #F6F3E9, gold #D8B85E) + ThemeData
- `lib/theme/ornaments.dart`: drawn-in-code ornaments: mosque skyline, crescent, gold corner
  geometry, 8-point star badge, arch logo, open Quran on a stand
- `lib/widgets/section_title.dart` and the teacher dashboard colour constants were aligned to the same palette

## Startup flow
`main.dart` -> `_Root`: Splash -> Welcome (first launch only) -> main app.
Signed-in users and returning users skip Welcome. **Guests keep full Quran access**
("Continue as Guest"). The welcome flag and the optional remembered *email* (never a
password) are stored in SharedPreferences via `UserStateService`.

## Reference screens: where they live
1. Splash: `screens/splash/splash_screen.dart`
2. Welcome: `screens/welcome/welcome_screen.dart`
3. Login / Register: `screens/auth/auth_screen.dart` (Account tab uses it too)
4. Home: `screens/home/home_screen.dart`
5. Surah list: `screens/quran/surah_list_screen.dart`
6. Reader: `screens/quran/surah_reader_screen.dart`
7. Bookmarks: `screens/quran/bookmarks_screen.dart`
8. Teacher dashboard: `screens/teacher/teacher_dashboard_screen.dart`

## Home: Continue Reading card (verified in code)
Reads `UserStateService.lastSurah/lastVerse` and the surah from `QuranRepository`.
Shows CONTINUE READING, Arabic name + transliteration, "Surah N, Ayah X of Y", a circular
ring = X / Y, and a gold "Resume Reading" button. With no saved position it shows
"START READING" for Al-Fatihah. Nothing is hardcoded. The reader still saves the position
(debounced while scrolling and on dispose) through `setLastRead`.

## Daily Goal
`UserStateService.readToday` counts ayahs as the reader moves forward in a surah (jumps are
capped at 10 per save so skipping ahead is not counted). Goal = 10 ayahs. Resets each day.

## Known gaps / honest notes
- **Not compiled or analysed by the author of these changes** (no Flutter SDK was available).
  Run `dart format .`, `flutter analyze`, `flutter test` and fix anything reported.
- Google / Apple sign-in buttons are intentionally NOT shown: they are not configured.
- Reader audio bar has previous / play-pause / next and an ayah progress bar. There is no
  time-based seek bar: `RecitationService` plays one verse at a time and exposes no position.
- Bookmarks do not store a save date, so none is displayed.
- Welcome onboarding dots are decorative (one page).
- Illustrations (mosque, open Quran, ornaments) are drawn in code and will differ from the
  artwork in the reference image.
- Firebase is configured for Android only (`lib/firebase_options.dart`).
- Teacher stats are real Firestore data; there is no class-schedule data, so "Today's classes"
  was replaced by "Your Courses".
- Still to do before Play Store: new `applicationId` (currently com.example.*), release signing,
  licence review of the Quran text, translations and audio source.
