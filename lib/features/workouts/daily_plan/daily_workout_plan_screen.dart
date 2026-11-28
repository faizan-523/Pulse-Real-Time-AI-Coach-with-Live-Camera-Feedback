
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/theme/app_colors.dart';
import '../exercise_detail_screen.dart';

class DailyWorkoutPlanScreen extends StatefulWidget {
  const DailyWorkoutPlanScreen({super.key});

  @override
  State<DailyWorkoutPlanScreen> createState() =>
      _DailyWorkoutPlanScreenState();
}

class _DailyWorkoutPlanScreenState
    extends State<DailyWorkoutPlanScreen> {
  bool _isLoading = true;
  String? _error;
  Map<String, dynamic>? _plan;
  String _fitnessLevel = 'Beginner';

  final List<Map<String, dynamic>> _exerciseLibrary = [
    {
      'name': 'Bodyweight Squat',
      'category': 'Lower Body',
      'difficulty': 'Beginner',
      'duration': '10 min',
      'muscles': 'Quads • Glutes',
      'iconCodePoint': Icons.fitness_center_rounded.codePoint,
      'description': 'Build lower-body strength and improve stability.',
      'sports': ['Football', 'Basketball', 'Cricket', 'General Fitness'],
      'goals': ['Build Strength', 'Build Muscle', 'Athletic Performance'],
    },
    {
      'name': 'Push-Up',
      'category': 'Upper Body',
      'difficulty': 'Beginner',
      'duration': '10 min',
      'muscles': 'Chest • Triceps',
      'iconCodePoint': Icons.accessibility_new_rounded.codePoint,
      'description': 'Develop upper-body strength using your body weight.',
      'sports': [
        'Football', 'Cricket', 'Basketball',
        'Badminton', 'Tennis', 'Volleyball', 'General Fitness'
      ],
      'goals': ['Build Strength', 'Build Muscle', 'Athletic Performance'],
    },
    {
      'name': 'Walking Lunges',
      'category': 'Lower Body',
      'difficulty': 'Intermediate',
      'duration': '12 min',
      'muscles': 'Quads • Glutes',
      'iconCodePoint': Icons.directions_walk_rounded.codePoint,
      'description': 'Improve leg strength, balance and coordination.',
      'sports': [
        'Football', 'Basketball', 'Badminton', 'Tennis', 'Volleyball'
      ],
      'goals': [
        'Build Strength', 'Improve Flexibility', 'Athletic Performance'
      ],
    },
    {
      'name': 'Plank Hold',
      'category': 'Core',
      'difficulty': 'Beginner',
      'duration': '5 min',
      'muscles': 'Core • Abs',
      'iconCodePoint': Icons.timer_rounded.codePoint,
      'description': 'Strengthen your core and improve body stability.',
      'sports': [
        'Football', 'Cricket', 'Basketball',
        'Badminton', 'Tennis', 'Volleyball', 'General Fitness'
      ],
      'goals': ['Build Strength', 'Improve Stamina', 'Athletic Performance'],
    },
    {
      'name': 'Shoulder Press',
      'category': 'Upper Body',
      'difficulty': 'Intermediate',
      'duration': '12 min',
      'muscles': 'Shoulders • Triceps',
      'iconCodePoint': Icons.sports_gymnastics_rounded.codePoint,
      'description': 'Develop shoulder strength and upper-body control.',
      'sports': ['Cricket', 'Volleyball', 'Basketball', 'General Fitness'],
      'goals': ['Build Strength', 'Build Muscle'],
    },
    {
      'name': 'Bicep Curl',
      'category': 'Strength',
      'difficulty': 'Beginner',
      'duration': '10 min',
      'muscles': 'Biceps • Forearms',
      'iconCodePoint': Icons.fitness_center_rounded.codePoint,
      'description': 'Build arm strength and improve muscle endurance.',
      'sports': ['General Fitness', 'Cricket'],
      'goals': ['Build Strength', 'Build Muscle'],
    },
  ];

  String get _todayKey {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    _loadDailyPlan();
  }

  Future<void> _loadDailyPlan() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Please log in to view your daily plan.');
      }

      final userRef =
      FirebaseFirestore.instance.collection('users').doc(user.uid);

      final profileSnapshot = await userRef.get();
      final profile = profileSnapshot.data() ?? {};

      final sports = List<String>.from(
        profile['selectedSports'] ?? [],
      );

      final goals = List<String>.from(
        profile['selectedGoals'] ?? [],
      );

      _fitnessLevel = profile['fitnessLevel'] ?? 'Beginner';

      final planRef = userRef
          .collection('daily_workout_plans')
          .doc(_todayKey);

      final existingPlan = await planRef.get();

      if (existingPlan.exists) {
        _plan = existingPlan.data();
      } else {
        final newPlan = _generatePlan(sports, goals);

        await planRef.set({
          ...newPlan,
          'date': _todayKey,
          'createdAt': FieldValue.serverTimestamp(),
        });

        _plan = newPlan;
      }

      if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Map<String, dynamic> _generatePlan(
      List<String> sports,
      List<String> goals,
      ) {
    final difficultyLimit =
    _fitnessLevel.toLowerCase().contains('advanced')
        ? 3
        : _fitnessLevel.toLowerCase().contains('intermediate')
        ? 2
        : 1;

    final matching = _exerciseLibrary.where((exercise) {
      final exerciseSports = List<String>.from(exercise['sports']);
      final exerciseGoals = List<String>.from(exercise['goals']);

      final sportMatch = sports.isEmpty ||
          sports.any((sport) =>
              exerciseSports.any((item) =>
              item.toLowerCase() == sport.toLowerCase()));

      final goalMatch = goals.isEmpty ||
          goals.any((goal) => exerciseGoals.contains(goal));

      final level = exercise['difficulty'] == 'Beginner'
          ? 1
          : exercise['difficulty'] == 'Intermediate'
          ? 2
          : 3;

      return sportMatch && goalMatch && level <= difficultyLimit;
    }).toList();

    final selected = matching.isNotEmpty
        ? matching.take(3).toList()
        : _exerciseLibrary.take(3).toList();

    return {
      'warmup': [
        'Light jogging or marching – 2 minutes',
        'Arm circles and shoulder rotations – 2 minutes',
        'Dynamic leg stretches – 2 minutes',
      ],
      'exercises': selected,
      'cooldown': [
        'Slow walking – 2 minutes',
        'Gentle full-body stretching – 3 minutes',
        'Deep breathing and recovery – 1 minute',
      ],
      'completed': <String>[],
    };
  }

  Future<void> _toggleComplete(String exerciseName) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _plan == null) return;

    final completed = List<String>.from(_plan!['completed'] ?? []);

    if (completed.contains(exerciseName)) {
      completed.remove(exerciseName);
    } else {
      completed.add(exerciseName);
    }

    setState(() {
      _plan!['completed'] = completed;
    });

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('daily_workout_plans')
          .doc(_todayKey)
          .update({'completed': completed});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save progress.')),
        );
      }
    }
  }

  IconData _iconForExercise(String name) {
    switch (name) {
      case 'Bodyweight Squat':
        return Icons.fitness_center_rounded;
      case 'Push-Up':
        return Icons.accessibility_new_rounded;
      case 'Walking Lunges':
        return Icons.directions_walk_rounded;
      case 'Plank Hold':
        return Icons.timer_rounded;
      case 'Shoulder Press':
        return Icons.sports_gymnastics_rounded;
      case 'Bicep Curl':
        return Icons.fitness_center_rounded;
      default:
        return Icons.fitness_center_rounded;
    }
  }

  Map<String, dynamic> _exerciseForDetails(
      Map<String, dynamic> exercise,
      ) {
    final result = Map<String, dynamic>.from(exercise);

    result['icon'] = _iconForExercise(
      result['name'] as String,
    );

    return result;
  }

  int get _completedCount =>
      List<String>.from(_plan?['completed'] ?? []).length;

  int get _totalExercises =>
      List.from(_plan?['exercises'] ?? []).length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'Daily Workout Plan',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        iconTheme: const IconThemeData(
          color: AppColors.textPrimary,
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? _buildError()
          : _buildPlan(),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: AppColors.warning,
              size: 45,
            ),
            const SizedBox(height: 15),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _isLoading = true;
                  _error = null;
                });
                _loadDailyPlan();
              },
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlan() {
    final exercises = List<Map<String, dynamic>>.from(
      (_plan?['exercises'] ?? []).map(
            (item) => Map<String, dynamic>.from(item),
      ),
    );

    final warmup = List<String>.from(_plan?['warmup'] ?? []);
    final cooldown = List<String>.from(_plan?['cooldown'] ?? []);

    final progress = _totalExercises == 0
        ? 0.0
        : _completedCount / _totalExercises;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF293B22), Color(0xFF121A14)],
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.25),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.auto_awesome_rounded,
                        color: AppColors.primary),
                    SizedBox(width: 8),
                    Text(
                      'PERSONALIZED FOR YOU',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 17),
                const Text(
                  "Today's Training",
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '$_fitnessLevel training plan • $_todayKey',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Workout Progress',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '$_completedCount/$_totalExercises',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 9,
                    backgroundColor: Colors.white12,
                    valueColor: const AlwaysStoppedAnimation(
                      AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          _sectionHeading('Warm-Up', 'PREPARE YOUR BODY'),
          const SizedBox(height: 13),
          ...warmup.map((item) => _simpleItem(
            Icons.local_fire_department_rounded,
            item,
          )),
          const SizedBox(height: 25),
          _sectionHeading('Main Workout', 'YOUR EXERCISES'),
          const SizedBox(height: 13),
          ...exercises.map((exercise) {
            final name = exercise['name'] as String;
            final completed = List<String>.from(
              _plan?['completed'] ?? [],
            ).contains(name);

            return _exerciseCard(exercise, completed);
          }),
          const SizedBox(height: 25),
          _sectionHeading('Cool-Down', 'RECOVERY'),
          const SizedBox(height: 13),
          ...cooldown.map((item) => _simpleItem(
            Icons.self_improvement_rounded,
            item,
          )),
          const SizedBox(height: 20),
          if (_completedCount == _totalExercises && _totalExercises > 0)
            const Center(
              child: Text(
                'Great work! You completed today’s plan.',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _sectionHeading(String title, String subtitle) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 9,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
      ],
    );
  }

  Widget _simpleItem(IconData icon, String text) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _exerciseCard(
      Map<String, dynamic> exercise,
      bool completed,
      ) {
    final name = exercise['name'] as String;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: completed ? AppColors.primary : AppColors.divider,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                height: 46,
                width: 46,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                    _iconForExercise(exercise['name'] as String),
                    color: AppColors.primary,
                  ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${exercise['difficulty']} • ${exercise['duration']}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                completed
                    ? Icons.check_circle_rounded
                    : Icons.circle_outlined,
                color: completed
                    ? AppColors.primary
                    : AppColors.textSecondary,
              ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ExerciseDetailScreen(
                          exercise: _exerciseForDetails(exercise),
                        ),
                      ),
                    );
                  },
                  child: const Text('View Exercise'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _toggleComplete(name),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: completed
                        ? AppColors.surfaceLight
                        : AppColors.primary,
                    foregroundColor: completed
                        ? AppColors.textPrimary
                        : AppColors.background,
                  ),
                  child: Text(
                    completed ? 'Completed' : 'Mark Done',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
