import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:breeze/core/utils/date_key.dart';
import 'package:breeze/core/utils/text_utils.dart';

void main() {
  group('DateKeyUtils', () {
    test('toDayKey and parseDayKey round-trip valid dates', () {
      final dt = DateTime(2026, 12, 14, 22, 30);
      final key = DateKeyUtils.toDayKey(dt);
      expect(key, '2026-12-14');
      expect(DateKeyUtils.parseDayKey(key), DateTime(2026, 12, 14));
    });

    test('parseDayKey rejects invalid rollover calendar dates', () {
      expect(() => DateKeyUtils.parseDayKey('2026-02-30'), throwsFormatException);
      expect(() => DateKeyUtils.parseDayKey('2025-02-29'), throwsFormatException);
      expect(() => DateKeyUtils.parseDayKey('2026-04-31'), throwsFormatException);
      expect(() => DateKeyUtils.parseDayKey('bad-key'), throwsFormatException);
    });

    test('isWithinTenMinutes checks inclusive 10-minute boundary', () {
      final base = DateTime(2026, 12, 14, 8, 45);
      expect(
        DateKeyUtils.isWithinTenMinutes(base, base.add(const Duration(minutes: 10))),
        isTrue,
      );
      expect(
        DateKeyUtils.isWithinTenMinutes(
          base,
          base.add(const Duration(minutes: 10, seconds: 1)),
        ),
        isFalse,
      );
    });
  });

  group('TextUtils', () {
    test('countWords handles empty and multi-line whitespace', () {
      expect(TextUtils.countWords('   \n '), 0);
      expect(TextUtils.countWords('Morning coffee\non the porch.'), 5);
    });

    test('extractInlineTags captures tags and ignores headings & hex codes', () {
      const body = '# Heading\nFeeling #Calm and #morning-walk #ff7a59 #calm';
      expect(TextUtils.extractInlineTags(body), ['calm', 'morning-walk']);
    });

    test('toggleCheckboxAtLine flips only the target line', () {
      const body = '- [ ] First\n- [x] Second\nNormal line';
      final step1 = TextUtils.toggleCheckboxAtLine(body, 0);
      expect(step1, '- [x] First\n- [x] Second\nNormal line');
      final step2 = TextUtils.toggleCheckboxAtLine(step1, 1);
      expect(step2, '- [x] First\n- [ ] Second\nNormal line');
    });

    test('wrapSelection wraps and unwraps bold formatting', () {
      final controller = TextEditingController(text: 'hello world')
        ..selection = const TextSelection(baseOffset: 6, extentOffset: 11);
      TextUtils.wrapSelection(controller, '**', '**');
      expect(controller.text, 'hello **world**');

      TextUtils.wrapSelection(controller, '**', '**');
      expect(controller.text, 'hello world');
      controller.dispose();
    });

    test('toggleLinePrefix switches bullet and checklist cleanly', () {
      final controller = TextEditingController(text: 'buy milk')
        ..selection = const TextSelection.collapsed(offset: 8);
      TextUtils.toggleLinePrefix(controller, '- ');
      expect(controller.text, '- buy milk');

      TextUtils.toggleLinePrefix(controller, '- [ ] ');
      expect(controller.text, '- [ ] buy milk');

      TextUtils.toggleLinePrefix(controller, '- [ ] ');
      expect(controller.text, 'buy milk');
      controller.dispose();
    });
  });
}
