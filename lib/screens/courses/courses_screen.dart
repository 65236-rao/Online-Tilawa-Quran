import 'package:flutter/material.dart';

import '../../services/api/api_courses_service.dart';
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

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });

    try {
      final maps = await ApiCoursesService.instance.getPublishedCourses();
      final courses = maps.map(courseFromMap).toList();

      if (!mounted) return;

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
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final courses = _filteredCourses;

    final canPop = Navigator.of(context).canPop();
    return Scaffold(
      backgroundColor: appCream,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1040),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                Row(
                  children: [
                    if (canPop)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: IconButton(
                          tooltip: 'Back',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: const Icon(
                            Icons.arrow_back,
                            color: appEmerald,
                          ),
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                      ),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Assalamu Alaikum',
                            style: TextStyle(color: appMuted, fontSize: 13),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Explore Courses',
                            style: TextStyle(
                              color: appInk,
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildSearchField(),
                const SizedBox(height: 14),
                _buildCategoryFilters(),
                const SizedBox(height: 14),
                _buildWelcomeBanner(),
                const SizedBox(height: 20),
                Text(
                  _loading
                      ? 'Loading courses...'
                      : 'Available courses (${courses.length})',
                  style: const TextStyle(
                    color: appInk,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),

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
                      padding: const EdgeInsets.only(bottom: 12),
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
    return Material(
      color: appEmerald,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.push<void>(
          context,
          MaterialPageRoute(builder: (_) => const PublicLearningScreen()),
        ),
        child: const Padding(
          padding: EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: appGold,
                child: Icon(Icons.play_arrow_rounded, color: appEmerald),
              ),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Free lessons',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Start learning without enrolling',
                      style: TextStyle(color: Colors.white, fontSize: 11),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: 'Find your next lesson',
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
              shape: const StadiumBorder(),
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
