import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_new_shapes/material_new_shapes.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_motion.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/theme/breeze_tokens.dart';
import 'package:breeze/core/utils/haptics.dart';
import 'package:breeze/core/widgets/breeze_shape_widgets.dart';
import 'package:breeze/core/widgets/breeze_sky_backdrop.dart';
import 'package:breeze/core/widgets/pip_mascot.dart';
import 'package:breeze/data/providers/app_providers.dart';
import 'package:breeze/data/providers/settings_providers.dart';
import 'package:breeze/features/calendar/calendar_screen.dart';
import 'package:breeze/features/hub/hub_screen.dart';
import 'package:breeze/features/stats/stats_screen.dart';
import 'package:breeze/features/stream/stream_screen.dart';
import 'package:breeze/features/system/breeze_system_service.dart';
import 'package:breeze/features/timeline/timeline_screen.dart';

/// Root adaptive 3-tab app shell with a floating Material 3 Expressive pill
/// dock on compact screens and an expressive Pip-perched navigation rail on
/// desktop/tablet viewports.
class BreezeShell extends ConsumerStatefulWidget {
  const BreezeShell({super.key});

  @override
  ConsumerState<BreezeShell> createState() => _BreezeShellState();
}

class _BreezeShellState extends ConsumerState<BreezeShell>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  int _previousIndex = 0;
  bool _isTodayStreamOpen = false;
  late final AnimationController _tabAnim;
  StreamSubscription<Uri?>? _widgetClickSub;
  StreamSubscription<void>? _dbChangesSub;
  Timer? _widgetSyncDebounce;

  @override
  void initState() {
    super.initState();
    _tabAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
      value: 1.0,
    );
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
        _widgetSyncDebounce?.cancel();
        _widgetSyncDebounce = Timer(const Duration(milliseconds: 300), () {
          if (mounted) _syncWidget();
        });
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncWidget();
      });
    }
  }

  @override
  void dispose() {
    _widgetSyncDebounce?.cancel();
    _tabAnim.dispose();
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

  void _selectTab(int index) {
    if (index == _selectedIndex) return;
    BreezeHaptics.selection();
    setState(() {
      _previousIndex = _selectedIndex;
      _selectedIndex = index;
    });
    final reduce = BreezeMotion.shouldReduceMotion(
      context,
      override: ref.read(themeSettingsProvider).reduceMotion,
    );
    if (reduce) {
      _tabAnim.value = 1.0;
    } else {
      _tabAnim.forward(from: 0.0);
    }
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

  void _openTimeline() {
    if (!mounted) return;
    BreezeHaptics.lightTick();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const TimelineScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeSettings = ref.watch(themeSettingsProvider);
    final isCompact = BreezeLayout.isCompact(context);
    final reduce = BreezeMotion.shouldReduceMotion(
      context,
      override: themeSettings.reduceMotion,
    );
    final slideDirection = _selectedIndex >= _previousIndex ? 1.0 : -1.0;

    final stack = IndexedStack(
      index: _selectedIndex,
      children: [
        TickerMode(
          enabled: _selectedIndex == 0,
          child: HubScreen(
            onOpenStats: () => _selectTab(2),
            onWriteTap: _openToday,
          ),
        ),
        TickerMode(
          enabled: _selectedIndex == 1,
          child: CalendarScreen(isActive: _selectedIndex == 1),
        ),
        TickerMode(
          enabled: _selectedIndex == 2,
          child: StatsScreen(isActive: _selectedIndex == 2),
        ),
      ],
    );

    final tabContent = reduce
        ? stack
        : AnimatedBuilder(
            animation: _tabAnim,
            builder: (context, child) {
              final curved = BreezeMotion.enterCurve.transform(_tabAnim.value);
              final opacity = (0.35 + 0.65 * curved).clamp(0.0, 1.0);
              final dx = (1.0 - curved) * 14.0 * slideDirection;
              return FadeTransition(
                opacity: AlwaysStoppedAnimation(opacity),
                child: Transform.translate(
                  offset: Offset(dx, 0),
                  child: child,
                ),
              );
            },
            child: stack,
          );

    return Scaffold(
      body: BreezeSkyBackdrop(
        reduceMotion: themeSettings.reduceMotion,
        child: SafeArea(
          bottom: false,
          child: isCompact
              ? Stack(
                  children: [
                    Positioned.fill(child: tabContent),
                    Positioned(
                      left: BreezeSpacing.lg,
                      right: BreezeSpacing.lg,
                      bottom: 0,
                      child: SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _CompactFloatingDock(
                            selectedIndex: _selectedIndex,
                            onSelect: _selectTab,
                            onWriteTap: _openToday,
                            showWriteButton: _selectedIndex != 0,
                            reduceMotion: themeSettings.reduceMotion,
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              : Row(
                  children: [
                    _ExpressiveDesktopRail(
                      selectedIndex: _selectedIndex,
                      onSelect: _selectTab,
                      onWriteTap: _openToday,
                      onTimelineTap: _openTimeline,
                      reduceMotion: themeSettings.reduceMotion,
                    ),
                    Expanded(child: tabContent),
                  ],
                ),
        ),
      ),
    );
  }
}

class _CompactFloatingDock extends StatelessWidget {
  const _CompactFloatingDock({
    required this.selectedIndex,
    required this.onSelect,
    required this.onWriteTap,
    required this.reduceMotion,
    this.showWriteButton = true,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onWriteTap;
  final bool reduceMotion;
  final bool showWriteButton;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final pill = Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: isDark ? scheme.surfaceContainerHigh : colors.bubbleSurface,
        borderRadius: BreezeRadii.fullPill,
        border: Border.all(
          color: scheme.outlineVariant.withValues(
            alpha: isDark ? 0.6 : 0.72,
          ),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: colors.inkPrimary.withValues(alpha: 0.08),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Row(
        children: [
          _NavPillItem(
            icon: Symbols.home,
            label: 'Today',
            selected: selectedIndex == 0,
            reduceMotion: reduceMotion,
            onTap: () => onSelect(0),
          ),
          _NavPillItem(
            icon: Symbols.calendar_month,
            label: 'Calendar',
            selected: selectedIndex == 1,
            reduceMotion: reduceMotion,
            onTap: () => onSelect(1),
          ),
          _NavPillItem(
            icon: Symbols.bar_chart,
            label: 'Stats',
            selected: selectedIndex == 2,
            reduceMotion: reduceMotion,
            onTap: () => onSelect(2),
          ),
        ],
      ),
    );

    if (!showWriteButton) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 296),
          child: pill,
        ),
      );
    }

    return Row(
      children: [
        Expanded(child: pill),
        const SizedBox(width: BreezeSpacing.sm),
        _WriteActionFab(
          onTap: onWriteTap,
          reduceMotion: reduceMotion,
          compact: true,
        ),
      ],
    );
  }
}

class _ExpressiveDesktopRail extends StatelessWidget {
  const _ExpressiveDesktopRail({
    required this.selectedIndex,
    required this.onSelect,
    required this.onWriteTap,
    required this.onTimelineTap,
    required this.reduceMotion,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onWriteTap;
  final VoidCallback onTimelineTap;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        BreezeSpacing.md,
        BreezeSpacing.md,
        BreezeSpacing.xs,
        BreezeSpacing.md,
      ),
      child: Container(
        width: BreezeLayout.railWidth,
        padding: const EdgeInsets.symmetric(
          vertical: BreezeSpacing.md,
          horizontal: BreezeSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: isDark ? scheme.surfaceContainerLow : colors.bubbleSurface,
          borderRadius: BreezeRadii.heroCard,
          border: Border.all(
            color: scheme.outlineVariant.withValues(
              alpha: isDark ? 0.55 : 0.7,
            ),
          ),
        ),
        child: SingleChildScrollView(
          child: Column(
            children: [
              Tooltip(
                message: 'Open timeline',
                excludeFromSemantics: true,
                child: PipMascot(
                  size: 50,
                  mood: switch (selectedIndex) {
                    0 => PipMood.breezy,
                    1 => PipMood.calm,
                    _ => PipMood.happy,
                  },
                  reduceMotion: reduceMotion,
                  semanticLabel: 'Open timeline',
                  onTap: onTimelineTap,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Breeze',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: BreezeSpacing.md),
              _WriteActionFab(
                onTap: onWriteTap,
                reduceMotion: reduceMotion,
                compact: false,
              ),
              const SizedBox(height: BreezeSpacing.md),
              _RailItem(
                icon: Symbols.home,
                label: 'Today',
                selected: selectedIndex == 0,
                reduceMotion: reduceMotion,
                onTap: () => onSelect(0),
              ),
              const SizedBox(height: BreezeSpacing.xs),
              _RailItem(
                icon: Symbols.calendar_month,
                label: 'Calendar',
                selected: selectedIndex == 1,
                reduceMotion: reduceMotion,
                onTap: () => onSelect(1),
              ),
              const SizedBox(height: BreezeSpacing.xs),
              _RailItem(
                icon: Symbols.bar_chart,
                label: 'Stats',
                selected: selectedIndex == 2,
                reduceMotion: reduceMotion,
                onTap: () => onSelect(2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.reduceMotion,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool reduceMotion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);

    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: BreezePressable(
        reduceMotion: reduceMotion,
        isButton: true,
        selected: selected,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BreezeMorphBadge(
                startShape: MaterialShapes.circle,
                endShape: MaterialShapes.clover4Leaf,
                morphed: selected,
                size: 48,
                reduceMotion: reduceMotion,
                color: selected
                    ? scheme.primaryContainer
                    : Colors.transparent,
                child: Icon(
                  icon,
                  size: 22,
                  fill: selected ? 1 : 0,
                  color: selected ? scheme.primary : colors.inkMuted,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: selected ? scheme.primary : colors.inkMuted,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WriteActionFab extends StatelessWidget {
  const _WriteActionFab({
    required this.onTap,
    required this.reduceMotion,
    required this.compact,
  });

  final VoidCallback onTap;
  final bool reduceMotion;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (!compact) {
      return Tooltip(
        message: 'Write today',
        child: BreezePressable(
          reduceMotion: reduceMotion,
          isButton: true,
          semanticLabel: 'Write today',
          onTap: onTap,
          child: Container(
            width: 68,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: scheme.primary,
              borderRadius: BreezeRadii.medium,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Symbols.edit_square,
                  color: scheme.onPrimary,
                  size: 22,
                ),
                const SizedBox(height: 4),
                Text(
                  'Write',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: scheme.onPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return BreezePressable(
      reduceMotion: reduceMotion,
      isButton: true,
      semanticLabel: 'Write today',
      onTap: onTap,
      child: Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: scheme.primary,
          borderRadius: BreezeRadii.lg == 24
              ? const BorderRadius.all(Radius.circular(22))
              : BreezeRadii.medium,
          boxShadow: isDark
              ? null
              : [
                  BoxShadow(
                    color: scheme.primary.withValues(alpha: 0.28),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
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
    );
  }
}

class _NavPillItem extends StatelessWidget {
  const _NavPillItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.reduceMotion,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool reduceMotion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);

    return Expanded(
      flex: selected ? 22 : 11,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: BreezePressable(
          reduceMotion: reduceMotion,
          pressedScale: 0.94,
          isButton: true,
          selected: selected,
          semanticLabel: selected ? null : label,
          focusBorderRadius: BreezeRadii.fullPill,
          onTap: onTap,
          child: AnimatedContainer(
            duration:
                reduceMotion ? Duration.zero : BreezeMotion.stateDuration,
            curve: BreezeMotion.enterCurve,
            height: 50,
            padding: EdgeInsets.symmetric(horizontal: selected ? 10 : 2),
            decoration: BoxDecoration(
              color: selected ? scheme.primaryContainer : Colors.transparent,
              borderRadius: BreezeRadii.fullPill,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 20,
                  fill: selected ? 1 : 0,
                  color: selected
                      ? scheme.onPrimaryContainer
                      : colors.inkMuted,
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
                              color: scheme.onPrimaryContainer,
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
