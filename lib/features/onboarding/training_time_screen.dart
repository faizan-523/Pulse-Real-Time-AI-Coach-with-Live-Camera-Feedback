
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/theme/app_colors.dart';
import '../home/home_screen.dart';

class TrainingTimeScreen extends StatefulWidget {
  final List<String> selectedSports;
  final String fitnessLevel;
  final List<String> selectedGoals;
  final String trainingExperience;

  const TrainingTimeScreen({
    super.key,
    required this.selectedSports,
    required this.fitnessLevel,
    required this.selectedGoals,
    required this.trainingExperience,
  });

  @override
  State<TrainingTimeScreen> createState() =>
      _TrainingTimeScreenState();
}

class _TrainingTimeScreenState extends State<TrainingTimeScreen> {
  String? selectedTime;
  bool _isSaving = false;

  final List<Map<String, dynamic>> timeOptions = [
    {
      'title': '10–15 Minutes',
      'subtitle': 'Quick and focused sessions',
      'icon': Icons.bolt_rounded,
    },
    {
      'title': '20–30 Minutes',
      'subtitle': 'A balanced daily workout',
      'icon': Icons.timer_rounded,
    },
    {
      'title': '30–45 Minutes',
      'subtitle': 'More time for progress',
      'icon': Icons.fitness_center_rounded,
    },
    {
      'title': '45–60 Minutes',
      'subtitle': 'Dedicated training sessions',
      'icon': Icons.schedule_rounded,
    },
    {
      'title': '60+ Minutes',
      'subtitle': 'Extended training sessions',
      'icon': Icons.emoji_events_rounded,
    },
  ];

  Future<void> _saveProfile() async {
    if (selectedTime == null || _isSaving) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login again to continue.'),
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({
        'email': user.email,
        'selectedSports': widget.selectedSports,
        'fitnessLevel': widget.fitnessLevel,
        'selectedGoals': widget.selectedGoals,
        'trainingExperience': widget.trainingExperience,
        'trainingTime': selectedTime,
        'onboardingCompleted': true,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => HomeScreen(
            selectedSports: widget.selectedSports,
            fitnessLevel: widget.fitnessLevel,
            selectedGoals: widget.selectedGoals,
            trainingExperience: widget.trainingExperience,
            trainingTime: selectedTime!,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to save your profile. Please try again.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('DAILY COMMITMENT'),
        titleTextStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 2,
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'How much time\ncan you give?',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 32,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Choose your daily training time. Pulse will adapt your workouts around your schedule.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 28),

              Expanded(
                child: ListView.separated(
                  itemCount: timeOptions.length,
                  separatorBuilder: (_, _) =>
                  const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final option = timeOptions[index];
                    final title = option['title'] as String;
                    final isSelected = selectedTime == title;

                    return GestureDetector(
                      onTap: _isSaving
                          ? null
                          : () {
                        setState(() {
                          selectedTime = title;
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary.withValues(alpha: 0.10)
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.divider,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              option['icon'] as IconData,
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                              size: 26,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: TextStyle(
                                      color: isSelected
                                          ? AppColors.primary
                                          : AppColors.textPrimary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    option['subtitle'] as String,
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              isSelected
                                  ? Icons.check_circle_rounded
                                  : Icons.circle_outlined,
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: selectedTime == null || _isSaving
                      ? null
                      : _saveProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.background,
                    disabledBackgroundColor: AppColors.surfaceLight,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.background,
                    ),
                  )
                      : const Text(
                    'Continue',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
