import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/utils/haptics.dart';
import 'package:breeze/data/providers/app_providers.dart';
import 'package:breeze/data/providers/settings_providers.dart';
import 'package:breeze/features/settings/widgets/backup_section.dart';
import 'package:breeze/features/system/breeze_system_service.dart';

/// App-wide settings for Capture, Appearance, Offline Backup, and Privacy.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _canPinWidget = false;

  @override
  void initState() {
    super.initState();
    _checkPinSupport();
  }

  Future<void> _checkPinSupport() async {
    final supported = await BreezeSystemService.canPinWidget();
    if (mounted && supported) {
      setState(() => _canPinWidget = true);
    }
  }

  Future<void> _toggleReminder(bool enabled) async {
    final notifier = ref.read(appSettingsProvider.notifier);
    final current = ref.read(appSettingsProvider);
    if (!enabled) {
      await BreezeSystemService.cancelDailyReminder();
      await notifier.setReminder(enabled: false);
      return;
    }

    final granted = await BreezeSystemService.requestReminderPermission();
    if (!granted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Notification permission is needed for daily reminders.'),
          ),
        );
      }
      return;
    }

    await BreezeSystemService.scheduleDailyReminder(
      hour: current.reminderHour,
      minute: current.reminderMinute,
    );
    await notifier.setReminder(enabled: true);
    BreezeHaptics.lightTick();
  }

  Future<void> _pickReminderTime() async {
    final current = ref.read(appSettingsProvider);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: current.reminderHour,
        minute: current.reminderMinute,
      ),
    );
    if (picked == null || !mounted) return;

    await ref.read(appSettingsProvider.notifier).setReminder(
          enabled: true,
          hour: picked.hour,
          minute: picked.minute,
        );
    await BreezeSystemService.scheduleDailyReminder(
      hour: picked.hour,
      minute: picked.minute,
    );
    BreezeHaptics.lightTick();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final themeSettings = ref.watch(themeSettingsProvider);
    final appSettings = ref.watch(appSettingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          _SectionCard(
            title: 'Capture & Reminders',
            children: [
              SwitchListTile(
                secondary: Icon(Symbols.bolt, color: scheme.primary),
                title: const Text("Launch straight to Today's Stream"),
                subtitle: const Text(
                  'Open directly into writing. Tap Back to visit Today Hub.',
                ),
                value: appSettings.launchToTodayStream,
                onChanged: (val) {
                  BreezeHaptics.selection();
                  ref
                      .read(appSettingsProvider.notifier)
                      .setLaunchToTodayStream(val);
                },
              ),
              Divider(
                height: 1,
                indent: 18,
                endIndent: 18,
                color: scheme.outlineVariant.withValues(alpha: 0.35),
              ),
              SwitchListTile(
                secondary: Icon(
                  Symbols.notifications_active,
                  color: appSettings.reminderEnabled
                      ? colors.streakAccent
                      : colors.inkMuted,
                ),
                title: const Text('Daily reminder'),
                subtitle: Text(
                  Platform.isAndroid
                      ? (appSettings.reminderEnabled
                          ? 'Every day at ${appSettings.formattedReminderTime}'
                          : 'Gentle offline nudge at ${appSettings.formattedReminderTime}')
                      : 'Local notification reminder (Android)',
                ),
                value: appSettings.reminderEnabled,
                onChanged: _toggleReminder,
              ),
              if (appSettings.reminderEnabled) ...[
                Divider(
                  height: 1,
                  indent: 18,
                  endIndent: 18,
                  color: scheme.outlineVariant.withValues(alpha: 0.35),
                ),
                ListTile(
                  leading: Icon(Symbols.schedule, color: scheme.primary),
                  title: const Text('Reminder time'),
                  trailing: Text(
                    appSettings.formattedReminderTime,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: scheme.primary,
                        ),
                  ),
                  onTap: _pickReminderTime,
                ),
              ],
              if (_canPinWidget) ...[
                Divider(
                  height: 1,
                  indent: 18,
                  endIndent: 18,
                  color: scheme.outlineVariant.withValues(alpha: 0.35),
                ),
                ListTile(
                  leading: Icon(Symbols.widgets, color: scheme.primary),
                  title: const Text('Add Home Screen Widget'),
                  subtitle: const Text('One-tap shortcut straight to Today'),
                  onTap: () => BreezeSystemService.requestPinWidget(),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          _SectionCard(
            title: 'Appearance',
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Theme mode',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ThemeMode.values.map((mode) {
                        final label = switch (mode) {
                          ThemeMode.system => 'System',
                          ThemeMode.light => 'Light',
                          ThemeMode.dark => 'Dark',
                        };
                        return ChoiceChip(
                          label: Text(label),
                          selected: themeSettings.themeMode == mode,
                          onSelected: (_) {
                            BreezeHaptics.selection();
                            ref
                                .read(themeSettingsProvider.notifier)
                                .setThemeMode(mode);
                          },
                        );
                      }).toList(growable: false),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Color palette',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: BreezePaletteId.values.map((palette) {
                        return ChoiceChip(
                          label: Text(palette.label),
                          selected: themeSettings.paletteId == palette,
                          onSelected: (_) {
                            BreezeHaptics.selection();
                            ref
                                .read(themeSettingsProvider.notifier)
                                .setPalette(palette);
                          },
                        );
                      }).toList(growable: false),
                    ),
                  ],
                ),
              ),
              Divider(
                height: 1,
                indent: 18,
                endIndent: 18,
                color: scheme.outlineVariant.withValues(alpha: 0.35),
              ),
              SwitchListTile(
                secondary: Icon(Symbols.motion_photos_off, color: colors.inkMuted),
                title: const Text('Reduce motion'),
                subtitle: const Text('Minimize spring and slide animations'),
                value: themeSettings.reduceMotion,
                onChanged: (val) {
                  BreezeHaptics.selection();
                  ref.read(themeSettingsProvider.notifier).setReduceMotion(val);
                },
              ),
            ],
          ),
          const SizedBox(height: 14),
          const BackupSection(),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: scheme.primary.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Symbols.shield_lock, color: scheme.primary, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '100% Local & Offline',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Breeze requests zero internet permission. Everything stays in your local SQLite journal and local media folder.',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: colors.inkMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);

    return Material(
      color: colors.bubbleSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: 0.42),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          ...children,
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}
