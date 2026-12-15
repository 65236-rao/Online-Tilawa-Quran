import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'screens/courses/courses_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/splash/splash_screen.dart';
import 'screens/welcome/welcome_screen.dart';
import 'theme/app_brand.dart';
import 'theme/app_theme.dart';
import 'screens/auth/account_screen.dart';
import 'screens/quran/surah_list_screen.dart';
import 'screens/teacher/teacher_hub_screen.dart';
import 'services/auth_service.dart';
import 'services/backend/backend.dart';
import 'services/backend/course_mapper.dart';
import 'services/quran_repository.dart';
import 'services/recitation_service.dart';
import 'services/user_state_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // A Firebase problem must not stop the whole app from opening.
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase initialization failed: $e');
  }

  await UserStateService.instance.init();
  await RecitationService.instance.init();

  runApp(const MyApp());

  // Warm up the Quran data in the background so the Quran tab opens fast.
  QuranRepository.instance.load().then<void>(
    (_) {},
    onError: (Object e) {
      debugPrint('Quran data preload failed: $e');
    },
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppBrand.fullName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const _Root(),
    );
  }
}

enum _Stage { splash, welcome, app }

/// Splash -> Welcome (first launch only) -> main app.
/// Guests can always go straight to the app; signed-in users skip Welcome.
class _Root extends StatefulWidget {
  const _Root();

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  _Stage _stage = _Stage.splash;

  void _afterSplash() {
    final seen =
        UserStateService.instance.welcomeSeen ||
        AuthService.instance.currentUser != null;
    setState(() => _stage = seen ? _Stage.app : _Stage.welcome);
  }

  void _enterApp() {
    UserStateService.instance.setWelcomeSeen();
    setState(() => _stage = _Stage.app);
  }

  @override
  Widget build(BuildContext context) {
    switch (_stage) {
      case _Stage.splash:
        return SplashScreen(onDone: _afterSplash);
      case _Stage.welcome:
        return WelcomeScreen(onEnterApp: _enterApp);
      case _Stage.app:
        return const MainShell();
    }
  }
}

/// Bottom-navigation shell that connects all screens.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

/// Run with `--dart-define=SHOW_TEACHER=true` to show the Teacher tab to
/// everyone (handy for demos). Normally only teacher/admin accounts see it.
const bool kShowTeacherToAll = bool.fromEnvironment('SHOW_TEACHER');

class _MainShellState extends State<MainShell> {
  int _index = 0;
  bool _isTeacher = kShowTeacherToAll;
  StreamSubscription<User?>? _authSub;

  late final Widget _home = HomeScreen(
    onOpenQuranTab: () => setState(() => _index = 1),
    onOpenCoursesTab: () => setState(() => _index = 2),
  );
  final Widget _quran = const SurahListScreen();
  final Widget _courses = const CoursesScreen();
  final Widget _teacher = const TeacherHubScreen();
  final Widget _account = const AccountScreen();

  @override
  void initState() {
    super.initState();
    _authSub = AuthService.instance.userChanges.listen(_refreshRole);
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  /// Reads the signed-in user's role from Firestore (users/{uid}.role).
  Future<void> _refreshRole(User? user) async {
    var teacher = kShowTeacherToAll;
    if (!teacher && user != null && backendReady) {
      try {
        final role = await Backend.instance.users.myRole();
        teacher = role == 'teacher' || role == 'admin';
      } catch (_) {}
    }
    if (!mounted || teacher == _isTeacher) return;
    setState(() {
      _isTeacher = teacher;
      if (_index >= _pageCount) _index = _pageCount - 1;
    });
  }

  int get _pageCount => _isTeacher ? 5 : 4;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      _home,
      _quran,
      _courses,
      if (_isTeacher) _teacher,
      _account,
    ];
    final index = _index.clamp(0, pages.length - 1).toInt();

    return Scaffold(
      // IndexedStack keeps each tab's state when switching tabs.
      body: IndexedStack(index: index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          const NavigationDestination(
            icon: Icon(Icons.auto_stories_outlined),
            selectedIcon: Icon(Icons.auto_stories),
            label: 'Quran',
          ),
          const NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Courses',
          ),
          if (_isTeacher)
            const NavigationDestination(
              icon: Icon(Icons.school_outlined),
              selectedIcon: Icon(Icons.school),
              label: 'Teacher',
            ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
