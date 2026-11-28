
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'sport_drills_screen.dart';
import '../../core/theme/app_colors.dart';
import 'exercise_detail_screen.dart';

class WorkoutsScreen extends StatefulWidget {
  const WorkoutsScreen({super.key});

  @override
  State<WorkoutsScreen> createState() => _WorkoutsScreenState();
}

class _WorkoutsScreenState extends State<WorkoutsScreen> {
  final TextEditingController searchController = TextEditingController();

  String selectedCategory = 'All';
  String searchQuery = '';

  bool _isProfileLoading = true;

  List<String> _selectedSports = [];
  List<String> _selectedGoals = [];

  String _fitnessLevel = 'Beginner';
  String _trainingExperience = 'Just Starting';
  String _trainingTime = '10–15 Minutes';

  final List<String> categories = [
    'All',
    'Strength',
    'Core',
    'Lower Body',
    'Upper Body',
  ];

  final List<Map<String, dynamic>> exercises = [
    {
      'name': 'Bodyweight Squat',
      'category': 'Lower Body',
      'difficulty': 'Beginner',
      'duration': '10 min',
      'muscles': 'Quads • Glutes',
      'icon': Icons.accessibility_new_rounded,
      'description':
      'Build lower-body strength with controlled squatting movements.',
      'sports': ['Football', 'Basketball', 'Cricket', 'General Fitness'],
      'goals': ['Build Strength', 'Build Muscle', 'Athletic Performance'],
    },
    {
      'name': 'Push-Up',
      'category': 'Upper Body',
      'difficulty': 'Beginner',
      'duration': '10 min',
      'muscles': 'Chest • Triceps',
      'icon': Icons.fitness_center_rounded,
      'description':
      'Develop upper-body strength using your own bodyweight.',
      'sports': [
        'Football',
        'Cricket',
        'Basketball',
        'Badminton',
        'Tennis',
        'Volleyball',
        'General Fitness',
      ],
      'goals': ['Build Strength', 'Build Muscle', 'Athletic Performance'],
    },
    {
      'name': 'Walking Lunges',
      'category': 'Lower Body',
      'difficulty': 'Intermediate',
      'duration': '12 min',
      'muscles': 'Quads • Glutes',
      'icon': Icons.directions_walk_rounded,
      'description':
      'Improve leg strength, balance and movement control.',
      'sports': [
        'Football',
        'Basketball',
        'Badminton',
        'Tennis',
        'Volleyball',
      ],
      'goals': [
        'Build Strength',
        'Improve Flexibility',
        'Athletic Performance',
      ],
    },
    {
      'name': 'Plank Hold',
      'category': 'Core',
      'difficulty': 'Beginner',
      'duration': '5 min',
      'muscles': 'Abs • Core',
      'icon': Icons.timer_rounded,
      'description':
      'Strengthen your core through a stable isometric hold.',
      'sports': [
        'Football',
        'Cricket',
        'Basketball',
        'Badminton',
        'Tennis',
        'Volleyball',
        'General Fitness',
      ],
      'goals': [
        'Build Strength',
        'Improve Stamina',
        'Athletic Performance',
      ],
    },
    {
      'name': 'Shoulder Press',
      'category': 'Upper Body',
      'difficulty': 'Intermediate',
      'duration': '12 min',
      'muscles': 'Shoulders • Triceps',
      'icon': Icons.sports_gymnastics_rounded,
      'description':
      'Build shoulder strength with controlled pressing movements.',
      'sports': ['Cricket', 'Volleyball', 'Basketball', 'General Fitness'],
      'goals': ['Build Strength', 'Build Muscle'],
    },
    {
      'name': 'Bicep Curl',
      'category': 'Strength',
      'difficulty': 'Beginner',
      'duration': '10 min',
      'muscles': 'Biceps • Forearms',
      'icon': Icons.fitness_center_rounded,
      'description':
      'Train your biceps with controlled elbow flexion.',
      'sports': ['General Fitness', 'Cricket'],
      'goals': ['Build Strength', 'Build Muscle'],
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadUserPreferences();
  }

  Future<void> _loadUserPreferences() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) return;

      final document = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final data = document.data();

      if (data != null && mounted) {
        setState(() {
          _selectedSports = List<String>.from(
            data['selectedSports'] ?? [],
          );

          _selectedGoals = List<String>.from(
            data['selectedGoals'] ?? [],
          );

          _fitnessLevel = data['fitnessLevel'] ?? 'Beginner';
          _trainingExperience =
              data['trainingExperience'] ?? 'Just Starting';
          _trainingTime = data['trainingTime'] ?? '10–15 Minutes';
        });
      }
    } catch (e) {
      debugPrint('Profile preferences error: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isProfileLoading = false;
        });
      }
    }
  }

  int get _levelValue {
    switch (_fitnessLevel) {
      case 'Advanced':
        return 3;
      case 'Intermediate':
        return 2;
      default:
        return 1;
    }
  }

  int get _availableMinutes {
    switch (_trainingTime) {
      case '20–30 Minutes':
        return 30;
      case '30–45 Minutes':
        return 45;
      case '45–60 Minutes':
        return 60;
      case '60+ Minutes':
        return 90;
      default:
        return 15;
    }
  }

  int _difficultyValue(String difficulty) {
    switch (difficulty) {
      case 'Advanced':
        return 3;
      case 'Intermediate':
        return 2;
      default:
        return 1;
    }
  }

  int _recommendationScore(Map<String, dynamic> exercise) {
    int score = 0;

    final exerciseSports =
    List<String>.from(exercise['sports'] ?? []);

    final exerciseGoals =
    List<String>.from(exercise['goals'] ?? []);

    if (_selectedSports.any(
          (sport) => exerciseSports.contains(sport),
    )) {
      score += 4;
    }

    if (_selectedGoals.any(
          (goal) => exerciseGoals.contains(goal),
    )) {
      score += 4;
    }

    final difficulty = _difficultyValue(
      exercise['difficulty'] as String,
    );

    if (difficulty <= _levelValue) {
      score += 2;
    }

    final duration = int.tryParse(
      (exercise['duration'] as String).split(' ').first,
    ) ??
        10;

    if (duration <= _availableMinutes) {
      score += 2;
    }

    if (_trainingExperience == 'Just Starting' &&
        difficulty == 1) {
      score += 1;
    }

    return score;
  }

  List<Map<String, dynamic>> get filteredExercises {
    final results = exercises.where((exercise) {
      final matchesCategory = selectedCategory == 'All' ||
          exercise['category'] == selectedCategory;

      final matchesSearch = exercise['name']
          .toString()
          .toLowerCase()
          .contains(searchQuery.toLowerCase());

      return matchesCategory && matchesSearch;
    }).toList();

    results.sort((a, b) {
      return _recommendationScore(b).compareTo(
        _recommendationScore(a),
      );
    });

    return results;
  }

  List<Map<String, dynamic>> get recommendedExercises {
    return filteredExercises.take(3).toList();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
              sliver: SliverToBoxAdapter(
                child: _buildHeader(),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: _buildSearchBar(),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.only(top: 24),
              sliver: SliverToBoxAdapter(
                child: _buildCategories(),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 25, 20, 10),
              sliver: SliverToBoxAdapter(
                child: _buildPersonalizedSection(),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              sliver: SliverToBoxAdapter(
                child: _buildResultsHeader(),
              ),
            ),
            if (filteredExercises.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _buildEmptyState(),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                        (context, index) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _buildExerciseCard(
                          filteredExercises[index],
                        ),
                      );
                    },
                    childCount: filteredExercises.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              height: 42,
              width: 42,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.fitness_center_rounded,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'PULSE',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
              ),
            ),
            const Spacer(),
            const Text(
              'EXERCISE LIBRARY',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 9,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
        const SizedBox(height: 30),
        const Text(
          'Find your next\nchallenge.',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 32,
            height: 1.2,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Explore exercises and build a stronger version of yourself.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 54,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: TextField(
        controller: searchController,
        onChanged: (value) {
          setState(() {
            searchQuery = value;
          });
        },
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 13,
        ),
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: 'Search exercises...',
          hintStyle: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: AppColors.textSecondary,
          ),
          suffixIcon: searchQuery.isNotEmpty
              ? IconButton(
            onPressed: () {
              searchController.clear();
              setState(() {
                searchQuery = '';
              });
            },
            icon: const Icon(
              Icons.close_rounded,
              color: AppColors.textSecondary,
            ),
          )
              : null,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }

  Widget _buildCategories() {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 9),
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = selectedCategory == category;

          return GestureDetector(
            onTap: () {
              setState(() {
                selectedCategory = category;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary
                    : AppColors.surface,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.divider,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                category,
                style: TextStyle(
                  color: isSelected
                      ? AppColors.background
                      : AppColors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPersonalizedSection() {
    if (_isProfileLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: CircularProgressIndicator(
            color: AppColors.primary,
          ),
        ),
      );
    }

    final recommendations = recommendedExercises;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.auto_awesome_rounded,
              color: AppColors.primary,
              size: 19,
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'PERSONALIZED FOR YOU',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.35),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _selectedSports.isEmpty
                    ? 'Your training profile'
                    : _selectedSports.join(' • '),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 9),
              _profileInfoRow(
                Icons.flag_rounded,
                _selectedGoals.isEmpty
                    ? 'Set your fitness goals'
                    : _selectedGoals.join(', '),
              ),
              const SizedBox(height: 7),
              _profileInfoRow(
                Icons.trending_up_rounded,
                '$_fitnessLevel • $_trainingTime daily',
              ),
              const SizedBox(height: 15),
              const Text(
                'Recommended exercises',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              if (recommendations.isEmpty)
                const Text(
                  'No matching exercises found.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                )
              else
                ...recommendations.map(
                      (exercise) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _buildRecommendationTile(exercise),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const SportDrillsScreen(),
                ),
              );
            },
            icon: const Icon(Icons.sports_rounded),
            label: const Text('Explore Sport-Specific Drills'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _profileInfoRow(IconData icon, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 15,
          color: AppColors.textSecondary,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRecommendationTile(
      Map<String, dynamic> exercise,
      ) {
    return GestureDetector(
      onTap: () => _showExerciseDetails(exercise),
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Row(
          children: [
            Icon(
              exercise['icon'] as IconData,
              color: AppColors.primary,
              size: 23,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exercise['name'] as String,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${exercise['difficulty']} • ${exercise['duration']}',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: AppColors.textSecondary,
              size: 13,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsHeader() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Explore Exercises',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Text(
          '${filteredExercises.length} exercises',
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildExerciseCard(Map<String, dynamic> exercise) {
    return GestureDetector(
      onTap: () => _showExerciseDetails(exercise),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          children: [
            Container(
              height: 76,
              width: 76,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(17),
              ),
              child: Icon(
                exercise['icon'] as IconData,
                color: AppColors.primary,
                size: 34,
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exercise['category'] as String,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    exercise['name'] as String,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    '${exercise['difficulty']} • ${exercise['duration']}',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    exercise['muscles'] as String,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: AppColors.textSecondary,
              size: 15,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.search_off_rounded,
              color: AppColors.primary,
              size: 48,
            ),
            const SizedBox(height: 15),
            const Text(
              'No exercises found',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 7),
            const Text(
              'Try another search or category.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showExerciseDetails(Map<String, dynamic> exercise) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ExerciseDetailScreen(
          exercise: exercise,
        ),
      ),
    );
  }
}
