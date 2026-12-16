import 'package:flutter/widgets.dart';

/// Text, inline tag, checkbox, and quick-formatting helpers for journal entries.
abstract final class TextUtils {
  static final RegExp _whitespaceRegExp = RegExp(r'\s+');
  static final RegExp _inlineTagRegExp = RegExp(
    r'(?:^|\s)#([a-zA-Z][a-zA-Z0-9_-]{0,31})\b',
  );
  static final RegExp _hexColorRegExp = RegExp(
    r'^[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$',
  );
  static final RegExp _checkboxLineRegExp = RegExp(
    r'^(\s*[-*+]\s+)\[([ xX])\](.*)$',
  );

  /// Counts whitespace-delimited words in [text].
  static int countWords(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return 0;
    return trimmed.split(_whitespaceRegExp).length;
  }

  /// Extracts unique lowercase `#tag` tokens from [text], preserving order.
  ///
  /// Markdown headings (`# Title`) and 6/8-digit hex colors (`#ff7a59`) are ignored.
  static List<String> extractInlineTags(String text) {
    final tags = <String>{};
    for (final match in _inlineTagRegExp.allMatches(text)) {
      final raw = match.group(1);
      if (raw == null) continue;
      if (_hexColorRegExp.hasMatch(raw)) continue;
      tags.add(raw.toLowerCase());
    }
    return tags.toList(growable: false);
  }

  /// Toggles `- [ ]` <-> `- [x]` on [lineIndex] of [body].
  static String toggleCheckboxAtLine(String body, int lineIndex) {
    final normalized = body.replaceAll('\r\n', '\n');
    final lines = normalized.split('\n');
    if (lineIndex < 0 || lineIndex >= lines.length) {
      return body;
    }

    final match = _checkboxLineRegExp.firstMatch(lines[lineIndex]);
    if (match == null) {
      return body;
    }

    final prefix = match.group(1)!;
    final state = match.group(2)!;
    final rest = match.group(3)!;
    final nextState = state == ' ' ? 'x' : ' ';
    lines[lineIndex] = '$prefix[$nextState]$rest';
    return lines.join('\n');
  }

  /// Wraps the current selection in [controller] with [prefix] and [suffix],
  /// or unwraps it if already wrapped.
  static void wrapSelection(
    TextEditingController controller,
    String prefix,
    String suffix,
  ) {
    final value = controller.value;
    final text = value.text;
    final selection = value.selection;

    final start = selection.isValid ? selection.start : text.length;
    final end = selection.isValid ? selection.end : text.length;

    if (start == end) {
      final newText = text.replaceRange(start, end, '$prefix$suffix');
      controller.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: start + prefix.length),
      );
      return;
    }

    final selected = text.substring(start, end);
    if (selected.startsWith(prefix) &&
        selected.endsWith(suffix) &&
        selected.length >= prefix.length + suffix.length) {
      final unwrapped = selected.substring(
        prefix.length,
        selected.length - suffix.length,
      );
      final newText = text.replaceRange(start, end, unwrapped);
      controller.value = TextEditingValue(
        text: newText,
        selection: TextSelection(
          baseOffset: start,
          extentOffset: start + unwrapped.length,
        ),
      );
      return;
    }

    final hasOuterWrap =
        start >= prefix.length &&
        end + suffix.length <= text.length &&
        text.substring(start - prefix.length, start) == prefix &&
        text.substring(end, end + suffix.length) == suffix;
    if (hasOuterWrap) {
      final newText = text
          .replaceRange(end, end + suffix.length, '')
          .replaceRange(start - prefix.length, start, '');
      controller.value = TextEditingValue(
        text: newText,
        selection: TextSelection(
          baseOffset: start - prefix.length,
          extentOffset: end - prefix.length,
        ),
      );
      return;
    }

    final wrapped = '$prefix$selected$suffix';
    final newText = text.replaceRange(start, end, wrapped);
    controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection(
        baseOffset: start + prefix.length,
        extentOffset: end + prefix.length,
      ),
    );
  }

  /// Toggles a line-start [prefix] (such as `'- '` or `'- [ ] '`) on all
  /// lines covered by the current selection in [controller].
  static void toggleLinePrefix(
    TextEditingController controller,
    String prefix,
  ) {
    final value = controller.value;
    final text = value.text;
    final selection = value.selection;

    final start = selection.isValid ? selection.start : text.length;
    final end = selection.isValid ? selection.end : text.length;

    final lineStart = start == 0 ? 0 : text.lastIndexOf('\n', start - 1) + 1;
    final rawLineEnd = text.indexOf('\n', end);
    final lineEnd = rawLineEnd == -1 ? text.length : rawLineEnd;

    final block = text.substring(lineStart, lineEnd);
    final lines = block.split('\n');

    final allHavePrefix = lines.every(
      (line) => line.startsWith(prefix) || line.trim().isEmpty,
    ) && lines.any((line) => line.startsWith(prefix));

    final updatedLines = lines.map((line) {
      if (allHavePrefix) {
        return line.startsWith(prefix) ? line.substring(prefix.length) : line;
      }
      if (line.startsWith(prefix)) {
        return line;
      }
      // Avoid stacking `- [ ] - item` or `- - [ ] item`.
      if (prefix == '- [ ] ' && line.startsWith('- ')) {
        return '$prefix${line.substring(2)}';
      }
      if (prefix == '- ' &&
          (line.startsWith('- [ ] ') ||
              line.startsWith('- [x] ') ||
              line.startsWith('- [X] '))) {
        return '- ${line.substring(6)}';
      }
      return '$prefix$line';
    }).toList();

    final replacement = updatedLines.join('\n');
    final newText = text.replaceRange(lineStart, lineEnd, replacement);
    final cursorOffset = lineStart + replacement.length;

    controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: cursorOffset),
    );
  }
}
