
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/theme/app_colors.dart';

class SportDrillsScreen extends StatefulWidget {
  const SportDrillsScreen({super.key});

  @override
  State<SportDrillsScreen> createState() => _SportDrillsScreenState();
}

class _SportDrillsScreenState extends State<SportDrillsScreen> {
  late Future<List<String>> _sportsFuture;

  final List<_SportDrill> _allDrills = [
    _SportDrill(
      sport: 'Football',
      title: 'Dribbling Through Cones',
      duration: '10 min',
      difficulty: 'Beginner',
      focus: 'Ball control and agility',
      icon: Icons.sports_soccer,
      steps: [
        'Place 5 to 6 cones in a straight line.',
        'Dribble the ball between the cones.',
        'Use both feet and keep the ball close.',
        'Repeat for 3 rounds.',
      ],
    ),
    _SportDrill(
      sport: 'Football',
      title: 'Passing Accuracy',
      duration: '10 min',
      difficulty: 'Beginner',
      focus: 'Passing and accuracy',
      icon: Icons.sports_soccer,
      steps: [
        'Place a target approximately 5 metres away.',
        'Pass the ball towards the target.',
        'Use the inside of your foot.',
        'Complete 20 accurate passes.',
      ],
    ),
    _SportDrill(
      sport: 'Cricket',
      title: 'Batting Footwork',
      duration: '12 min',
      difficulty: 'Intermediate',
      focus: 'Balance and foot movement',
      icon: Icons.sports_cricket,
      steps: [
        'Stand in your normal batting stance.',
        'Practise moving your front foot forward.',
        'Practise moving your back foot backwards.',
        'Repeat each movement for 10 repetitions.',
      ],
    ),
    _SportDrill(
      sport: 'Cricket',
      title: 'Bowling Accuracy',
      duration: '15 min',
      difficulty: 'Intermediate',
      focus: 'Line and length',
      icon: Icons.sports_cricket,
      steps: [
        'Place a target on the pitch.',
        'Practise your normal bowling action.',
        'Aim to land the ball near the target.',
        'Complete 2 sets of 6 deliveries.',
      ],
    ),
    _SportDrill(
      sport: 'Basketball',
      title: 'Stationary Ball Handling',
      duration: '8 min',
      difficulty: 'Beginner',
      focus: 'Dribbling control',
      icon: Icons.sports_basketball,
      steps: [
        'Stand with your feet shoulder-width apart.',
        'Dribble the ball with your right hand.',
        'Switch to your left hand.',
        'Continue alternating for 4 minutes.',
      ],
    ),
    _SportDrill(
      sport: 'Basketball',
      title: 'Layup Practice',
      duration: '12 min',
      difficulty: 'Intermediate',
      focus: 'Finishing and coordination',
      icon: Icons.sports_basketball,
      steps: [
        'Start from the right side of the basket.',
        'Take two controlled steps towards the basket.',
        'Jump and shoot using the backboard.',
        'Repeat from both sides.',
      ],
    ),
    _SportDrill(
      sport: 'Badminton',
      title: 'Shadow Footwork',
      duration: '10 min',
      difficulty: 'Beginner',
      focus: 'Movement and agility',
      icon: Icons.sports_tennis,
      steps: [
        'Start in the centre of the court.',
        'Move towards the front-left corner.',
        'Return to the centre.',
        'Repeat towards all four corners.',
      ],
    ),
    _SportDrill(
      sport: 'Badminton',
      title: 'Racket Control',
      duration: '8 min',
      difficulty: 'Beginner',
      focus: 'Wrist control and coordination',
      icon: Icons.sports_tennis,
      steps: [
        'Hold your racket with a relaxed grip.',
        'Keep the shuttle balanced on the racket.',
        'Practise gentle upward taps.',
        'Try to maintain control for 2 minutes.',
      ],
    ),
    _SportDrill(
      sport: 'General Fitness',
      title: 'Dynamic Warm-up',
      duration: '5 min',
      difficulty: 'Beginner',
      focus: 'Mobility and preparation',
      icon: Icons.fitness_center,
      steps: [
        'Perform arm circles for 30 seconds.',
        'Do gentle leg swings.',
        'Perform 10 bodyweight squats.',
        'Finish with light jogging in place.',
      ],
    ),
    _SportDrill(
      sport: 'General Fitness',
      title: 'Agility Movement',
      duration: '8 min',
      difficulty: 'Beginner',
      focus: 'Speed and coordination',
      icon: Icons.speed,
      steps: [
        'Stand in an athletic position.',
        'Move two steps to the right.',
        'Return and move two steps to the left.',
        'Repeat for 3 rounds.',
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _sportsFuture = _loadUserSports();
  }

  Future<List<String>> _loadUserSports() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return [];

    final document = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    final data = document.data();
    final selectedSports = data?['selectedSports'];

    if (selectedSports is List) {
      return selectedSports.map((sport) => sport.toString()).toList();
    }

    return [];
  }

  List<_SportDrill> _getFilteredDrills(List<String> sports) {
    if (sports.isEmpty) {
      return _allDrills
          .where((drill) => drill.sport == 'General Fitness')
          .toList();
    }

    final normalizedSports =
    sports.map((sport) => sport.toLowerCase()).toSet();

    final matchingDrills = _allDrills.where((drill) {
      return normalizedSports.contains(drill.sport.toLowerCase());
    }).toList();

    if (matchingDrills.isEmpty) {
      return _allDrills
          .where((drill) => drill.sport == 'General Fitness')
          .toList();
    }

    return matchingDrills;
  }

  void _showDrillDetails(_SportDrill drill) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.divider,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    drill.title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${drill.sport} • ${drill.duration} • ${drill.difficulty}',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'How to perform',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...List.generate(drill.steps.length, (index) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 13),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 13,
                            backgroundColor:
                            AppColors.primary.withValues(alpha: 0.15),
                            child: Text(
                              '${index + 1}',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              drill.steps[index],
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDrillCard(_SportDrill drill) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.divider.withValues(alpha: 0.5),
        ),
      ),
      child: InkWell(
        onTap: () => _showDrillDetails(drill),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  drill.icon,
                  color: AppColors.primary,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      drill.title,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${drill.sport} • ${drill.focus}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${drill.duration}  •  ${drill.difficulty}',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'Sport-Specific Drills',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        iconTheme: const IconThemeData(
          color: AppColors.textPrimary,
        ),
      ),
      body: FutureBuilder<List<String>>(
        future: _sportsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
              ),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Unable to load your sports. Please try again.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            );
          }

          final sports = snapshot.data ?? [];
          final drills = _getFilteredDrills(sports);

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.sports_rounded,
                      color: AppColors.primary,
                      size: 28,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Train for your sport',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      sports.isEmpty
                          ? 'Explore general fitness drills. Select your sports in your profile to see sport-specific drills.'
                          : 'Drills selected for: ${sports.join(', ')}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'AVAILABLE DRILLS',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 14),
              ...drills.map(_buildDrillCard),
            ],
          );
        },
      ),
    );
  }
}

class _SportDrill {
  final String sport;
  final String title;
  final String duration;
  final String difficulty;
  final String focus;
  final IconData icon;
  final List<String> steps;

  const _SportDrill({
    required this.sport,
    required this.title,
    required this.duration,
    required this.difficulty,
    required this.focus,
    required this.icon,
    required this.steps,
  });
}
