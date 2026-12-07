import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'decimal_input_formatter.dart';

Future<double?> showBodyWeightEntryDialog(
  BuildContext context, {
  double? initialWeight,
}) {
  return showDialog<double>(
    context: context,
    builder: (_) => _BodyWeightEntryDialog(initialWeight: initialWeight),
  );
}

class _BodyWeightEntryDialog extends StatefulWidget {
  final double? initialWeight;

  const _BodyWeightEntryDialog({required this.initialWeight});

  @override
  State<_BodyWeightEntryDialog> createState() => _BodyWeightEntryDialogState();
}

class _BodyWeightEntryDialogState extends State<_BodyWeightEntryDialog> {
  late final TextEditingController _controller;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialWeight?.toStringAsFixed(1) ?? '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final weightKg = double.tryParse(_controller.text);
    if (weightKg == null || !weightKg.isFinite || weightKg <= 0) {
      setState(() => _errorMessage = 'Enter a weight greater than zero.');
      return;
    }

    Navigator.pop(context, weightKg);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surfaceHigh,
      title: const Text('Log body weight'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [decimalInputFormatter],
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _save(),
        onChanged: (_) {
          if (_errorMessage != null) setState(() => _errorMessage = null);
        },
        decoration: InputDecoration(
          labelText: 'Weight',
          suffixText: 'kg',
          errorText: _errorMessage,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
