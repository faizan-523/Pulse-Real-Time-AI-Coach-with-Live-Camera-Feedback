import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import 'training_time_screen.dart';

class TrainingExperienceScreen extends StatefulWidget {
  final List<String> selectedSports;
  final String fitnessLevel;
  final List<String> selectedGoals;

  const TrainingExperienceScreen({
    super.key,
    required this.selectedSports,
    required this.fitnessLevel,
    required this.selectedGoals,
  });

  @override
  State<TrainingExperienceScreen> createState() =>
      _TrainingExperienceScreenState();
}

class _TrainingExperienceScreenState
    extends State<TrainingExperienceScreen> {
  String? selectedExperience;

  final List<Map<String, dynamic>> experiences = [
    {
      'title': 'Just Starting',
      'subtitle': 'I am new to fitness training',
      'icon': Icons.flag_rounded,
    },
    {
      'title': 'Less than 6 Months',
      'subtitle': 'I have some basic experience',
      'icon': Icons.directions_walk_rounded,
    },
    {
      'title': '6–12 Months',
      'subtitle': 'I train occasionally',
      'icon': Icons.directions_run_rounded,
    },
    {
      'title': '1–3 Years',
      'subtitle': 'I have consistent experience',
      'icon': Icons.fitness_center_rounded,
    },
    {
      'title': '3+ Years',
      'subtitle': 'I am an experienced athlete',
      'icon': Icons.emoji_events_rounded,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('YOUR EXPERIENCE'),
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
                'How experienced\nare you?',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 32,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'This helps Pulse create a training plan that matches your journey.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 28),
              Expanded(
                child: ListView.separated(
                  itemCount: experiences.length,
                  separatorBuilder: (_, __) =>
                  const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final experience = experiences[index];
                    final title = experience['title'] as String;
                    final isSelected = selectedExperience == title;

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          selectedExperience = title;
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
                              experience['icon'] as IconData,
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
                                    experience['subtitle'] as String,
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
                  onPressed: selectedExperience == null
                      ? null
                      : () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => TrainingTimeScreen(
                          selectedSports: widget.selectedSports,
                          fitnessLevel: widget.fitnessLevel,
                          selectedGoals: widget.selectedGoals,
                          trainingExperience: selectedExperience!,
                        ),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.background,
                    disabledBackgroundColor: AppColors.surfaceLight,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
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
