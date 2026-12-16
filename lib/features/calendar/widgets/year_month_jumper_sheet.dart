import 'package:flutter/material.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/utils/haptics.dart';

/// Fast 2-tap Year + Month picker sheet for jumping across 500+ day histories.
Future<({int year, int month})?> showYearMonthJumperSheet(
  BuildContext context, {
  required int initialYear,
  required int initialMonth,
  List<int> activeYears = const [],
}) {
  return showModalBottomSheet<({int year, int month})>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _YearMonthJumperSheet(
      initialYear: initialYear,
      initialMonth: initialMonth,
      activeYears: activeYears,
    ),
  );
}

class _YearMonthJumperSheet extends StatefulWidget {
  const _YearMonthJumperSheet({
    required this.initialYear,
    required this.initialMonth,
    required this.activeYears,
  });

  final int initialYear;
  final int initialMonth;
  final List<int> activeYears;

  @override
  State<_YearMonthJumperSheet> createState() => _YearMonthJumperSheetState();
}

class _YearMonthJumperSheetState extends State<_YearMonthJumperSheet> {
  static const _monthNames = [
    'Jan', 'Feb', 'Mar', 'Apr',
    'May', 'Jun', 'Jul', 'Aug',
    'Sep', 'Oct', 'Nov', 'Dec',
  ];

  late int _selectedYear;
  late final List<int> _years;

  @override
  void initState() {
    super.initState();
    _selectedYear = widget.initialYear;
    final currentYear = DateTime.now().year;
    final set = <int>{
      currentYear,
      currentYear - 1,
      currentYear - 2,
      widget.initialYear,
      ...widget.activeYears,
    };
    _years = set.toList()..sort((a, b) => b.compareTo(a));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Jump to month',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _years.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final year = _years[i];
                  final selected = year == _selectedYear;
                  return ChoiceChip(
                    label: Text(year.toString()),
                    selected: selected,
                    onSelected: (_) {
                      BreezeHaptics.selection();
                      setState(() => _selectedYear = year);
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 12,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.9,
              ),
              itemBuilder: (context, index) {
                final month = index + 1;
                final isCurrent =
                    _selectedYear == widget.initialYear &&
                    month == widget.initialMonth;
                return Material(
                  color: isCurrent
                      ? scheme.primary
                      : scheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      BreezeHaptics.lightTick();
                      Navigator.of(context).pop((
                        year: _selectedYear,
                        month: month,
                      ));
                    },
                    child: Center(
                      child: Text(
                        _monthNames[index],
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: isCurrent
                                  ? scheme.onPrimary
                                  : colors.inkPrimary,
                            ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
