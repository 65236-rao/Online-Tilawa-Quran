import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'screens/admin/admin_enrollments_screen.dart';
import 'screens/auth/account_screen.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/courses/courses_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/learning/public_learning_screen.dart';
import 'screens/quran/surah_list_screen.dart';
import 'screens/splash/splash_screen.dart';
import 'screens/teacher/teacher_hub_screen.dart';
import 'screens/welcome/welcome_screen.dart';
import 'services/auth_service.dart';
import 'services/backend/backend.dart';
import 'services/quran_repository.dart';
import 'services/recitation_service.dart';
import 'services/user_state_service.dart';
import 'theme/app_brand.dart';
import 'theme/app_theme.dart';
import 'theme/brand_mark.dart';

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
  int _appIndex = 0;

  Future<void> _afterSplash() async {
    final user = AuthService.instance.currentUser;
    final isGuest = user == null;

    final seen = UserStateService.instance.welcomeSeen || user != null;

    if (!mounted) return;

    setState(() {
      _isGuest = isGuest;
      _stage = seen ? _Stage.app : _Stage.welcome;
    });
  }

  bool _isGuest = true;

  void _enterApp({int index = 0, bool guest = false}) {
    UserStateService.instance.setWelcomeSeen();
    setState(() {
      _appIndex = index;
      _isGuest = guest;
      _stage = _Stage.app;
    });
  }

  @override
  Widget build(BuildContext context) {
    switch (_stage) {
      case _Stage.splash:
        return SplashScreen(onDone: _afterSplash);
      case _Stage.welcome:
        return WelcomeScreen(
          onEnterApp: () => _enterApp(guest: true),
          onAuthenticated: () => _enterApp(),
          onReadQuran: () => _enterApp(index: 0, guest: true),
        );
      case _Stage.app:
        return MainShell(initialIndex: _appIndex, isGuest: _isGuest);
    }
  }
}

enum _UserRole { student, teacher, admin }

class MainShell extends StatefulWidget {
  final int initialIndex;
  final bool isGuest;
  const MainShell({super.key, this.initialIndex = 0, this.isGuest = false});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  _UserRole _role = _UserRole.student;
  bool _roleLoaded = false;
  late bool _isGuest;
  late int _index;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<Map<String, dynamic>?>? _profileSub;

  late final Widget _home = HomeScreen(
    onOpenQuranTab: () => setState(() => _index = 1),
    onOpenCoursesTab: () => setState(() => _index = 2),
  );

  Widget get _quran =>
      SurahListScreen(showSignIn: _isGuest, onSignIn: _openSignIn);
  final Widget _courses = const CoursesScreen();
  final Widget _publicLearning = const PublicLearningScreen();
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
    _isGuest = widget.isGuest;
    _index = widget.initialIndex;

    _authSub = AuthService.instance.userChanges.listen(_refreshRole);

    _refreshRole(AuthService.instance.currentUser);
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _profileSub?.cancel();
    super.dispose();
  }

  Future<void> _refreshRole(User? user) async {
    await _profileSub?.cancel();
    if (!mounted) return;

    if (user == null) {
      setState(() {
        _role = _UserRole.student;
        _isGuest = true;
        _index = 0;
        _roleLoaded = true;
      });
      return;
    }

    setState(() => _roleLoaded = false);
    _profileSub = Backend.instance.users
        .watchProfile(user.uid)
        .listen(
          (profile) {
            if (!mounted || AuthService.instance.currentUser?.uid != user.uid) {
              return;
            }

            final role = switch (profile?['role']) {
              'student' => _UserRole.student,
              'teacher' => _UserRole.teacher,
              'admin' => _UserRole.admin,
              _ => null,
            };

            if (profile == null ||
                profile['status'] != 'active' ||
                role == null) {
              setState(() {
                _role = _UserRole.student;
                _isGuest = true;
                _index = 0;
                _roleLoaded = true;
              });
              unawaited(AuthService.instance.signOut());
              return;
            }

            setState(() {
              if (_role != role || _isGuest) _index = 0;
              _role = role;
              _isGuest = false;
              _roleLoaded = true;
            });
          },
          onError: (Object error, StackTrace stackTrace) {
            debugPrint('Could not validate Firebase account status: $error');
            if (!mounted || AuthService.instance.currentUser?.uid != user.uid) {
              return;
            }
            setState(() {
              _role = _UserRole.student;
              _isGuest = true;
              _index = 0;
              _roleLoaded = true;
            });
          },
        );
  }

  Future<void> _openSignIn() async {
    final signedIn = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute<bool>(builder: (_) => const AuthScreen()));
    if (signedIn == true) {
      await _refreshRole(AuthService.instance.currentUser);
    }
  }

  List<Widget> get _pages {
    if (_isGuest) return [_quran, _publicLearning];

    switch (_role) {
      case _UserRole.student:
        return [_home, _quran, _courses, _account];

      case _UserRole.teacher:
        return [_teacher, _quran, _account];

      case _UserRole.admin:
        return [_admin, _quran, _account];
    }
  }

  List<NavigationDestination> get _destinations {
    if (_isGuest) {
      return const [
        NavigationDestination(
          icon: Icon(Icons.auto_stories_outlined),
          selectedIcon: Icon(Icons.auto_stories),
          label: 'Quran',
        ),
        NavigationDestination(
          icon: Icon(Icons.school_outlined),
          selectedIcon: Icon(Icons.school),
          label: 'Learn',
        ),
      ];
    }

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
            icon: Icon(Icons.auto_stories_outlined),
            selectedIcon: Icon(Icons.auto_stories),
            label: 'Quran',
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
            icon: Icon(Icons.auto_stories_outlined),
            selectedIcon: Icon(Icons.auto_stories),
            label: 'Quran',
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

    final railDestinations = destinations
        .map(
          (destination) => NavigationRailDestination(
            icon: destination.icon,
            selectedIcon: destination.selectedIcon ?? destination.icon,
            label: Text(destination.label),
          ),
        )
        .toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 900;
        final content = IndexedStack(
          index: _index.clamp(0, pages.length - 1),
          children: pages,
        );

        if (isDesktop) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  backgroundColor: AppColors.emerald,
                  selectedIndex: _index.clamp(0, railDestinations.length - 1),
                  onDestinationSelected: (i) {
                    setState(() => _index = i);
                    if (i == destinations.length - 1) {
                      _refreshRole(AuthService.instance.currentUser);
                    }
                  },
                  labelType: NavigationRailLabelType.all,
                  minWidth: 92,
                  selectedIconTheme: const IconThemeData(color: AppColors.gold),
                  unselectedIconTheme: const IconThemeData(
                    color: Colors.white70,
                  ),
                  selectedLabelTextStyle: const TextStyle(
                    color: AppColors.gold,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                  unselectedLabelTextStyle: const TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                  leading: Padding(
                    padding: const EdgeInsets.only(top: 14, bottom: 18),
                    child: Column(
                      children: [
                        const TilawaBrandMark(size: 44, onDark: true),
                        const SizedBox(height: 6),
                        const Text(
                          'TILAWA',
                          style: TextStyle(
                            color: AppColors.goldSoft,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                  destinations: railDestinations,
                ),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1440),
                      child: content,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          body: content,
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
      },
    );
  }
}
