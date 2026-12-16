import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:breeze/core/theme/breeze_palette.dart';
import 'package:breeze/core/utils/haptics.dart';

/// Lightweight Markdown-light renderer for Breeze entries.
///
/// Supports `**bold**`, `*italic*`, `- bullets`, interactive `- [ ]` / `- [x]`
/// checkboxes, and subtle inline `#tag` pills.
class EntryMarkdownBody extends StatelessWidget {
  const EntryMarkdownBody({
    super.key,
    required this.body,
    this.onToggleCheckbox,
    this.onTagTap,
  });

  final String body;
  final void Function(int lineIndex)? onToggleCheckbox;
  final void Function(String tag)? onTagTap;

  static final RegExp _checkboxRegExp = RegExp(
    r'^\s*[-*+]\s+\[([ xX])\]\s?(.*)$',
  );
  static final RegExp _bulletRegExp = RegExp(r'^\s*[-*+]\s+(.*)$');
  static final RegExp _inlineTokenRegExp = RegExp(
    r'(\*\*[^*\n]+?\*\*|\*[^*\n]+?\*|(?:^|(?<=\s))#[a-zA-Z][a-zA-Z0-9_-]{0,31}\b)',
  );
  static final RegExp _hexColorRegExp = RegExp(
    r'^#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$',
  );

  @override
  Widget build(BuildContext context) {
    final lines = body.replaceAll('\r\n', '\n').split('\n');
    final children = <Widget>[];

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (line.trim().isEmpty) {
        if (i > 0 && i < lines.length - 1) {
          children.add(const SizedBox(height: 6));
        }
        continue;
      }

      final checkboxMatch = _checkboxRegExp.firstMatch(line);
      if (checkboxMatch != null) {
        final checked = checkboxMatch.group(1) != ' ';
        final content = checkboxMatch.group(2) ?? '';
        children.add(
          _CheckboxLine(
            checked: checked,
            content: content,
            onTap: onToggleCheckbox == null
                ? null
                : () {
                    BreezeHaptics.lightTick();
                    onToggleCheckbox!(i);
                  },
            spanBuilder: (style) => _buildInlineSpans(context, content, style),
          ),
        );
        continue;
      }

      final bulletMatch = _bulletRegExp.firstMatch(line);
      if (bulletMatch != null) {
        final content = bulletMatch.group(1) ?? '';
        children.add(
          _BulletLine(
            spanBuilder: (style) => _buildInlineSpans(context, content, style),
          ),
        );
        continue;
      }

      final baseStyle = Theme.of(context).textTheme.bodyLarge!;
      children.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 1.5),
          child: Text.rich(
            TextSpan(
              style: baseStyle,
              children: _buildInlineSpans(context, line, baseStyle),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }

  List<InlineSpan> _buildInlineSpans(
    BuildContext context,
    String text,
    TextStyle baseStyle,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final spans = <InlineSpan>[];
    var cursor = 0;

    for (final match in _inlineTokenRegExp.allMatches(text)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      final token = match.group(0)!;
      if (token.startsWith('**') && token.endsWith('**') && token.length > 4) {
        spans.add(
          TextSpan(
            text: token.substring(2, token.length - 2),
            style: baseStyle.copyWith(fontWeight: FontWeight.w700),
          ),
        );
      } else if (token.startsWith('*') &&
          token.endsWith('*') &&
          token.length > 2) {
        spans.add(
          TextSpan(
            text: token.substring(1, token.length - 1),
            style: baseStyle.copyWith(fontStyle: FontStyle.italic),
          ),
        );
      } else if (token.startsWith('#') && !_hexColorRegExp.hasMatch(token)) {
        final tag = token.substring(1).toLowerCase();
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: GestureDetector(
              onTap: onTagTap == null ? null : () => onTagTap!(tag),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 1),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  token,
                  style: baseStyle.copyWith(
                    fontSize: 13.5,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                    color: scheme.primary,
                  ),
                ),
              ),
            ),
          ),
        );
      } else {
        spans.add(TextSpan(text: token));
      }
      cursor = match.end;
    }

    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }
    return spans;
  }
}

class _CheckboxLine extends StatelessWidget {
  const _CheckboxLine({
    required this.checked,
    required this.content,
    required this.onTap,
    required this.spanBuilder,
  });

  final bool checked;
  final String content;
  final VoidCallback? onTap;
  final List<InlineSpan> Function(TextStyle style) spanBuilder;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = BreezeColors.of(context);
    final baseStyle = Theme.of(context).textTheme.bodyLarge!;
    final effectiveStyle = checked
        ? baseStyle.copyWith(
            color: colors.inkMuted,
            decoration: TextDecoration.lineThrough,
            decorationColor: colors.inkMuted.withValues(alpha: 0.7),
          )
        : baseStyle;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 3, right: 10),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: checked ? scheme.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: checked
                        ? scheme.primary
                        : colors.inkMuted.withValues(alpha: 0.65),
                    width: 1.6,
                  ),
                ),
                child: checked
                    ? Icon(
                        Symbols.check,
                        size: 14,
                        color: scheme.onPrimary,
                        weight: 700,
                      )
                    : null,
              ),
            ),
            Expanded(
              child: Text.rich(
                TextSpan(
                  style: effectiveStyle,
                  children: spanBuilder(effectiveStyle),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BulletLine extends StatelessWidget {
  const _BulletLine({required this.spanBuilder});

  final List<InlineSpan> Function(TextStyle style) spanBuilder;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final baseStyle = Theme.of(context).textTheme.bodyLarge!;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 9, right: 10, left: 4),
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.8),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: baseStyle,
                children: spanBuilder(baseStyle),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
