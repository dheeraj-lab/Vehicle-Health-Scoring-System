import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class GuidelinesScreen extends StatelessWidget {
  const GuidelinesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBg,
      appBar: AppBar(
        backgroundColor: AppColors.darkBg,
        elevation: 0,
        title: const Text(
          'VHS GUIDE & FAQ',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
          ),
        ),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: const [
          _HeaderBanner(),
          SizedBox(height: 16),

          // 1. How VHS Works (2-Phase System)
          _GuideCard(
            number: '01',
            icon: Icons.verified_outlined,
            accentColor: AppColors.accentMint,
            title: 'How VHS Works (2-Phase System)',
            subtitle: '3 Verified Trips to lock score, then Live Fault Monitor',
            initiallyExpanded: true,
            bullets: [
              _BulletItem(
                label: 'Phase 1 — 3 Verified Trips',
                detail:
                    'Complete 3 warmed-up driving segments (15 min / 10 km each, engine coolant ≥ 80°C). Once 3 verified trips are recorded, your official Final VHS Score locks in.',
              ),
              _BulletItem(
                label: 'Phase 2 — Live Fault Monitor',
                detail:
                    'After your Final Score is locked, VHS switches to continuous protection — watching live OBD-II telemetry, engine temps, battery voltage, and DTC fault codes on every drive.',
              ),
              _BulletItem(
                label: 'Anti-Cheat Verification',
                detail:
                    'Checks live ECU RPM, real road motion, and OBD PID 01 31 (distance since DTCs cleared) to flag recently wiped Check Engine lights.',
              ),
            ],
          ),

          // 2. Dongle-as-a-Key (Hands-Free OBD)
          _GuideCard(
            number: '02',
            icon: Icons.bluetooth_connected_rounded,
            accentColor: Color(0xFF3498DB),
            title: 'Dongle-as-a-Key (Hands-Free OBD)',
            subtitle: 'Plug once — automatic trip lifecycle, 12V battery safe',
            steps: [
              'Plug a BLE ELM327 OBD-II dongle into your car\'s diagnostic port (under the steering column).',
              'Auto-Start on Motion: As soon as live ECU speed reaches ≥ 5 km/h, your trip begins automatically — no manual tap needed.',
              'Auto-Pause at Traffic Stops: Red lights and idle halts pause scoring cleanly so standstill time never penalizes your drive.',
              'Auto-End & Disconnect on Engine OFF: When you switch off the ignition, VHS saves your trip and disconnects BLE immediately to protect your 12V battery.',
            ],
          ),

          // 3. Phone Placement & Orientation
          _GuideCard(
            number: '03',
            icon: Icons.screen_rotation_alt_rounded,
            accentColor: AppColors.successGreen,
            title: 'Phone Placement & Orientation',
            subtitle: 'Any angle, 3-second auto-calibration, zero idle buzz',
            bullets: [
              _BulletItem(
                label: 'Stable Surface at Any Angle',
                detail:
                    'Place your phone on a dashboard mount, centre console, or cup-holder dock. Landscape, portrait, or tilted — all angles work.',
              ),
              _BulletItem(
                label: '3-Second Auto-Calibration',
                detail:
                    'VHS aligns its 3-axis IMU gravity vector automatically within 3 seconds of trip start so braking, acceleration, and cornering G-forces stay accurate.',
              ),
              _BulletItem(
                label: 'Zero Buzzing When Stopped',
                detail:
                    'Picking up your phone at a red light or while parked triggers zero alerts or vibrations.',
              ),
              _BulletItem(
                label: 'Max 2 Gentle Nudges While Moving',
                detail:
                    'If handheld movement is detected while driving, IMU scoring pauses and VHS gives at most 2 gentle nudges — never nagging you on the road.',
              ),
            ],
          ),

          // 4. IRDAI IDV vs VHS Fair Value & Ask AI
          _GuideCard(
            number: '04',
            icon: Icons.auto_awesome_rounded,
            accentColor: AppColors.warningAmber,
            title: 'IRDAI IDV vs VHS Fair Value & Ask AI',
            subtitle: 'Age-only insurance IDV vs 5-factor real market pricing',
            bullets: [
              _BulletItem(
                label: 'IRDAI GR-8 IDV (Age-Only)',
                detail:
                    'Standard insurance IDV depreciates a car strictly by registration age (15%–50% slab), ignoring actual engine health, odometer, or care.',
              ),
              _BulletItem(
                label: '5-Factor VHS Fair Market Value',
                detail:
                    'Combines (1) Age & Brand curve, (2) Odometer & Ownership, (3) Live OBD Engine Health, (4) 360° Body/Cabin/Accident Condition, and (5) Driving Care & NCR emission norms.',
              ),
              _BulletItem(
                label: 'Ask AI Advisor',
                detail:
                    'Ask about Fair Resale Price, IRDAI vs VHS delta, OBD Faults, Insurance/NCB impact, or Driving Review. Grounded strictly on your vehicle\'s numbers with Gemini 2.5 Flash or free offline fallback.',
              ),
            ],
          ),

          // 5. Real Car vs Testing Mode & FAQ
          _GuideCard(
            number: '05',
            icon: Icons.help_outline_rounded,
            accentColor: AppColors.accentMint,
            title: 'Real Car vs Testing Mode & FAQ',
            subtitle: 'BLE vs Classic ELM327, unsupported PIDs & demo cleanup',
            callout:
                'BLE vs Classic ELM327 Warning: VHS uses Bluetooth Low Energy (BLE 4.0+). Cheap Bluetooth 2.0/3.0 "Classic-only" ELM327 clones will not appear in BLE scan. Use a BLE 4.0/5.0 ELM327 adapter (e.g., Vgate iCar Pro BLE or Veepeak BLE).',
            faqs: [
              _FaqItem(
                question: 'What is the difference between Real Car and Testing Mode?',
                answer:
                    'Real Car mode reads live BLE ELM327 ECU data and counts toward your 3 Verified Trips and locked VHS Score. Testing Mode simulates telemetry so you can explore the app indoors — simulated trips are tagged separately and can be wiped anytime in Settings → Clear Test Trips.',
              ),
              _FaqItem(
                question: 'What happens if my car does not support certain OBD PIDs?',
                answer:
                    'Unsupported PIDs are detected and skipped safely without crashing or penalizing your score. VHS adapts its scoring weights automatically to the sensors your ECU reports.',
              ),
              _FaqItem(
                question: 'Will leaving the OBD dongle plugged in drain my battery?',
                answer:
                    'VHS disconnects BLE automatically as soon as the engine turns OFF. For long parking (3+ days), a BLE dongle with auto-sleep (like Vgate iCar Pro) or unplugging it is recommended.',
              ),
              _FaqItem(
                question: 'Do I need a Gemini API key to use Ask AI?',
                answer:
                    'No. Without a key, Ask AI automatically uses the built-in deterministic offline advisor. Adding your own Gemini key in Settings → API & Integrations unlocks natural English/Hindi/Hinglish Q&A.',
              ),
            ],
          ),

          SizedBox(height: 12),
          Center(
            child: Text(
              'VHS v3.0 • Vehicle Health Score System',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderBanner extends StatelessWidget {
  const _HeaderBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.dividerColor),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.accentMint.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.directions_car_filled_rounded,
              color: AppColors.accentMint,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Quick Reference Manual',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Everything you need for hands-free OBD diagnostics, phone placement, and accurate fair-market valuation.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BulletItem {
  final String label;
  final String detail;
  const _BulletItem({required this.label, required this.detail});
}

class _FaqItem {
  final String question;
  final String answer;
  const _FaqItem({required this.question, required this.answer});
}

class _GuideCard extends StatelessWidget {
  final String number;
  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final bool initiallyExpanded;
  final List<_BulletItem>? bullets;
  final List<String>? steps;
  final String? callout;
  final List<_FaqItem>? faqs;

  const _GuideCard({
    required this.number,
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    this.initiallyExpanded = false,
    this.bullets,
    this.steps,
    this.callout,
    this.faqs,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.dividerColor),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          iconColor: accentColor,
          collapsedIconColor: AppColors.textMuted,
          leading: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accentColor.withOpacity(0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: accentColor, size: 20),
          ),
          title: Row(
            children: [
              Text(
                number,
                style: TextStyle(
                  color: accentColor,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              subtitle,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 12,
              ),
            ),
          ),
          children: [
            const Divider(color: AppColors.dividerColor, height: 16),
            if (callout != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppColors.warningAmber.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.warningAmber.withOpacity(0.45),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: AppColors.warningAmber,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        callout!,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 12.5,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (bullets != null)
              ...bullets!.map(
                (b) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(top: 6),
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: accentColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                              height: 1.45,
                            ),
                            children: [
                              TextSpan(
                                text: '${b.label}: ',
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              TextSpan(text: b.detail),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (steps != null)
              ...steps!.asMap().entries.map(
                    (e) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: accentColor.withOpacity(0.16),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                '${e.key + 1}',
                                style: TextStyle(
                                  color: accentColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              e.value,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
            if (faqs != null)
              ...faqs!.map(
                (faq) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Q: ${faq.question}',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        faq.answer,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12.5,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
