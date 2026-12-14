import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../core/constants/app_colors.dart';
import '../providers/history_provider.dart';
import '../models/trip_record.dart';

class TripHistoryScreen extends StatelessWidget {
  final Function(TripRecord) onSelectTrip;

  const TripHistoryScreen({
    Key? key,
    required this.onSelectTrip,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final historyProvider = Provider.of<HistoryProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('TRIP HISTORY'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => historyProvider.loadTrips(),
          ),
        ],
      ),
      body: SafeArea(
        child: historyProvider.isLoading
            ? const Center(child: CircularProgressIndicator(color: AppColors.accentMint))
            : historyProvider.trips.isEmpty
                ? _buildEmptyState()
                : CustomScrollView(
                    slivers: [
                      // Header Stats Overview Card
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            children: [
                              Card(
                                color: AppColors.cardBgLight,
                                child: Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                                    children: [
                                      _buildHeaderStat(
                                        'TOTAL TRIPS',
                                        '${historyProvider.totalTripsCount}',
                                        AppColors.secondaryTeal,
                                      ),
                                      Container(
                                          width: 1,
                                          height: 36,
                                          color: AppColors.dividerColor),
                                      _buildHeaderStat(
                                        'AVG VHS SCORE',
                                        '${historyProvider.overallAverageScore.round()}',
                                        AppColors.getScoreColor(
                                            historyProvider.overallAverageScore),
                                        subtitle: 'weighted',
                                      ),
                                      Container(
                                          width: 1,
                                          height: 36,
                                          color: AppColors.dividerColor),
                                      _buildHeaderStat(
                                        'TOTAL DRIVE',
                                        '${historyProvider.totalMinutesDriven.toStringAsFixed(0)} min',
                                        AppColors.accentMint,
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              // B1: Low confidence banner
                              if (!historyProvider.hasEnoughData)
                                Container(
                                  margin: const EdgeInsets.only(top: 8),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.secondaryTeal.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                        color: AppColors.secondaryTeal.withOpacity(0.4)),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.info_outline,
                                          size: 16, color: AppColors.secondaryTeal),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Low Confidence — More Trips Needed\n'
                                          '${historyProvider.confidenceMessage}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.secondaryTeal,
                                            height: 1.4,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                              // B2: Estimated annual usage
                              if (historyProvider.estimatedAnnualKm != 'Insufficient data')
                                Container(
                                  margin: const EdgeInsets.only(top: 8),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: AppColors.cardBgLight,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.map_outlined,
                                          size: 16, color: AppColors.accentMint),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Estimated Annual Usage: '
                                        '${historyProvider.estimatedAnnualKm}',
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),

                      // Section Title
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                              horizontal: 20.0, vertical: 8.0),
                          child: Text(
                            'PAST TRIPS',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textMuted,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                      ),

                      // Trips List
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final trip = historyProvider.trips[index];
                              return Dismissible(
                                key: Key(trip.id),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  alignment: Alignment.centerRight,
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.only(right: 20),
                                  decoration: BoxDecoration(
                                    color: Colors.redAccent.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                        color: Colors.redAccent.withOpacity(0.4)),
                                  ),
                                  child: const Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.delete_rounded,
                                          color: Colors.redAccent, size: 26),
                                      SizedBox(height: 4),
                                      Text('Delete',
                                          style: TextStyle(
                                              color: Colors.redAccent, fontSize: 11)),
                                    ],
                                  ),
                                ),
                                confirmDismiss: (_) async {
                                  return await showDialog<bool>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      backgroundColor: AppColors.cardBgLight,
                                      title: const Text('Delete Trip?',
                                          style: TextStyle(color: AppColors.textPrimary)),
                                      content: const Text(
                                        'This trip will be permanently deleted. '
                                        'This will affect your Weekly AVG and All-time VHS scores.',
                                        style: TextStyle(
                                            color: AppColors.textSecondary, height: 1.4),
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.of(ctx).pop(false),
                                          child: const Text('Cancel',
                                              style: TextStyle(
                                                  color: AppColors.textSecondary)),
                                        ),
                                        ElevatedButton(
                                          onPressed: () =>
                                              Navigator.of(ctx).pop(true),
                                          style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.redAccent),
                                          child: const Text('Delete'),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                                onDismissed: (_) {
                                  historyProvider.deleteTrip(trip.id);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Trip deleted'),
                                      duration: Duration(seconds: 2),
                                    ),
                                  );
                                },
                                child: _buildTripCard(context, trip, historyProvider),
                              );
                            },
                            childCount: historyProvider.trips.length,
                          ),
                        ),
                      ),

                      const SliverToBoxAdapter(child: SizedBox(height: 20)),
                    ],
                  ),
      ),
    );
  }

  Widget _buildHeaderStat(String label, String value, Color color,
      {String? subtitle}) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
              fontSize: 10,
              color: AppColors.textMuted,
              fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
              fontSize: 20, fontWeight: FontWeight.bold, color: color),
        ),
        if (subtitle != null)
          Text(
            subtitle,
            style: const TextStyle(fontSize: 9, color: AppColors.textMuted),
          ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.directions_car_outlined,
              size: 64, color: AppColors.textMuted.withOpacity(0.5)),
          const SizedBox(height: 16),
          const Text(
            'No Recorded Trips Yet',
            style: TextStyle(
                fontSize: 18,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Start a live trip to record your vehicle health score.',
            style: TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildTripCard(
      BuildContext context, TripRecord trip, HistoryProvider provider) {
    final scoreColor = AppColors.getScoreColor(trip.finalVHSScore);
    final dateStr =
        DateFormat('MMM dd, yyyy • hh:mm a').format(trip.startTime);

    // OBD mode badge colour
    Color obdBadgeColor;
    String obdBadgeLabel;
    switch (trip.obdMode) {
      case 'liveObd':
        obdBadgeColor = const Color(0xFF22C55E);
        obdBadgeLabel = 'LIVE OBD';
        break;
      case 'obdUnavailable':
        obdBadgeColor = AppColors.textMuted;
        obdBadgeLabel = 'PARTIAL';
        break;
      default:
        obdBadgeColor = AppColors.warningAmber;
        obdBadgeLabel = 'SIM';
    }

    return Dismissible(
      key: Key(trip.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppColors.dangerCrimson,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => provider.deleteTrip(trip.id),
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => onSelectTrip(trip),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                // VHS Score Badge
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: scoreColor.withOpacity(0.18),
                    shape: BoxShape.circle,
                    border: Border.all(color: scoreColor, width: 2),
                  ),
                  child: Center(
                    child: Text(
                      '${trip.finalVHSScore.round()}',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: scoreColor,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),

                // Trip Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dateStr,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.timer_outlined,
                              size: 14, color: AppColors.textMuted),
                          const SizedBox(width: 4),
                          Text(
                            trip.formattedDuration,
                            style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary),
                          ),
                          const SizedBox(width: 12),
                          const Icon(Icons.straighten,
                              size: 14, color: AppColors.textMuted),
                          const SizedBox(width: 4),
                          Text(
                            '${trip.distanceKm} km',
                            style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          _buildMiniBadge(
                            trip.primaryDrivingClass,
                            AppColors.getClassificationColor(
                                trip.primaryDrivingClass),
                          ),
                          if (trip.obdMode != 'obdUnavailable')
                            _buildMiniBadge(
                              trip.primaryVehicleClass,
                              AppColors.getClassificationColor(
                                  trip.primaryVehicleClass),
                            ),
                          // OBD mode tag
                          _buildMiniBadge(obdBadgeLabel, obdBadgeColor),
                          // Low confidence tag
                          if (trip.isRejected) _buildMiniBadge('REJECTED (MISMATCH)', AppColors.dangerCrimson)
                          else if (trip.isLowConfidence) _buildLowConfidenceBadge()
                          else if (provider.isOutlier(trip)) _buildMiniBadge('FLAGGED (OUTLIER)', AppColors.warningAmber),
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMiniBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label.toUpperCase(),
        style:
            TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }

  Widget _buildLowConfidenceBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.textMuted.withOpacity(0.10),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.textMuted.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(Icons.info_outline, size: 9, color: AppColors.textMuted),
          SizedBox(width: 3),
          Text(
            'LOW CONFIDENCE',
            style: TextStyle(fontSize: 9, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
