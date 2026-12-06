import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/preferences_service.dart';
import '../../services/notification_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _notificationsEnabled = true;
  bool _reminderEnabled = false;
  bool _isUpdating = false;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 18, minute: 0);

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  void _loadSettings() {
    final preferences = PreferencesService.instance;

    _notificationsEnabled = preferences.notificationsEnabled;
    _reminderEnabled = preferences.workoutReminderEnabled;
    _reminderTime = TimeOfDay(
      hour: preferences.reminderHour,
      minute: preferences.reminderMinute,
    );

    if (_notificationsEnabled && _reminderEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _syncReminder();
      });
    }
  }

  Future<bool> _requestNotificationPermission() async {
    try {
      final granted = await NotificationService.instance.requestPermission();

      if (!granted && mounted) {
        _showMessage(
          'Notification permission was not granted. Check your phone settings.',
        );
      }

      return granted;
    } catch (e) {
      if (mounted) {
        _showMessage('Unable to initialize notifications. Please try again.');
      }
      return false;
    }
  }

  Future<void> _updateNotifications(bool value) async {
    if (_isUpdating) return;

    setState(() => _isUpdating = true);

    try {
      if (value) {
        final granted = await _requestNotificationPermission();
        if (!granted) return;
      }

      await PreferencesService.instance.setNotificationsEnabled(value);

      if (!value) {
        await NotificationService.instance.cancelReminder();
      } else if (_reminderEnabled) {
        await _scheduleReminder();
      }

      if (!mounted) return;
      setState(() => _notificationsEnabled = value);
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  Future<void> _updateReminder(bool value) async {
    if (_isUpdating) return;

    setState(() => _isUpdating = true);

    try {
      if (value) {
        final granted = await _requestNotificationPermission();
        if (!granted) return;

        if (!_notificationsEnabled) {
          await PreferencesService.instance.setNotificationsEnabled(true);
          _notificationsEnabled = true;
        }
      }

      await PreferencesService.instance.setWorkoutReminderEnabled(value);

      if (value && _notificationsEnabled) {
        await _scheduleReminder();
      } else {
        await NotificationService.instance.cancelReminder();
      }

      if (!mounted) return;
      setState(() => _reminderEnabled = value);
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  Future<void> _selectReminderTime() async {
    if (_isUpdating) return;

    final selectedTime = await showTimePicker(
      context: context,
      initialTime: _reminderTime,
      helpText: 'SELECT DAILY REMINDER TIME',
    );

    if (selectedTime == null || !mounted) return;

    setState(() {
      _reminderTime = selectedTime;
      _isUpdating = true;
    });

    try {
      await PreferencesService.instance.setReminderTime(
        hour: selectedTime.hour,
        minute: selectedTime.minute,
      );

      if (_notificationsEnabled && _reminderEnabled) {
        await _scheduleReminder();
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  Future<void> _scheduleReminder() async {
    try {
      await NotificationService.instance.scheduleDailyReminder(
        hour: _reminderTime.hour,
        minute: _reminderTime.minute,
      );
    } catch (e) {
      if (mounted) {
        _showMessage('Could not schedule the workout reminder.');
      }
    }
  }

  Future<void> _syncReminder() async {
    if (_notificationsEnabled && _reminderEnabled) {
      await _scheduleReminder();
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surfaceLight,
      ),
    );
  }

  String get _formattedReminderTime {
    final hour = _reminderTime.hourOfPeriod == 0
        ? 12
        : _reminderTime.hourOfPeriod;
    final minute = _reminderTime.minute.toString().padLeft(2, '0');
    final period = _reminderTime.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'Notifications',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.divider),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 48,
                  width: 48,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(
                    Icons.notifications_active_rounded,
                    color: AppColors.primary,
                    size: 25,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Stay on track',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 7),
                const Text(
                  'Manage your workout reminders and notification preferences.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _settingsCard(
            children: [
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                value: _notificationsEnabled,
                onChanged: _isUpdating ? null : _updateNotifications,
                activeThumbColor: AppColors.primary,
                title: const Text(
                  'Allow Notifications',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: const Text(
                  'Turn Pulse notifications on or off',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ),
              Divider(height: 1, color: AppColors.divider),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                value: _reminderEnabled,
                onChanged: _isUpdating ? null : _updateReminder,
                activeThumbColor: AppColors.primary,
                title: const Text(
                  'Daily Workout Reminder',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: const Text(
                  'Get a reminder to complete your daily workout',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ),
              Divider(height: 1, color: AppColors.divider),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                enabled: _notificationsEnabled && _reminderEnabled && !_isUpdating,
                leading: const Icon(
                  Icons.schedule_rounded,
                  color: AppColors.primary,
                ),
                title: const Text(
                  'Reminder Time',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  _formattedReminderTime,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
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
          if (_isUpdating) ...[
            const SizedBox(height: 18),
            const Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
                strokeWidth: 2,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _settingsCard({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(children: children),
    );
  }
}
