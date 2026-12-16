import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'screens/admin/admin_enrollments_screen.dart';
import 'screens/auth/account_screen.dart';
import 'screens/courses/courses_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/quran/surah_list_screen.dart';
import 'screens/splash/splash_screen.dart';
import 'screens/teacher/teacher_hub_screen.dart';
import 'screens/welcome/welcome_screen.dart';
import 'services/api/api_auth_service.dart';
import 'services/auth_service.dart';
import 'services/backend/backend.dart';
import 'services/quran_repository.dart';
import 'services/recitation_service.dart';
import 'services/user_state_service.dart';
import 'theme/app_brand.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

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
    return ListenableBuilder(
      listenable: UserStateService.instance,
      builder: (context, _) => MaterialApp(
        title: AppBrand.fullName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: UserStateService.instance.themeMode,
        home: const _Root(),
      ),
    );
  }
}

enum _Stage { splash, welcome, app }

class _Root extends StatefulWidget {
  const _Root();

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  _Stage _stage = _Stage.splash;

  Future<void> _afterSplash() async {
    final apiRole = await ApiAuthService.instance.getCurrentRole();

    final seen =
        UserStateService.instance.welcomeSeen ||
        AuthService.instance.currentUser != null ||
        apiRole != null;

    if (!mounted) return;

    setState(() {
      _stage = seen ? _Stage.app : _Stage.welcome;
    });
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

enum _UserRole { student, teacher, admin }

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  _UserRole _role = _UserRole.student;
  bool _roleLoaded = false;
  int _index = 0;

  StreamSubscription<User?>? _authSub;

  late final Widget _home = HomeScreen(
    onOpenQuranTab: () => setState(() => _index = 1),
    onOpenCoursesTab: () => setState(() => _index = 2),
  );

  final Widget _quran = const SurahListScreen();
  final Widget _courses = const CoursesScreen();
  final Widget _teacher = const TeacherHubScreen();
  final Widget _admin = const AdminEnrollmentsScreen();

  late final Widget _account = AccountScreen(
    onRoleChanged: () {
      _refreshRole(AuthService.instance.currentUser);
    },
  );

  @override
  void initState() {
    super.initState();

    _authSub = AuthService.instance.userChanges.listen(_refreshRole);

    _refreshRole(AuthService.instance.currentUser);
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  Future<void> _refreshRole(User? user) async {
    var newRole = _UserRole.student;

    try {
      final apiRole = await ApiAuthService.instance.getCurrentRole();

      if (apiRole != null) {
        if (apiRole == 'admin') {
          newRole = _UserRole.admin;
        } else if (apiRole == 'teacher') {
          newRole = _UserRole.teacher;
        } else {
          newRole = _UserRole.student;
        }
      } else if (user != null) {
        try {
          final firebaseRole = await Backend.instance.users.myRole();

          if (firebaseRole == 'admin') {
            newRole = _UserRole.admin;
          } else if (firebaseRole == 'teacher') {
            newRole = _UserRole.teacher;
          }
        } catch (e) {
          debugPrint('Could not load Firebase role: $e');
        }
      }
    } catch (e) {
      debugPrint('Could not refresh user role: $e');
    }

    if (!mounted) return;

    setState(() {
      if (_role != newRole) {
        _role = newRole;
        _index = 0;
      }

      _roleLoaded = true;
    });
  }

  List<Widget> get _pages {
    switch (_role) {
      case _UserRole.student:
        return [_home, _quran, _courses, _account];

      case _UserRole.teacher:
        return [_teacher, _account];

      case _UserRole.admin:
        return [_admin, _account];
    }
  }

  List<NavigationDestination> get _destinations {
    switch (_role) {
      case _UserRole.student:
        return const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_stories_outlined),
            selectedIcon: Icon(Icons.auto_stories),
            label: 'Quran',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Courses',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ];

      case _UserRole.teacher:
        return const [
          NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school),
            label: 'Teacher',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ];

      case _UserRole.admin:
        return const [
          NavigationDestination(
            icon: Icon(Icons.admin_panel_settings_outlined),
            selectedIcon: Icon(Icons.admin_panel_settings),
            label: 'Admin',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_roleLoaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final pages = _pages;
    final destinations = _destinations;

    return Scaffold(
      body: IndexedStack(
        index: _index.clamp(0, pages.length - 1),
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index.clamp(0, destinations.length - 1),
        onDestinationSelected: (i) {
          setState(() => _index = i);

          if (i == destinations.length - 1) {
            _refreshRole(AuthService.instance.currentUser);
          }
        },
        destinations: destinations,
      ),
    );
  }
}
