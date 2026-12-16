import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/config/app_config.dart';
import '../theme/app_theme.dart';

class OwnerPinDialog extends StatefulWidget {
  const OwnerPinDialog({super.key});

  static Future<bool> show(BuildContext context) async {
    final unlocked = await showDialog<bool>(
      context: context,
      builder: (_) => const OwnerPinDialog(),
    );
    return unlocked ?? false;
  }

  @override
  State<OwnerPinDialog> createState() => _OwnerPinDialogState();
}

class _OwnerPinDialogState extends State<OwnerPinDialog> {
  final _pinController = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  void _verifyPin() {
    final entered = _pinController.text.trim();
    if (entered == AppConfig.defaultOwnerPin) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _errorText = 'Incorrect PIN. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Row(
        children: [
          Icon(Icons.lock_outline_rounded, color: AppTheme.primary),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Owner Access',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Enter the 4-digit Owner PIN to manage stock, prices, restocks, and incoming hostel orders.',
            style: TextStyle(fontSize: 13, color: AppTheme.muted),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('owner_pin_field'),
            controller: _pinController,
            autofocus: true,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: 8,
            ),
            decoration: InputDecoration(
              counterText: '',
              hintText: '••••',
              errorText: _errorText,
            ),
            onSubmitted: (_) => _verifyPin(),
            onChanged: (_) {
              if (_errorText != null) {
                setState(() => _errorText = null);
              }
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _verifyPin,
          child: const Text('Unlock'),
        ),
      ],
    );
  }
}
