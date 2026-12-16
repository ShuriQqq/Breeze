import 'package:flutter/material.dart';

/// Opens an expressive bottom sheet to edit an entry's body in place.
Future<String?> showEditEntrySheet(
  BuildContext context, {
  required String initialBody,
  bool allowEmpty = false,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _EditEntrySheet(
      initialBody: initialBody,
      allowEmpty: allowEmpty,
    ),
  );
}

class _EditEntrySheet extends StatefulWidget {
  const _EditEntrySheet({
    required this.initialBody,
    required this.allowEmpty,
  });

  final String initialBody;
  final bool allowEmpty;

  @override
  State<_EditEntrySheet> createState() => _EditEntrySheetState();
}

class _EditEntrySheetState extends State<_EditEntrySheet> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialBody);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Edit thought',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: true,
            minLines: 3,
            maxLines: 8,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              filled: true,
              fillColor: scheme.surfaceContainer,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.all(16),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: 8),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _controller,
                builder: (context, value, _) {
                  final canSave =
                      widget.allowEmpty || value.text.trim().isNotEmpty;
                  return FilledButton(
                    onPressed: canSave
                        ? () => Navigator.of(context).pop(value.text)
                        : null,
                    child: const Text('Save'),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
