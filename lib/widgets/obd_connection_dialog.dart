import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../providers/trip_provider.dart';

/// Updated OBD connection dialog — NO simulated mode option
/// Returns OBDConnectionState.liveObd or null (cancelled)
Future<OBDConnectionState?> showOBDConnectionDialog(BuildContext context) {
  return showDialog<OBDConnectionState>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => const _OBDConnectionDialog(),
  );
}

class _OBDConnectionDialog extends StatelessWidget {
  const _OBDConnectionDialog({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.cardBgLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.accentMint.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.bluetooth_searching,
                color: AppColors.accentMint, size: 22),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Connect OBD Dongle',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Real OBD data is required for accurate Vehicle Health Scoring.',
            style: TextStyle(
                fontSize: 13, color: AppColors.textSecondary, height: 1.5),
          ),
          const SizedBox(height: 12),
          // Steps
          _Step(number: '1', text: 'Plug ELM327 dongle into OBD-II port (under dashboard)'),
          _Step(number: '2', text: 'Pair with phone via Bluetooth settings'),
          _Step(number: '3', text: 'Place phone flat on dashboard'),
          _Step(number: '4', text: 'Tap Connect & Start Trip'),
        ],
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Connect & Start ──
            ElevatedButton.icon(
              onPressed: () => Navigator.of(context).pop(OBDConnectionState.liveObd),
              icon: const Icon(Icons.bluetooth_connected, size: 18),
              label: const Text('Connect & Start Trip'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentMint,
                foregroundColor: Colors.black87,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
            const SizedBox(height: 8),
            // ── Cancel ──
            TextButton(
              onPressed: () => Navigator.of(context).pop(null),
              child: const Text('Cancel',
                  style: TextStyle(color: AppColors.textSecondary)),
            ),
          ],
        ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  final String number;
  final String text;

  const _Step({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: AppColors.accentMint.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(number,
                  style: const TextStyle(
                      color: AppColors.accentMint,
                      fontSize: 11,
                      fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 12, height: 1.4)),
          ),
        ],
      ),
    );
  }
}
