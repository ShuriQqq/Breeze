import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/utils/haptics.dart';
import 'package:breeze/data/providers/app_providers.dart';
import 'package:breeze/data/providers/settings_providers.dart';
import 'package:breeze/features/calendar/calendar_screen.dart';
import 'package:breeze/features/hub/hub_screen.dart';
import 'package:breeze/features/stats/stats_screen.dart';
import 'package:breeze/features/stream/stream_screen.dart';
import 'package:breeze/features/system/breeze_system_service.dart';

/// Root 3-tab app shell with a floating Material 3 Expressive pill nav bar.
class BreezeShell extends ConsumerStatefulWidget {
  const BreezeShell({super.key});

  @override
  ConsumerState<BreezeShell> createState() => _BreezeShellState();
}

class _BreezeShellState extends ConsumerState<BreezeShell> {
  int _selectedIndex = 0;
  bool _isTodayStreamOpen = false;
  StreamSubscription<Uri?>? _widgetClickSub;
  StreamSubscription<void>? _dbChangesSub;

  @override
  void initState() {
    super.initState();
    final launchToToday = ref.read(appSettingsProvider).launchToTodayStream ||
        ref.read(initialLaunchToTodayProvider);
    if (launchToToday) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _openToday(animated: false, fromExternalTrigger: true);
      });
    }

    _widgetClickSub = BreezeSystemService.listenForLaunchTriggers(
      onOpenToday: () => _openToday(animated: false, fromExternalTrigger: true),
    );

    if (Platform.isAndroid) {
      _dbChangesSub = ref.read(breezeDatabaseProvider).changes.listen((_) {
        _syncWidget();
      });
      _syncWidget();
    }
  }

  @override
  void dispose() {
    _widgetClickSub?.cancel();
    _dbChangesSub?.cancel();
    super.dispose();
  }

  Future<void> _syncWidget() async {
    await BreezeSystemService.syncHomeWidget(
      hubRepository: ref.read(hubRepositoryProvider),
      journalRepository: ref.read(journalRepositoryProvider),
    );
  }

  void _openToday({bool animated = true, bool fromExternalTrigger = false}) {
    if (!mounted) return;
    if (_isTodayStreamOpen) {
      Navigator.of(context).popUntil(
        (route) =>
            route.settings.name == StreamScreen.todayRouteName || route.isFirst,
      );
      ref.read(todayCaptureRequestProvider.notifier).state++;
      return;
    }

    if (fromExternalTrigger) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }

    _isTodayStreamOpen = true;
    if (animated) BreezeHaptics.lightTick();
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            settings: const RouteSettings(name: StreamScreen.todayRouteName),
            builder: (_) => StreamScreen(
              initialDate: DateTime.now(),
              requestKeyboardOnOpen: true,
            ),
          ),
        )
        .whenComplete(() {
      _isTodayStreamOpen = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            IndexedStack(
              index: _selectedIndex,
              children: const [
                HubScreen(),
                CalendarScreen(),
                StatsScreen(),
              ],
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 62,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(
                            color: colors.bubbleSurface,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color:
                                  scheme.outlineVariant.withValues(alpha: 0.45),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.1),
                                blurRadius: 18,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              _NavPillItem(
                                icon: Symbols.home,
                                label: 'Today',
                                selected: _selectedIndex == 0,
                                onTap: () {
                                  BreezeHaptics.selection();
                                  setState(() => _selectedIndex = 0);
                                },
                              ),
                              _NavPillItem(
                                icon: Symbols.calendar_month,
                                label: 'Calendar',
                                selected: _selectedIndex == 1,
                                onTap: () {
                                  BreezeHaptics.selection();
                                  setState(() => _selectedIndex = 1);
                                },
                              ),
                              _NavPillItem(
                                icon: Symbols.bar_chart,
                                label: 'Stats',
                                selected: _selectedIndex == 2,
                                onTap: () {
                                  BreezeHaptics.selection();
                                  setState(() => _selectedIndex = 2);
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      BreezePressable(
                        onTap: _openToday,
                        child: Container(
                          height: 62,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: scheme.primary,
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: [
                              BoxShadow(
                                color: scheme.primary.withValues(alpha: 0.28),
                                blurRadius: 14,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Symbols.edit_square,
                                color: scheme.onPrimary,
                                size: 20,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Write',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(color: scheme.onPrimary),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavPillItem extends StatelessWidget {
  const _NavPillItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);

    return Expanded(
      flex: selected ? 22 : 11,
      child: Tooltip(
        message: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: BreezeMotion.microDuration,
            height: 50,
            padding: EdgeInsets.symmetric(horizontal: selected ? 8 : 2),
            decoration: BoxDecoration(
              color: selected
                  ? scheme.primary.withValues(alpha: 0.14)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 20,
                  fill: selected ? 1 : 0,
                  color: selected ? scheme.primary : colors.inkMuted,
                ),
                if (selected) ...[
                  const SizedBox(width: 6),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        label,
                        maxLines: 1,
                        softWrap: false,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              fontSize: 13,
                              color: scheme.primary,
                            ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
