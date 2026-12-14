import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_colors.dart';
import '../models/obd_data.dart';
import '../models/trip_record.dart';
import '../providers/history_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/trip_provider.dart';
import '../services/ai/vhs_ai_advisor.dart';
import '../services/valuation/indian_valuation_engine.dart';

class _ChatMessage {
  final bool isUser;
  final String text;
  final String? sourceLabel;

  const _ChatMessage({
    required this.isUser,
    required this.text,
    this.sourceLabel,
  });
}

class AskAIScreen extends StatefulWidget {
  const AskAIScreen({super.key});

  @override
  State<AskAIScreen> createState() => _AskAIScreenState();
}

class _AskAIScreenState extends State<AskAIScreen> {
  final VhsAiAdvisor _advisor = VhsAiAdvisor();
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<_ChatMessage> _messages = [];
  bool _isThinking = false;
  bool _factorsExpanded = false;
  bool _hasApiKey = false;

  static const List<String> _quickQuestions = [
    'Fair resale price?',
    'Any car faults?',
    'How did I drive today?',
    'IDV vs VHS difference?',
    'Insurance & claim impact?',
  ];

  @override
  void initState() {
    super.initState();
    _loadKeyStatus();
  }

  Future<void> _loadKeyStatus() async {
    final key = await _advisor.getApiKey();
    if (mounted) {
      setState(() => _hasApiKey = key != null && key.isNotEmpty);
    }
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _showApiKeyDialog() async {
    final existingKey = await _advisor.getApiKey() ?? '';
    if (!mounted) return;
    final controller = TextEditingController(text: existingKey);
    bool obscure = true;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.cardBgLight,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.key_rounded, color: AppColors.accentMint, size: 22),
              SizedBox(width: 10),
              Text(
                'Gemini API Key',
                style: TextStyle(color: AppColors.textPrimary, fontSize: 17),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Optional: Add your Gemini API key for live Hindi, Hinglish & English AI explanations grounded on your VHS report. Without a key, the built-in offline engine answers automatically.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12, height: 1.4),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: controller,
                obscureText: obscure,
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'AIza...',
                  hintStyle: const TextStyle(color: AppColors.textMuted),
                  filled: true,
                  fillColor: AppColors.primaryNavyDark,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.divider),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.divider),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.accentMint),
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscure ? Icons.visibility_off : Icons.visibility,
                      color: AppColors.textMuted,
                      size: 18,
                    ),
                    onPressed: () => setDialogState(() => obscure = !obscure),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            if (existingKey.isNotEmpty)
              TextButton(
                onPressed: () async {
                  await _advisor.saveApiKey('');
                  if (mounted) setState(() => _hasApiKey = false);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                child: const Text('CLEAR', style: TextStyle(color: AppColors.dangerCrimson)),
              ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('CANCEL', style: TextStyle(color: AppColors.textSecondary)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentMint,
                foregroundColor: AppColors.primaryNavyDark,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () async {
                await _advisor.saveApiKey(controller.text);
                final saved = controller.text.trim().isNotEmpty;
                if (mounted) {
                  setState(() => _hasApiKey = saved);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        saved
                            ? 'Gemini API key saved securely'
                            : 'API key cleared — using offline advisor',
                      ),
                      backgroundColor: AppColors.cardBgLight,
                    ),
                  );
                }
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('SAVE', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  Future<void> _sendQuestion(
    String question,
    IndianValuationReport report, {
    TripRecord? latestTrip,
    OBDData? currentObd,
  }) async {
    final trimmed = question.trim();
    if (trimmed.isEmpty || _isThinking) return;

    _inputController.clear();
    setState(() {
      _messages.add(_ChatMessage(isUser: true, text: trimmed));
      _isThinking = true;
    });
    _scrollToBottom();

    final response = await _advisor.ask(
      question: trimmed,
      report: report,
      latestTrip: latestTrip,
      currentObd: currentObd,
    );

    if (!mounted) return;
    setState(() {
      _isThinking = false;
      _messages.add(_ChatMessage(
        isUser: false,
        text: response.answer,
        sourceLabel: response.sourceLabel,
      ));
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final historyProvider = context.watch<HistoryProvider>();
    final tripProvider = context.watch<TripProvider>();
    final profile = settings.vehicleProfile;

    final bool isTest = tripProvider.isTestingMode;
    final bool hasTrips = historyProvider.totalTripsCount > 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ask AI Advisor'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: _hasApiKey ? 'Gemini API Key (Configured)' : 'Configure Gemini API Key',
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  Icons.key_rounded,
                  color: _hasApiKey ? AppColors.accentMint : AppColors.textSecondary,
                ),
                if (_hasApiKey)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.successGreen,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            onPressed: _showApiKeyDialog,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (isTest) _buildTestingBanner(),
            Expanded(
              child: (profile == null || !hasTrips)
                  ? _buildLockedState(isTest: isTest)
                  : _buildUnlockedContent(
                      report: IndianValuationEngine.compute(
                        profile: profile,
                        vhsScore: historyProvider.overallAverageScore > 0
                            ? historyProvider.overallAverageScore
                            : tripProvider.currentVHS.overallScore,
                        hasTrips: hasTrips,
                        tripCount: historyProvider.totalTripsCount,
                        totalTripKm: historyProvider.trips.fold<double>(
                          0.0,
                          (sum, t) => sum + t.distanceKm,
                        ),
                        maxCoolantTemp: tripProvider.currentObd.coolantTemp,
                        isSimulated: isTest ||
                            (historyProvider.trips.isNotEmpty &&
                                historyProvider.trips.every((t) => t.isSimulated)),
                        totalDurationMinutes: historyProvider.totalMinutesDriven,
                      ),
                      latestTrip: historyProvider.trips.isNotEmpty
                          ? historyProvider.trips.first
                          : null,
                      currentObd: tripProvider.currentObd,
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTestingBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      color: AppColors.warningAmber.withOpacity(0.16),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.science_rounded, color: AppColors.warningAmber, size: 15),
          SizedBox(width: 8),
          Text(
            'FOR TESTING PURPOSE • SIMULATED DATA',
            style: TextStyle(
              color: AppColors.warningAmber,
              fontWeight: FontWeight.w700,
              fontSize: 11,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLockedState({required bool isTest}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.divider),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primaryNavyDark,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.accentMint.withOpacity(0.4)),
                ),
                child: const Icon(
                  Icons.lock_outline_rounded,
                  color: AppColors.accentMint,
                  size: 32,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Valuation & AI Advisor Locked',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              const Text(
                'Complete a Real OBD Trip (or Simulated Trip in Testing Mode) to unlock Final Valuation & Ask AI',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13.5,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.primaryNavyDark,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isTest ? Icons.science_rounded : Icons.verified_outlined,
                      size: 15,
                      color: isTest ? AppColors.warningAmber : AppColors.accentMint,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isTest
                          ? 'Testing Mode active — start a trip from Dashboard'
                          : 'No premature estimates shown without trip telemetry',
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUnlockedContent({
    required IndianValuationReport report,
    required TripRecord? latestTrip,
    required OBDData currentObd,
  }) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            children: [
              _buildComparisonCard(report),
              const SizedBox(height: 12),
              _buildFactorsExpandable(report),
              const SizedBox(height: 14),
              _buildQuickChips(report, latestTrip: latestTrip, currentObd: currentObd),
              const SizedBox(height: 12),
              if (_messages.isEmpty)
                _buildEmptyChatHint(report)
              else
                ..._messages.map(_buildChatBubble),
              if (_isThinking) _buildThinkingBubble(),
            ],
          ),
        ),
        _buildInputBar(report, latestTrip: latestTrip, currentObd: currentObd),
      ],
    );
  }

  Widget _buildComparisonCard(IndianValuationReport report) {
    final bool isPositive = report.differenceInr >= 0;
    final Color diffColor = isPositive ? AppColors.successGreen : AppColors.dangerCrimson;
    final Color tierColor =
        report.isTier2Verified ? AppColors.accentMint : AppColors.warningAmber;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Vehicle + Tier Badge
          Row(
            children: [
              Expanded(
                child: Text(
                  '${report.profile.brand} ${report.profile.model} (${report.profile.registrationYear})',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: tierColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: tierColor.withOpacity(0.55)),
                ),
                child: Text(
                  report.isTier2Verified
                      ? 'Tier 2 Verified • ${report.dataConfidencePercent}%'
                      : 'Tier 1 Preliminary • ${report.dataConfidencePercent}%',
                  style: TextStyle(
                    color: tierColor,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Original Purchase / Ex-Showroom Price Row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.primaryNavyDark.withOpacity(0.75),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.divider),
            ),
            child: Row(
              children: [
                const Icon(Icons.receipt_long_rounded, color: AppColors.textMuted, size: 15),
                const SizedBox(width: 8),
                Text(
                  report.profile.actualPurchasePrice > 0
                      ? 'Original Purchase Price'
                      : (report.basePriceEstimated
                          ? 'Estimated Ex-Showroom Price'
                          : 'Original Ex-Showroom Price'),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                Text(
                  IndianValuationReport.formatInr(
                    report.profile.actualPurchasePrice > 0
                        ? report.profile.actualPurchasePrice
                        : report.basePriceInr,
                  ),
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Side-by-Side IRDAI IDV vs VHS Fair Market Value
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryNavyDark,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Standard IRDAI IDV\n(Age Only)',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        IndianValuationReport.formatInr(report.irdaiIdvInr),
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'GR-8: ${report.irdaiDepreciationPercent.toStringAsFixed(0)}% dep.',
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 10.5),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.cardBgLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.accentMint.withOpacity(0.55)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'VHS Fair Market\nValue',
                        style: TextStyle(
                          color: AppColors.accentMint,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        IndianValuationReport.formatInr(report.vhsFairMarketValueInr),
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'VHS ${report.vhsScore.toStringAsFixed(1)}/100 • ${report.emissionNorm}',
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 10.5),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Difference Pill + Verdict
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: diffColor.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: diffColor.withOpacity(0.5)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isPositive ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                      size: 14,
                      color: diffColor,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${IndianValuationReport.formatSignedInr(report.differenceInr)} (${report.differencePercent >= 0 ? '+' : ''}${report.differencePercent.toStringAsFixed(1)}%) vs IDV',
                      style: TextStyle(
                        color: diffColor,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                report.buySellVerdict,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFactorsExpandable(IndianValuationReport report) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => setState(() => _factorsExpanded = !_factorsExpanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  const Icon(Icons.analytics_outlined, color: AppColors.accentMint, size: 18),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Why the Difference? (Itemized Breakdown)',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(
                    _factorsExpanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          if (_factorsExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              child: Column(
                children: [
                  const Divider(color: AppColors.divider, height: 1),
                  const SizedBox(height: 8),
                  ...report.factors.map((f) {
                    final Color impactColor = f.impactInr > 100
                        ? AppColors.successGreen
                        : (f.impactInr < -100
                            ? AppColors.dangerCrimson
                            : AppColors.textMuted);
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  f.label,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  f.explanation,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 11.5,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            IndianValuationReport.formatSignedInr(f.impactInr),
                            style: TextStyle(
                              color: impactColor,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQuickChips(
    IndianValuationReport report, {
    TripRecord? latestTrip,
    OBDData? currentObd,
  }) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _quickQuestions.map((q) {
        return ActionChip(
          backgroundColor: AppColors.cardBgLight,
          side: BorderSide(color: AppColors.accentMint.withOpacity(0.45)),
          label: Text(
            q,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          onPressed: _isThinking
              ? null
              : () => _sendQuestion(
                    q,
                    report,
                    latestTrip: latestTrip,
                    currentObd: currentObd,
                  ),
        );
      }).toList(),
    );
  }

  Widget _buildEmptyChatHint(IndianValuationReport report) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryNavyDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.auto_awesome_rounded, color: AppColors.accentMint, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _hasApiKey
                  ? 'Ask about resale price, OBD car faults, today\'s driving behaviour, or car maintenance in English, Hindi, or Hinglish — grounded on your real VHS data.'
                  : 'Tap a quick question above or ask about resale price, car faults, driving behaviour, or maintenance. Offline engine is ready — or add a Gemini key above.',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12.5,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatBubble(_ChatMessage msg) {
    return Align(
      alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.84,
        ),
        decoration: BoxDecoration(
          color: msg.isUser ? AppColors.secondaryTeal : AppColors.cardBg,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(14),
            bottomLeft: Radius.circular(msg.isUser ? 14 : 4),
            bottomRight: Radius.circular(msg.isUser ? 4 : 14),
          ),
          border: Border.all(
            color: msg.isUser
                ? AppColors.accentMint.withOpacity(0.4)
                : AppColors.divider,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              msg.text,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
                height: 1.45,
              ),
            ),
            if (!msg.isUser && msg.sourceLabel != null) ...[
              const SizedBox(height: 6),
              Text(
                msg.sourceLabel!,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildThinkingBubble() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.divider),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.accentMint,
              ),
            ),
            SizedBox(width: 10),
            Text(
              'Analyzing VHS report...',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputBar(
    IndianValuationReport report, {
    TripRecord? latestTrip,
    OBDData? currentObd,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      decoration: const BoxDecoration(
        color: AppColors.primaryNavy,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _inputController,
              style: const TextStyle(color: AppColors.textPrimary, fontSize: 13.5),
              textInputAction: TextInputAction.send,
              onSubmitted: (val) => _sendQuestion(
                val,
                report,
                latestTrip: latestTrip,
                currentObd: currentObd,
              ),
              decoration: InputDecoration(
                hintText: 'Ask about faults, driving, resale price, maintenance...',
                hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                filled: true,
                fillColor: AppColors.primaryNavyDark,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: AppColors.divider),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: AppColors.divider),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: AppColors.accentMint),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: AppColors.accentMint,
            shape: const CircleBorder(),
            child: IconButton(
              icon: const Icon(Icons.send_rounded, color: AppColors.primaryNavyDark, size: 20),
              onPressed: _isThinking
                  ? null
                  : () => _sendQuestion(
                        _inputController.text,
                        report,
                        latestTrip: latestTrip,
                        currentObd: currentObd,
                      ),
            ),
          ),
        ],
      ),
    );
  }
}
