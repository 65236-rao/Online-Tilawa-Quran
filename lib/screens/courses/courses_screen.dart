import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/backend/backend.dart';
import '../../services/backend/course_mapper.dart';
import '../../widgets/course_card.dart';
import '../../widgets/section_title.dart';
import 'course_details_screen.dart';
import '../learning/public_learning_screen.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  final TextEditingController _searchController = TextEditingController();

  String _selectedCategory = 'All';

  List<Course> _remote = [];
  bool _loading = true;
  String? _loadError;
  StreamSubscription<List<Map<String, dynamic>>>? _coursesSubscription;

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    await _coursesSubscription?.cancel();
    setState(() {
      _loading = true;
      _loadError = null;
    });

    try {
      _coursesSubscription = Backend.instance.courses.watchPublished().listen(
        (rows) {
          if (!mounted) return;
          final courses = rows.map(courseFromMap).toList();
          setState(() {
            _remote = courses;
            if (_selectedCategory != 'All' &&
                !courses.any(
                  (course) => course.category == _selectedCategory,
                )) {
              _selectedCategory = 'All';
            }
            _loading = false;
            _loadError = null;
          });
        },
        onError: (Object error) {
          if (!mounted) return;
          setState(() {
            _loading = false;
            _loadError = 'Unable to load courses. Please check your connection and try again.';
          });
        },
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = 'Unable to load courses. Please check your connection and try again.';
      });
    }
  }

  List<Course> get _all => _remote;

  List<String> get _categories => [
    'All',
    ...{for (final c in _all) c.category},
  ];

  List<Course> get _filteredCourses {
    final query = _searchController.text.trim().toLowerCase();

    return _all.where((course) {
      final matchesCategory =
          _selectedCategory == 'All' || course.category == _selectedCategory;

      final matchesSearch =
          query.isEmpty ||
          course.title.toLowerCase().contains(query) ||
          course.description.toLowerCase().contains(query) ||
          course.instructor.toLowerCase().contains(query);

      return matchesCategory && matchesSearch;
    }).toList();
  }

  @override
  void dispose() {
    _coursesSubscription?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final courses = _filteredCourses;

    return Scaffold(
      backgroundColor: appCream,
      appBar: AppBar(
        backgroundColor: appCream,
        foregroundColor: appInk,
        elevation: 0,
        title: const Text(
          'Explore Courses',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.push<void>(
              context,
              MaterialPageRoute(builder: (_) => const PublicLearningScreen()),
            ),
            icon: const Icon(Icons.school_outlined),
            label: const Text('Free lessons'),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1040),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _buildWelcomeBanner(),
                const SizedBox(height: 26),
                const SectionTitle(
                  title: 'Find your next lesson',
                  subtitle: 'Learn at your own pace, one step at a time.',
                ),
                const SizedBox(height: 16),
                _buildSearchField(),
                const SizedBox(height: 16),
                _buildCategoryFilters(),
                const SizedBox(height: 22),
                SectionTitle(
                  title: 'Available courses',
                  subtitle: _loading
                      ? 'Loading courses...'
                      : '${courses.length} courses to explore',
                ),
                const SizedBox(height: 14),

                if (_loading)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(35),
                      child: CircularProgressIndicator(color: appEmerald),
                    ),
                  )
                else if (_loadError != null)
                  _buildErrorState()
                else if (courses.isEmpty)
                  _buildEmptyState()
                else
                  ...courses.map(
                    (course) => Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: CourseCard(
                        course: course,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  CourseDetailsScreen(course: course),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeBanner() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: appEmerald,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Assalamu Alaikum',
                  style: TextStyle(
                    color: appGold,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Grow your connection\nwith the Holy Quran',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    height: 1.3,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Choose a course and begin your learning journey.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const Icon(Icons.menu_book_rounded, color: appGold, size: 58),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: 'Search courses or instructors...',
        prefixIcon: const Icon(Icons.search_rounded, color: appEmerald),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFEAE8DF)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFEAE8DF)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: appEmerald, width: 1.5),
        ),
      ),
    );
  }

  Widget _buildCategoryFilters() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _categories.map((category) {
          final isSelected = category == _selectedCategory;

          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ChoiceChip(
              label: Text(category),
              selected: isSelected,
              onSelected: (_) {
                setState(() {
                  _selectedCategory = category;
                });
              },
              selectedColor: appEmerald,
              backgroundColor: Colors.white,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : appInk,
                fontWeight: FontWeight.w600,
              ),
              side: BorderSide(
                color: isSelected ? appEmerald : const Color(0xFFEAE8DF),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              showCheckmark: false,
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEAE8DF)),
      ),
      child: const Column(
        children: [
          Icon(Icons.search_off_rounded, size: 46, color: appMuted),
          SizedBox(height: 12),
          Text(
            'No courses found',
            style: TextStyle(
              color: appInk,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Try another search or choose a different category.',
            textAlign: TextAlign.center,
            style: TextStyle(color: appMuted, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEAE8DF)),
      ),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_rounded, size: 46, color: appMuted),
          const SizedBox(height: 12),
          const Text(
            'Could not load courses',
            style: TextStyle(
              color: appInk,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _loadError!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: appMuted, height: 1.5),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: _loadCourses,
            icon: const Icon(Icons.refresh),
            label: const Text('Try Again'),
            style: ElevatedButton.styleFrom(
              backgroundColor: appEmerald,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
