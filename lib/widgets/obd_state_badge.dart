import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_colors.dart';
import '../providers/trip_provider.dart';

/// Badge reflecting the active OBD connection state (liveObd / simulatedObd / obdUnavailable)
class OBDStateBadge extends StatelessWidget {
  final bool compact;
  const OBDStateBadge({Key? key, this.compact = false}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final tripProvider = Provider.of<TripProvider>(context);
    final state = tripProvider.obdConnectionState;

    switch (state) {
      case OBDConnectionState.liveObd:
        return _badge(
          color: const Color(0xFF22C55E), // green-500
          dotColor: const Color(0xFF22C55E),
          label: compact ? 'LIVE OBD' : '● LIVE OBD',
          icon: Icons.bluetooth_connected,
          compact: compact,
        );
      case OBDConnectionState.obdUnavailable:
      default:
        return _badge(
          color: AppColors.textMuted,
          dotColor: AppColors.textMuted,
          label: compact ? 'OBD OFF' : 'OBD UNAVAILABLE',
          icon: Icons.bluetooth_disabled,
          compact: compact,
        );
    }
  }

  Widget _badge({
    required Color color,
    required Color dotColor,
    required String label,
    required IconData icon,
    required bool compact,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 14, vertical: compact ? 4 : 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 12 : 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: compact ? 10 : 12,
              fontWeight: FontWeight.bold,
              color: color,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}
