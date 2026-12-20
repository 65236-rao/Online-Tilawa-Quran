import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'services/firebase/fb.dart';

import 'screens/admin/admin_courses_screen.dart';
import 'screens/admin/admin_enrollments_screen.dart';
import 'screens/auth/account_screen.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/student/student_results_screen.dart';
import 'screens/student/student_my_courses_screen.dart';
import 'screens/learning/public_learning_screen.dart';
import 'screens/quran/surah_list_screen.dart';
import 'screens/splash/splash_screen.dart';
import 'screens/teacher/teacher_assignments_screen.dart';
import 'screens/teacher/teacher_courses_screen.dart';
import 'screens/teacher/teacher_dashboard_screen.dart';
import 'screens/teacher/teacher_progress_screen.dart';
import 'screens/welcome/welcome_screen.dart';
import 'services/api/api_auth_service.dart';
import 'services/user_state_service.dart';
import 'theme/app_brand.dart';
import 'theme/app_theme.dart';
import 'theme/brand_mark.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Wait until Firebase has restored a saved login (if any).
  try {
    await FirebaseAuth.instance
        .authStateChanges()
        .first
        .timeout(const Duration(seconds: 5));
    // Sessions from before the security rules need their uid link.
    final prefs = await SharedPreferences.getInstance();
    await Fb.ensureUidMap(int.tryParse(prefs.getString('api_user_id') ?? '') ?? 0);
  } catch (_) {}
  runApp(const MyApp());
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
  bool _isGuest = true;
  String? _role;

  @override
  void initState() {
    super.initState();
    _loadAuthState();
  }

  Future<void> _loadAuthState() async {
    final role = await ApiAuthService.instance.getCurrentRole();

    debugPrint('🔐 [Main] _loadAuthState: loaded role=$role');

    if (!mounted) return;

    final hasRole = role != null && role.isNotEmpty;
    setState(() {
      _role = hasRole ? role : null;
      _isGuest = !hasRole;
      _stage = _isGuest ? _Stage.welcome : _Stage.app;
    });
  }

  Future<void> _enterApp({int index = 0, bool guest = false}) async {
    UserStateService.instance.setWelcomeSeen();
    if (guest) {
      setState(() {
        _appIndex = index;
        _isGuest = true;
        _role = null;
        _stage = _Stage.app;
      });
    } else {
      final role = await ApiAuthService.instance.getCurrentRole();
      debugPrint('🔐 [Main] _enterApp: loaded role=$role');
      if (!mounted) return;
      // If no role found after login, treat as guest
      final hasRole = role != null && role.isNotEmpty;
      setState(() {
        _appIndex = index;
        _isGuest = !hasRole;
        _role = hasRole ? role : null;
        _stage = _Stage.app;
      });
    }
  }

  Future<void> _signOut() async {
    await ApiAuthService.instance.logout();
    UserStateService.instance.setRememberedEmail('');
    if (!mounted) return;
    setState(() {
      _role = null;
      _isGuest = true;
      _appIndex = 0;
      _stage = _Stage.welcome;
    });
  }

  @override
  Widget build(BuildContext context) {
    switch (_stage) {
      case _Stage.splash:
        return SplashScreen(onDone: _loadAuthState);
      case _Stage.welcome:
        return WelcomeScreen(
          onEnterApp: () => _enterApp(guest: true),
          onAuthenticated: () => _enterApp(),
          onReadQuran: () => _enterApp(index: 0, guest: true),
        );
      case _Stage.app:
        return MainShell(
          initialIndex: _appIndex,
          isGuest: _isGuest,
          role: _role ?? 'student',
          onSignOut: _signOut,
          onOpenSignIn: _openSignIn,
        );
    }
  }

  Future<void> _openSignIn() async {
    final signedIn = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute<bool>(builder: (_) => const AuthScreen()));
    if (signedIn == true) {
      final role = await ApiAuthService.instance.getCurrentRole();
      debugPrint('🔐 [Main] _openSignIn: got role=$role after login');
      if (!mounted) return;
      final hasRole = role != null && role.isNotEmpty;
      setState(() {
        _role = hasRole ? role : null;
        _isGuest = !hasRole;
      });
    }
  }
}

enum _UserRole { student, teacher, admin }

class MainShell extends StatefulWidget {
  final int initialIndex;
  final bool isGuest;
  final String role;
  final Future<void> Function() onSignOut;
  final VoidCallback onOpenSignIn;

  const MainShell({
    super.key,
    this.initialIndex = 0,
    required this.isGuest,
    required this.role,
    required this.onSignOut,
    required this.onOpenSignIn,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late bool _isGuest;
  late int _index;

  late final Widget _home = HomeScreen(
    onOpenQuranTab: () => setState(() => _index = 1),
    onOpenCoursesTab: () => setState(() => _index = 2),
    onOpenResultsTab: () => setState(() => _index = 3),
  );
  final Widget _results = const StudentResultsScreen(asTab: true);

  Widget get _quran =>
      SurahListScreen(showSignIn: _isGuest, onSignIn: widget.onOpenSignIn);
  final Widget _courses = const StudentMyCoursesScreen(asTab: true);
  Widget get _publicLearning =>
      PublicLearningScreen(onSignIn: widget.onOpenSignIn);
  final Widget _teacher = const TeacherDashboardScreen();
  final Widget _teacherCourses = const TeacherCoursesScreen();
  final Widget _teacherStudents = const TeacherProgressScreen();
  final Widget _teacherTasks = const TeacherAssignmentsScreen();
  final Widget _admin = const AdminEnrollmentsScreen();
  final Widget _adminApprovals = const AdminApprovalsScreen();
  final Widget _adminCourses = const AdminCoursesScreen();
  final Widget _adminProgress = const AdminProgressScreen();

  late final Widget _account = AccountScreen(
    role: widget.role,
    onSignOut: widget.onSignOut,
  );

  @override
  void initState() {
    super.initState();
    _isGuest = widget.isGuest;
    _index = widget.initialIndex;
    debugPrint('🔐 [MainShell] initState: widget.role=${widget.role}, widget.isGuest=${widget.isGuest}');
  }

  @override
  void didUpdateWidget(covariant MainShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isGuest != widget.isGuest || oldWidget.role != widget.role) {
      setState(() {
        _isGuest = widget.isGuest;
        // _index might need reset if tabs change, but keep current for now
      });
      debugPrint('🔐 [MainShell] didUpdateWidget: widget.role=${widget.role}, widget.isGuest=${widget.isGuest}');
    }
  }

  _UserRole _parseRole(String role) {
    switch (role) {
      case 'teacher':
        return _UserRole.teacher;
      case 'admin':
        return _UserRole.admin;
      default:
        return _UserRole.student;
    }
  }

  List<Widget> get _pages {
    if (_isGuest) return [_quran, _publicLearning];

    final role = _parseRole(widget.role);
    switch (role) {
      case _UserRole.student:
        return [_home, _quran, _courses, _results, _account];

      case _UserRole.teacher:
        return [_teacher, _teacherCourses, _teacherStudents, _teacherTasks, _account];

      case _UserRole.admin:
        debugPrint('🔐 [MainShell] _pages: returning admin pages (AdminEnrollmentsScreen)');
        return [_admin, _adminApprovals, _adminCourses, _adminProgress, _account];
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

    final role = _parseRole(widget.role);
    switch (role) {
      case _UserRole.student:
        return const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.book_outlined),
            selectedIcon: Icon(Icons.book),
            label: 'Quran',
          ),
          NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school),
            label: 'Courses',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Results',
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
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school),
            label: 'Courses',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups),
            label: 'Students',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment),
            label: 'Tasks',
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
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Overview',
          ),
          NavigationDestination(
            icon: Icon(Icons.check_circle_outline),
            selectedIcon: Icon(Icons.check_circle),
            label: 'Approvals',
          ),
          NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school),
            label: 'Courses',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Progress',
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
            },
            destinations: destinations,
          ),
        );
      },
    );
  }
}
