
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../data/preferences_service.dart';
import '../../services/notification_service.dart';
import '../../core/theme/app_colors.dart';
import '../home/home_screen.dart';
import '../auth/login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  bool _notificationsEnabled = true;
  bool _workoutReminderEnabled = false;

  TimeOfDay _reminderTime = const TimeOfDay(hour: 18, minute: 0);

  List<String> _sports = [];
  List<String> _goals = [];

  String _fitnessLevel = 'Beginner';
  String _experience = 'Just Starting';
  String _trainingTime = '10–15 Minutes';

  final List<String> _sportOptions = [
    'Football',
    'Cricket',
    'Basketball',
    'Badminton',
    'Tennis',
    'Volleyball',
    'General Fitness',
    'Other',
  ];

  final List<String> _goalOptions = [
    'Build Strength',
    'Improve Stamina',
    'Increase Speed',
    'Improve Flexibility',
    'Build Muscle',
    'Lose Weight',
    'Athletic Performance',
  ];

  final List<String> _fitnessOptions = [
    'Beginner',
    'Intermediate',
    'Advanced',
  ];

  final List<String> _experienceOptions = [
    'Just Starting',
    'Less than 6 Months',
    '6–12 Months',
    '1–3 Years',
    '3+ Years',
  ];

  final List<String> _timeOptions = [
    '10–15 Minutes',
    '20–30 Minutes',
    '30–45 Minutes',
    '45–60 Minutes',
    '60+ Minutes',
  ];

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _loadNotificationPreference();
  }

  Future<void> _loadNotificationPreference() async {
    final preferences = PreferencesService.instance;

    final enabled = preferences.notificationsEnabled;
    final reminderEnabled = preferences.workoutReminderEnabled;

    final hour = preferences.reminderHour;
    final minute = preferences.reminderMinute;

    if (mounted) {
      setState(() {
        _notificationsEnabled = enabled;
        _workoutReminderEnabled = reminderEnabled;
        _reminderTime = TimeOfDay(hour: hour, minute: minute);
      });
    }

    if (enabled && reminderEnabled) {
      await NotificationService.instance.scheduleDailyReminder(
        hour: hour,
        minute: minute,
      );
    }
  }

  Future<void> _updateNotifications(bool value) async {
    await PreferencesService.instance.setNotificationsEnabled(value);

    if (!value) {
      await NotificationService.instance.cancelReminder();
    } else if (_workoutReminderEnabled) {
      await NotificationService.instance.scheduleDailyReminder(
        hour: _reminderTime.hour,
        minute: _reminderTime.minute,
      );
    }

    if (mounted) {
      setState(() {
        _notificationsEnabled = value;
      });

      _showMessage(
        value ? 'Notifications enabled.' : 'Notifications disabled.',
      );
    }
  }

  Future<void> _updateWorkoutReminder(bool value) async {
    if (value && !_notificationsEnabled) {
      _showMessage('Please enable Notifications first.');
      return;
    }

    if (value) {
      final granted =
      await NotificationService.instance.requestPermission();

      if (!granted) {
        if (mounted) {
          _showMessage('Notification permission was not granted.');
        }
        return;
      }

      await NotificationService.instance.scheduleDailyReminder(
        hour: _reminderTime.hour,
        minute: _reminderTime.minute,
      );
    } else {
      await NotificationService.instance.cancelReminder();
    }

    await PreferencesService.instance.setWorkoutReminderEnabled(value);

    if (mounted) {
      setState(() {
        _workoutReminderEnabled = value;
      });

      _showMessage(
        value
            ? 'Daily workout reminder enabled.'
            : 'Daily workout reminder disabled.',
      );
    }
  }

  Future<void> _selectReminderTime() async {
    final selectedTime = await showTimePicker(
      context: context,
      initialTime: _reminderTime,
      helpText: 'SELECT WORKOUT REMINDER TIME',
    );

    if (selectedTime == null) return;

    await PreferencesService.instance.setReminderTime(
      hour: selectedTime.hour,
      minute: selectedTime.minute,
    );

    if (_workoutReminderEnabled && _notificationsEnabled) {
      await NotificationService.instance.scheduleDailyReminder(
        hour: selectedTime.hour,
        minute: selectedTime.minute,
      );
    }

    if (mounted) {
      setState(() {
        _reminderTime = selectedTime;
      });
    }
  }

  Future<void> _loadProfile() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) return;

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final data = doc.data();

      if (data != null && mounted) {
        setState(() {
          _nameController.text = data['displayName'] ?? '';

          _sports = List<String>.from(
            data['selectedSports'] ?? [],
          );

          _goals = List<String>.from(
            data['selectedGoals'] ?? [],
          );

          _fitnessLevel = data['fitnessLevel'] ?? 'Beginner';
          _experience = data['trainingExperience'] ?? 'Just Starting';
          _trainingTime = data['trainingTime'] ?? '10–15 Minutes';
        });
      }
    } catch (e) {
      if (mounted) {
        _showMessage('Unable to load profile.');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _saveProfile() async {
    if (_sports.isEmpty || _goals.isEmpty || _isSaving) {
      _showMessage('Please select at least one sport and goal.');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    setState(() => _isSaving = true);

    try {
      final name = _nameController.text.trim();

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({
        'displayName': name,
        'selectedSports': _sports,
        'fitnessLevel': _fitnessLevel,
        'selectedGoals': _goals,
        'trainingExperience': _experience,
        'trainingTime': _trainingTime,
        'onboardingCompleted': true,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (name.isNotEmpty) {
        await user.updateDisplayName(name);
      }

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => HomeScreen(
            selectedSports: _sports,
            fitnessLevel: _fitnessLevel,
            selectedGoals: _goals,
            trainingExperience: _experience,
            trainingTime: _trainingTime,
          ),
        ),
            (route) => false,
      );
    } catch (e) {
      if (mounted) {
        _showMessage('Unable to save changes. Please try again.');
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();

    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const LoginScreen(),
      ),
          (route) => false,
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildMultiSelect({
    required List<String> options,
    required List<String> selected,
    required Function(String) onToggle,
  }) {
    return Wrap(
      spacing: 9,
      runSpacing: 9,
      children: options.map((option) {
        final isSelected = selected.contains(option);

        return FilterChip(
          label: Text(option),
          selected: isSelected,
          onSelected: _isSaving
              ? null
              : (_) => setState(() => onToggle(option)),
          backgroundColor: AppColors.surface,
          selectedColor: AppColors.primary.withValues(alpha: 0.18),
          checkmarkColor: AppColors.primary,
          labelStyle: TextStyle(
            color: isSelected
                ? AppColors.primary
                : AppColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
          side: BorderSide(
            color: isSelected
                ? AppColors.primary
                : AppColors.divider,
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDropdown({
    required String title,
    required String value,
    required List<String> options,
    required Function(String?) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: options.contains(value) ? value : options.first,
          dropdownColor: AppColors.surface,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 13,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: AppColors.divider,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: AppColors.divider,
              ),
            ),
          ),
          items: options.map((option) {
            return DropdownMenuItem(
              value: option,
              child: Text(option),
            );
          }).toList(),
          onChanged: _isSaving ? null : onChanged,
        ),
      ],
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'MY PROFILE',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            letterSpacing: 2,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(
        child: CircularProgressIndicator(
          color: AppColors.primary,
        ),
      )
          : SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      height: 82,
                      width: 82,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(
                          alpha: 0.12,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.person_rounded,
                        color: AppColors.primary,
                        size: 45,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: Text(
                      user?.email ?? '',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ),

                  _sectionTitle('Personal Information'),

                  TextField(
                    controller: _nameController,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Your Name',
                      labelStyle: const TextStyle(
                        color: AppColors.textSecondary,
                      ),
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),

                  _sectionTitle('Your Sports'),

                  _buildMultiSelect(
                    options: _sportOptions,
                    selected: _sports,
                    onToggle: (sport) {
                      if (_sports.contains(sport)) {
                        _sports.remove(sport);
                      } else {
                        _sports.add(sport);
                      }
                    },
                  ),

                  _sectionTitle('Fitness Goals'),

                  _buildMultiSelect(
                    options: _goalOptions,
                    selected: _goals,
                    onToggle: (goal) {
                      if (_goals.contains(goal)) {
                        _goals.remove(goal);
                      } else {
                        _goals.add(goal);
                      }
                    },
                  ),

                  _sectionTitle('Training Preferences'),

                  _buildDropdown(
                    title: 'Fitness Level',
                    value: _fitnessLevel,
                    options: _fitnessOptions,
                    onChanged: (value) {
                      setState(() {
                        _fitnessLevel = value!;
                      });
                    },
                  ),

                  const SizedBox(height: 18),

                  _buildDropdown(
                    title: 'Training Experience',
                    value: _experience,
                    options: _experienceOptions,
                    onChanged: (value) {
                      setState(() {
                        _experience = value!;
                      });
                    },
                  ),

                  const SizedBox(height: 18),

                  _buildDropdown(
                    title: 'Daily Training Time',
                    value: _trainingTime,
                    options: _timeOptions,
                    onChanged: (value) {
                      setState(() {
                        _trainingTime = value!;
                      });
                    },
                  ),

                  const SizedBox(height: 30),

                  _sectionTitle('App Settings'),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Column(
                      children: [
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Notifications',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: const Text(
                            'Enable or disable app notifications',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          value: _notificationsEnabled,
                          activeTrackColor: AppColors.primary,
                          onChanged: _updateNotifications,
                        ),

                        const Divider(
                          color: AppColors.divider,
                        ),

                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Daily Workout Reminder',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: const Text(
                            'Get a daily reminder to complete your workout',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          value: _workoutReminderEnabled,
                          activeTrackColor: AppColors.primary,
                          onChanged: _updateWorkoutReminder,
                        ),

                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          enabled: _notificationsEnabled &&
                              _workoutReminderEnabled,
                          leading: const Icon(
                            Icons.alarm_rounded,
                            color: AppColors.primary,
                          ),
                          title: const Text(
                            'Reminder Time',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            _reminderTime.format(context),
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.textSecondary,
                          ),
                          onTap: _selectReminderTime,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _saveProfile,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.background,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: _isSaving
                          ? const CircularProgressIndicator(
                        color: AppColors.background,
                      )
                          : const Text(
                        'Save Changes',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: _isSaving ? null : _logout,
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Logout'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(
                          color: AppColors.error,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
