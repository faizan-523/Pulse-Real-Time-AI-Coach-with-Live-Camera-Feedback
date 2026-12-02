import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/theme/app_colors.dart';
import '../workouts/workout_history_screen.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  List<Map<String, dynamic>> _workouts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('User is not logged in.');
      }

      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('workout_history')
          .orderBy('completed_at', descending: true)
          .get();

      final data = snapshot.docs.map((doc) {
        return {
          ...doc.data(),
          'id': doc.id,
        };
      }).toList();

      if (!mounted) return;

      setState(() {
        _workouts = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load progress: $e')),
      );
    }
  }

  int get _totalReps {
    return _workouts.fold<int>(
      0,
          (total, workout) => total + ((workout['reps'] as num?)?.toInt() ?? 0),
    );
  }

  int get _totalSeconds {
    return _workouts.fold<int>(0, (total, workout) {
      final duration = workout['duration']?.toString() ?? '';
      final parts = duration.split(':');

      if (parts.length != 2) return total;

      final minutes = int.tryParse(parts[0]) ?? 0;
      final seconds = int.tryParse(parts[1]) ?? 0;

      return total + minutes * 60 + seconds;
    });
  }

  String get _totalDuration {
    final hours = _totalSeconds ~/ 3600;
    final minutes = (_totalSeconds % 3600) ~/ 60;

    if (hours > 0) return '${hours}h ${minutes}m';
    return '${minutes}m';
  }

  String get _mostPerformedExercise {
    if (_workouts.isEmpty) return '—';

    final counts = <String, int>{};

    for (final workout in _workouts) {
      final name = workout['exercise_name']?.toString() ?? 'Unknown';
      counts[name] = (counts[name] ?? 0) + 1;
    }

    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sorted.first.key;
  }

  DateTime? _getWorkoutDate(dynamic value) {
    if (value is Timestamp) {
      return value.toDate().toLocal();
    }

    if (value is DateTime) {
      return value.toLocal();
    }

    if (value is String) {
      return DateTime.tryParse(value)?.toLocal();
    }

    return null;
  }

  Map<String, int> get _weeklyActivity {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    const weekdays = [
      'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
    ];

    final activity = <String, int>{};

    for (int i = 6; i >= 0; i--) {
      final date = today.subtract(Duration(days: i));
      activity[weekdays[date.weekday - 1]] = 0;
    }

    final keys = activity.keys.toList();

    for (final workout in _workouts) {
      final date = _getWorkoutDate(workout['completed_at']);
      if (date == null) continue;

      final workoutDay = DateTime(date.year, date.month, date.day);
      final difference = today.difference(workoutDay).inDays;

      if (difference >= 0 && difference <= 6) {
        final key = keys[6 - difference];
        activity[key] = (activity[key] ?? 0) + 1;
      }
    }

    return activity;
  }
  int get _weeklyWorkoutCount {
    return _weeklyActivity.values.fold(
      0,
          (total, workoutCount) => total + workoutCount,
    );
  }

  int get _currentStreak {
    final workoutDates = <String>{};

    for (final workout in _workouts) {
      final date = _getWorkoutDate(workout['completed_at']);
      if (date == null) continue;

      workoutDates.add(
        '${date.year}-${date.month}-${date.day}',
      );
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    var checkDate = workoutDates.contains(
      '${today.year}-${today.month}-${today.day}',
    ) ? today : today.subtract(const Duration(days: 1));

    int streak = 0;

    while (workoutDates.contains(
      '${checkDate.year}-${checkDate.month}-${checkDate.day}',
    )) {
      streak++;
      checkDate = checkDate.subtract(const Duration(days: 1));
    }

    return streak;
  }

  List<MapEntry<String, int>> get _topExercises {
    final counts = <String, int>{};

    for (final workout in _workouts) {
      final name = workout['exercise_name']?.toString() ?? 'Unknown';
      counts[name] = (counts[name] ?? 0) + 1;
    }

    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sorted.take(3).toList();
  }

  List<Map<String, dynamic>> get _achievements {
    final totalWorkouts = _workouts.length;

    return [
      {
        'title': 'First Workout',
        'description': 'Complete your first workout',
        'icon': Icons.flag_rounded,
        'unlocked': totalWorkouts >= 1,
        'progress': totalWorkouts,
        'target': 1,
      },
      {
        'title': 'Getting Started',
        'description': 'Complete 5 workouts',
        'icon': Icons.fitness_center_rounded,
        'unlocked': totalWorkouts >= 5,
        'progress': totalWorkouts,
        'target': 5,
      },
      {
        'title': 'Training Pro',
        'description': 'Complete 10 workouts',
        'icon': Icons.workspace_premium_rounded,
        'unlocked': totalWorkouts >= 10,
        'progress': totalWorkouts,
        'target': 10,
      },
      {
        'title': 'Rep Crusher',
        'description': 'Complete 100 total reps',
        'icon': Icons.repeat_rounded,
        'unlocked': _totalReps >= 100,
        'progress': _totalReps,
        'target': 100,
      },
      {
        'title': '7-Day Streak',
        'description': 'Train for 7 consecutive days',
        'icon': Icons.local_fire_department_rounded,
        'unlocked': _currentStreak >= 7,
        'progress': _currentStreak,
        'target': 7,
      },
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'YOUR PROGRESS',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _loadProgress,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
        child: CircularProgressIndicator(
          color: AppColors.primary,
        ),
      )
          : RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _loadProgress,
        child: _workouts.isEmpty
            ? _buildEmptyState()
            : _buildDashboard(),
      ),
    );
  }

  Widget _buildDashboard() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Your Training Overview',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 23,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Track your consistency and training performance.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 25),

        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 13,
          mainAxisSpacing: 13,
          childAspectRatio: 1.2,
          children: [
            _statCard(
              Icons.fitness_center_rounded,
              'TOTAL WORKOUTS',
              '${_workouts.length}',
            ),
            _statCard(
              Icons.repeat_rounded,
              'TOTAL REPS',
              '$_totalReps',
            ),
            _statCard(
              Icons.timer_outlined,
              'TRAINING TIME',
              _totalDuration,
            ),
            _statCard(
              Icons.local_fire_department_rounded,
              'ACTIVE DAYS',
              '${_weeklyActivity.values.where((v) => v > 0).length}',
            ),
            _statCard(
              Icons.calendar_view_week_rounded,
              'THIS WEEK',
              '$_weeklyWorkoutCount',
            ),
            _statCard(
              Icons.local_fire_department_rounded,
              'CURRENT STREAK',
              '$_currentStreak Days',
            ),
          ],
        ),

        const SizedBox(height: 28),

        _sectionTitle('ACHIEVEMENTS'),
        const SizedBox(height: 15),

        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.05,
          children: _achievements.map(_achievementCard).toList(),
        ),

        const SizedBox(height: 28),

        _sectionTitle('WEEKLY ACTIVITY'),
        const SizedBox(height: 15),
        _buildWeeklyChart(),


        const SizedBox(height: 28),

        _sectionTitle('TOP EXERCISE'),
        const SizedBox(height: 15),

        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.divider),
          ),
          child: Row(
            children: [
              Container(
                height: 50,
                width: 50,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.emoji_events_rounded,
                  color: AppColors.primary,
                  size: 27,
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _mostPerformedExercise,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Most frequently completed exercise',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 28),

        _sectionTitle('TOP 3 EXERCISES'),
        const SizedBox(height: 15),

        ..._topExercises.asMap().entries.map((entry) {
          final index = entry.key;
          final exercise = entry.value;

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.divider),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                  child: Text(
                    '${index + 1}',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    exercise.key,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  '${exercise.value} workouts',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          );
        }),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _sectionTitle('RECENT WORKOUTS'),
            TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const WorkoutHistoryScreen(),
                  ),
                ).then((_) => _loadProgress());
              },
              child: const Text(
                'View All',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 15),

        ..._workouts.take(5).map(_recentWorkoutCard),

        const SizedBox(height: 25),
      ],
    );
  }


  Widget _achievementCard(Map<String, dynamic> achievement) {
    final unlocked = achievement['unlocked'] as bool;
    final progress = achievement['progress'] as int;
    final target = achievement['target'] as int;
    final progressValue = (progress / target).clamp(0.0, 1.0).toDouble();

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: unlocked
              ? AppColors.primary.withValues(alpha: 0.6)
              : AppColors.divider,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            achievement['icon'] as IconData,
            size: 27,
            color: unlocked ? AppColors.primary : AppColors.textSecondary,
          ),
          const Spacer(),
          Text(
            achievement['title'] as String,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            achievement['description'] as String,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: progressValue,
              minHeight: 5,
              backgroundColor: AppColors.surfaceLight,
              valueColor: AlwaysStoppedAnimation<Color>(
                unlocked ? AppColors.primary : AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            unlocked ? 'UNLOCKED' : '$progress / $target',
            style: TextStyle(
              color: unlocked ? AppColors.primary : AppColors.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyChart() {
    final activity = _weeklyActivity;
    final values = activity.values.toList();

    final maxValue = values.fold<int>(
      0,
          (maximum, value) => value > maximum ? value : maximum,
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: activity.entries.map((entry) {
          final height = maxValue == 0
              ? 6.0
              : 90.0 * entry.value / maxValue;

          return Column(
            children: [
              Text(
                '${entry.value}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 10,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                height: 90,
                width: 13,
                alignment: Alignment.bottomCenter,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 500),
                  height: height,
                  decoration: BoxDecoration(
                    color: entry.value > 0
                        ? AppColors.primary
                        : AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                entry.key.trim(),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _statCard(
      IconData icon,
      String label,
      String value,
      ) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: AppColors.primary,
            size: 22,
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 15,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _recentWorkoutCard(Map<String, dynamic> workout) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.fitness_center_rounded,
            color: AppColors.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              workout['exercise_name']?.toString() ?? 'Unknown Exercise',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            '${workout['duration'] ?? '00:00'} • ${workout['reps'] ?? 0} reps',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: const [
        SizedBox(height: 130),
        Icon(
          Icons.insights_rounded,
          color: AppColors.primary,
          size: 65,
        ),
        SizedBox(height: 20),
        Text(
          'Your Progress Starts Here',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 21,
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(height: 10),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 35),
          child: Text(
            'Complete workouts to see your training statistics and weekly activity.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.6,
            ),
          ),
        ),
      ],
    );
  }
}
