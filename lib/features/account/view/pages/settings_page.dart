import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:vit_ap_student_app/core/constants/analytics_constants.dart';
import 'package:vit_ap_student_app/core/providers/current_user.dart';
import 'package:vit_ap_student_app/core/providers/reminder_scheduler.dart';
import 'package:vit_ap_student_app/core/providers/theme_mode_notifier.dart';
import 'package:vit_ap_student_app/core/providers/user_preferences_notifier.dart';
import 'package:vit_ap_student_app/core/services/analytics_service.dart';
import 'package:vit_ap_student_app/core/services/notification_service.dart';
import 'package:vit_ap_student_app/core/theme/app_theme_enum.dart';
import 'package:vit_ap_student_app/core/utils/request_notification_permission.dart';
import 'package:vit_ap_student_app/core/utils/show_toast.dart';
import 'package:vit_ap_student_app/features/account/view/widgets/circular_theme_indicator.dart';
import 'package:vit_ap_student_app/features/account/view/widgets/developer_mode_tiles.dart';
import 'package:vit_ap_student_app/features/account/view/widgets/menu_section.dart';
import 'package:vit_ap_student_app/features/account/view/widgets/menu_tile.dart';
import 'package:vit_ap_student_app/features/digital_assignment/viewmodel/digital_assignment_viewmodel.dart';

class SettingsPage extends ConsumerStatefulWidget {
  final bool isDeveloperModeEnabled;

  const SettingsPage({super.key, this.isDeveloperModeEnabled = false});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  Future<void> _resetNotifications() async {
    // Read before the first await: the page can close while this runs.
    final reminders = ref.read(reminderSchedulerProvider);
    final analytics = ref.read(analyticsServiceProvider);
    final user = ref.read(currentUserProvider);

    if (user == null) {
      if (mounted) showToast(context, 'No user data available');
      return;
    }

    // The scheduler logs its own failures; this only owes the student a toast.
    final rescheduled = await reminders.apply(user);
    if (!rescheduled) {
      if (mounted) showToast(context, 'Failed to reset notifications');
      return;
    }

    if (mounted) showToast(context, 'Notifications rescheduled');
    analytics.logEvent(AnalyticsEvents.notificationsReset);
  }

  Future<bool> _requestNotificationPermissionIfNeeded(bool enabled) async {
    if (!enabled) return true;
    final granted = await requestNotificationPermission();
    if (!granted && mounted) {
      showToast(
        context,
        'Allow notifications in system settings to enable reminders',
      );
    }
    return granted;
  }

  Future<void> _toggleDigitalAssignmentNotifications(bool enabled) async {
    if (!await _requestNotificationPermissionIfNeeded(enabled)) return;

    final preferences = ref.read(userPreferencesProvider);
    await ref.read(userPreferencesProvider.notifier).updatePreferences(
      preferences.copyWith(
        isDigitalAssignmentNotificationEnabled: enabled,
      ),
    );

    final notifications = ref.read(notificationServiceProvider);
    try {
      if (enabled) {
        final assignments = ref
            .read(digitalAssignmentViewModelProvider)
            ?.whenOrNull(data: (value) => value);
        if (assignments == null) {
          if (mounted) {
            showToast(
              context,
              'Refresh Digital Assignments to schedule reminders',
            );
          }
        } else {
          await notifications.scheduleDigitalAssignmentNotifications(
            assignments: assignments,
          );
        }
      } else {
        await notifications.cancelDigitalAssignmentNotifications();
      }
    } catch (error, stackTrace) {
      debugPrint('Failed to update assignment reminders: $error');
      debugPrintStack(
        stackTrace: stackTrace,
        label: 'toggleDigitalAssignmentNotifications',
      );
      ref
          .read(analyticsServiceProvider)
          .logError(
            'notification_error',
            error,
            location: 'toggleDigitalAssignmentNotifications',
          );
      if (mounted) showToast(context, 'Failed to update assignment reminders');
    }

    ref.read(analyticsServiceProvider).logEvent(
      AnalyticsEvents.settingChanged,
      {
        AnalyticsParams.setting: 'digital_assignment_notifications',
        AnalyticsParams.value: enabled,
      },
    );
  }

  @override
  void initState() {
    super.initState();
    ref.read(analyticsServiceProvider).logScreen('SettingsPage');
  }

  @override
  Widget build(BuildContext context) {
    final userPreferences = ref.watch(userPreferencesProvider);
    final userPreferencesNotifier = ref.read(userPreferencesProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Settings',
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w500),
        ),
        actions: [
          if (widget.isDeveloperModeEnabled)
            Padding(
              padding: const EdgeInsets.only(right: 16.0),
              child: Icon(
                Iconsax.security_user_copy,
                color: Theme.of(context).colorScheme.tertiary,
                size: 22,
                semanticLabel: 'Developer Mode',
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MenuSection(
                label: 'Notifications',
                children: [
                  MenuTile(
                    icon: Iconsax.notification_copy,
                    title: 'Class Notifications',
                    trailing: Transform.scale(
                      scale: 0.8,
                      child: Switch(
                        value: userPreferences.isTimetableNotificationsEnabled,
                        thumbIcon: const WidgetStateProperty<Icon?>.fromMap({
                          WidgetState.selected: Icon(Icons.check_rounded),
                          WidgetState.any: Icon(Icons.close_rounded),
                        }),
                        onChanged: (value) async {
                          if (!await _requestNotificationPermissionIfNeeded(
                            value,
                          )) {
                            return;
                          }
                          final updatedPreferences = userPreferences.copyWith(
                            isTimetableNotificationsEnabled: value,
                          );
                          await userPreferencesNotifier.updatePreferences(
                            updatedPreferences,
                          );
                          ref
                              .read(analyticsServiceProvider)
                              .logEvent(AnalyticsEvents.settingChanged, {
                                AnalyticsParams.setting:
                                    'timetable_notifications',
                                AnalyticsParams.value: value,
                              });
                        },
                      ),
                    ),
                  ),
                  if (userPreferences.isTimetableNotificationsEnabled)
                    _buildDelaySlider(
                      title:
                          'Class Notification delay (${userPreferences.timetableNotificationDelay} min)',
                      value: userPreferences.timetableNotificationDelay
                          .toDouble(),
                      max: 60,
                      divisions: 12,
                      labels: const ['0', '15', '30', '45', '60'],
                      onChanged: (value) async {
                        final updatedPreferences = userPreferences.copyWith(
                          timetableNotificationDelay: value.round(),
                        );
                        await userPreferencesNotifier.updatePreferences(
                          updatedPreferences,
                        );
                        ref
                            .read(analyticsServiceProvider)
                            .logEvent(AnalyticsEvents.settingChanged, {
                              AnalyticsParams.setting:
                                  'timetable_notification_delay',
                              AnalyticsParams.value: value.round(),
                            });
                      },
                    ),
                ],
              ),

              const SizedBox(height: 24),

              MenuSection(
                children: [
                  MenuTile(
                    icon: Iconsax.notification_copy,
                    title: 'Exam Notifications',
                    trailing: Transform.scale(
                      scale: 0.8,
                      child: Switch(
                        value:
                            userPreferences.isExamScheduleNotificationEnabled,
                        thumbIcon: const WidgetStateProperty<Icon?>.fromMap({
                          WidgetState.selected: Icon(Icons.check_rounded),
                          WidgetState.any: Icon(Icons.close_rounded),
                        }),
                        onChanged: (value) async {
                          if (!await _requestNotificationPermissionIfNeeded(
                            value,
                          )) {
                            return;
                          }
                          final updatedPreferences = userPreferences.copyWith(
                            isExamScheduleNotificationEnabled: value,
                          );
                          await userPreferencesNotifier.updatePreferences(
                            updatedPreferences,
                          );
                          ref
                              .read(analyticsServiceProvider)
                              .logEvent(AnalyticsEvents.settingChanged, {
                                AnalyticsParams.setting: 'exam_notifications',
                                AnalyticsParams.value: value,
                              });
                        },
                      ),
                    ),
                  ),
                  if (userPreferences.isExamScheduleNotificationEnabled)
                    _buildDelaySlider(
                      title:
                          'Exam Notification delay (${userPreferences.examScheduleNotificationDelay} min)',
                      value: userPreferences.examScheduleNotificationDelay
                          .toDouble(),
                      max: 180,
                      divisions: 18,
                      labels: const ['0', '45', '90', '135', '180'],
                      onChanged: (value) async {
                        final updatedPreferences = userPreferences.copyWith(
                          examScheduleNotificationDelay: value.round(),
                        );
                        await userPreferencesNotifier.updatePreferences(
                          updatedPreferences,
                        );
                        ref.read(analyticsServiceProvider).logEvent(
                          AnalyticsEvents.settingChanged,
                          {
                            AnalyticsParams.setting: 'exam_notification_delay',
                            AnalyticsParams.value: value.round(),
                          },
                        );
                      },
                    ),
                ],
              ),

              const SizedBox(height: 24),

              MenuSection(
                label: 'Digital Assignment Notifications',
                children: [
                  MenuTile(
                    icon: Iconsax.notification_copy,
                    title: 'Unsubmitted Assignment Reminders',
                    subtitle: '9:00 AM the day before and on the due date',
                    infoText:
                        'Refresh Digital Assignments after enabling to schedule reminders.',
                    trailing: Transform.scale(
                      scale: 0.8,
                      child: Switch(
                        value:
                            userPreferences.isDigitalAssignmentNotificationEnabled,
                        thumbIcon: const WidgetStateProperty<Icon?>.fromMap({
                          WidgetState.selected: Icon(Icons.check_rounded),
                          WidgetState.any: Icon(Icons.close_rounded),
                        }),
                        onChanged: _toggleDigitalAssignmentNotifications,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              MenuSection(
                children: [
                  MenuTile(
                    icon: Iconsax.refresh,
                    title: 'Reset Notifications',
                    onTap: _resetNotifications,
                  ),
                ],
              ),

              const SizedBox(height: 24),

              MenuSection(
                label: 'Appearance',
                children: [
                  MenuTile(
                    icon: Iconsax.moon_copy,
                    title: 'Dark Mode',
                    trailing: Transform.scale(
                      scale: 0.8,
                      child: Switch.adaptive(
                        value: userPreferences.isDarkModeEnabled,
                        thumbIcon: const WidgetStateProperty<Icon?>.fromMap({
                          WidgetState.selected: Icon(Icons.dark_mode_rounded),
                          WidgetState.any: Icon(Icons.light_mode_rounded),
                        }),
                        onChanged: (value) {
                          ref.read(themeModeProvider.notifier).toggleTheme();
                        },
                      ),
                    ),
                  ),
                  MenuTile(
                    icon: Iconsax.battery_full_copy,
                    title: 'AMOLED Mode',
                    trailing: Transform.scale(
                      scale: 0.8,
                      child: Switch.adaptive(
                        value: userPreferences.isAmoledEnabled,
                        thumbIcon: const WidgetStateProperty<Icon?>.fromMap({
                          WidgetState.selected: Icon(Icons.check_rounded),
                          WidgetState.any: Icon(Icons.close_rounded),
                        }),
                        onChanged: (value) {
                          ref.read(themeModeProvider.notifier).toggleAmoled();
                        },
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              MenuSection(
                label: 'App Theme',
                children: [
                  SizedBox(
                    height: 110,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 14.0),
                      itemCount: AppTheme.values.length,
                      itemBuilder: (context, index) {
                        final theme = AppTheme.values[index];
                        final isSelected =
                            (userPreferences.appTheme ?? 'blue') == theme.name;

                        return Padding(
                          padding: const EdgeInsets.only(right: 16.0),
                          child: CircularThemeIndicator(
                            theme: theme,
                            isDarkMode: userPreferences.isDarkModeEnabled,
                            isSelected: isSelected,
                            onTap: () async {
                              await ref
                                  .read(themeModeProvider.notifier)
                                  .setAppTheme(theme);
                            },
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              MenuSection(
                label:
                    'Font Scale (${(userPreferences.fontScale ?? 1.0).toStringAsFixed(1)}x)',
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14.0),
                    child: Column(
                      children: [
                        Slider(
                          value: userPreferences.fontScale ?? 1.0,
                          min: 0.8,
                          max: 1.3,
                          divisions: 5,
                          label:
                              '${(userPreferences.fontScale ?? 1.0).toStringAsFixed(1)}x',
                          onChanged: (value) async {
                            final updatedPreferences = userPreferences.copyWith(
                              fontScale: value,
                            );
                            await userPreferencesNotifier.updatePreferences(
                              updatedPreferences,
                            );
                            ref.read(analyticsServiceProvider).logEvent(
                              AnalyticsEvents.settingChanged,
                              {
                                AnalyticsParams.setting: 'font_scale',
                                AnalyticsParams.value: value.toStringAsFixed(1),
                              },
                            );
                          },
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('0.8x', style: TextStyle(fontSize: 12)),
                              Text('1.0x', style: TextStyle(fontSize: 12)),
                              Text('1.3x', style: TextStyle(fontSize: 12)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              MenuSection(
                label: 'Privacy',
                children: [
                  MenuTile(
                    icon: Iconsax.security_safe_copy,
                    title: 'Usage Analytics',
                    infoText:
                        'Share anonymous usage data to help improve the app',
                    trailing: Transform.scale(
                      scale: 0.8,
                      child: Switch(
                        value: userPreferences.analyticsEnabled,
                        thumbIcon: const WidgetStateProperty<Icon?>.fromMap({
                          WidgetState.selected: Icon(Icons.check_rounded),
                          WidgetState.any: Icon(Icons.close_rounded),
                        }),
                        onChanged: (value) async {
                          // Deliberately not logged: recording the moment
                          // someone opts out would defeat the opt-out.
                          await userPreferencesNotifier.toggleAnalytics(value);
                        },
                      ),
                    ),
                  ),
                ],
              ),

              if (widget.isDeveloperModeEnabled) ...[
                const SizedBox(height: 24),
                const DeveloperModeTiles(),
              ],

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDelaySlider({
    required String title,
    required double value,
    required double max,
    required int divisions,
    required List<String> labels,
    required ValueChanged<double> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14.0),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Slider(
            value: value,
            max: max,
            divisions: divisions,
            label: value.round().toString(),
            onChanged: onChanged,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [for (final label in labels) Text(label)],
            ),
          ),
        ],
      ),
    );
  }
}
