import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/target_provider.dart';
import '../theme/app_theme.dart';

class DashboardScreen extends StatelessWidget {
  final VoidCallback? onQuickAddTap;

  const DashboardScreen({
    super.key,
    this.onQuickAddTap,
  });

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<TargetProvider>(context);
    final targets = provider.targets;
    final totals = provider.currentCycleTotals;
    final double totalWeight = totals.newGold + totals.usedGold;
    final double newGoldProgress =
        targets.newGoldTarget > 0 ? (totals.newGold / targets.newGoldTarget).clamp(0.0, 1.0) : 0.0;
    final double usedGoldProgress =
        targets.usedGoldTarget > 0 ? (totals.usedGold / targets.usedGoldTarget).clamp(0.0, 1.0) : 0.0;
    final double newGoldRemaining =
        (targets.newGoldTarget - totals.newGold).clamp(0.0, double.infinity);
    final double usedGoldRemaining =
        (targets.usedGoldTarget - totals.usedGold).clamp(0.0, double.infinity);

    // Formatting helpers
    String formatWeight(double weight) {
      return weight.toStringAsFixed(2).replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (Match m) => '${m[1]},',
      );
    }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),
            // Hero Summary Section (Bento Style)
            Column(
              children: [
                // Today's Total Summary Card
                MergeSemantics(
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 192),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.outlineVariantGold),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.obsidianDark.withValues(alpha: 0.04),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: IntrinsicHeight(
                      child: Stack(
                        children: [
                          // Faint weight watermark in the background
                          Positioned(
                            right: 8,
                            bottom: -4,
                            width: 90,
                            height: 110,
                            child: ExcludeSemantics(
                              child: CustomPaint(
                                painter: WeightWatermarkPainter(),
                              ),
                            ),
                          ),
                          // Text content inside card
                          Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'GRAND TOTAL WEIGHT',
                                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                        color: AppTheme.obsidianGrey,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 1.5,
                                      ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Text(
                                      '${formatWeight(totalWeight)}g',
                                      style: AppTheme.dataDisplay(
                                        fontSize: 32,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.obsidianDark,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'TOTAL ACQUIRED',
                                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                            color: AppTheme.primaryGold,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 10,
                                          ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'NEW GOLD',
                                      style: TextStyle(
                                        color: AppTheme.obsidianGrey,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${formatWeight(totals.newGold)}g',
                                      style: AppTheme.dataDisplay(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.obsidianDark,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 32),
                                Container(
                                  width: 1,
                                  height: 32,
                                  color: AppTheme.outlineVariantGold,
                                ),
                                const SizedBox(width: 32),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'USED GOLD',
                                      style: TextStyle(
                                        color: AppTheme.obsidianGrey,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${formatWeight(totals.usedGold)}g',
                                      style: AppTheme.dataDisplay(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.obsidianDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Quick Add Button / Action Card
                Material(
                  color: AppTheme.obsidianDark,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: onQuickAddTap,
                    borderRadius: BorderRadius.circular(12),
                    splashColor: AppTheme.metallicGold.withValues(alpha: 0.2),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 180),
                      width: double.infinity,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppTheme.metallicGold,
                            ),
                            alignment: Alignment.center,
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: AppTheme.obsidianDark, width: 2),
                              ),
                              child: const Icon(
                                Icons.add,
                                color: AppTheme.obsidianDark,
                                size: 20,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Quick Add Entry',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'New appraisal or transaction',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFFE5E2E1),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            // Targets Section Header
            Semantics(
              header: true,
              child: Row(
                children: [
                  const Icon(
                    Icons.trending_up,
                    size: 18,
                    color: AppTheme.obsidianGrey,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'PERFORMANCE TARGETS',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppTheme.obsidianGrey,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // New Gold Target Card
            _buildTargetCard(
              context,
              title: 'New Gold Target',
              subtitle: 'Active Inventory Acquisitions',
              current: totals.newGold,
              target: targets.newGoldTarget,
              progress: newGoldProgress,
              remaining: newGoldRemaining,
              progressColor: AppTheme.metallicGold,
            ),
            const SizedBox(height: 12),
            // Used Gold Target Card
            _buildTargetCard(
              context,
              title: 'Used Gold Target',
              subtitle: 'Refining & Trade-in Volume',
              current: totals.usedGold,
              target: targets.usedGoldTarget,
              progress: usedGoldProgress,
              remaining: usedGoldRemaining,
              progressColor: AppTheme.primaryGold,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTargetCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required double current,
    required double target,
    required double progress,
    required double remaining,
    required Color progressColor,
  }) {
    final int percent = (progress * 100).round();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.outlineVariantGold),
        boxShadow: [
          BoxShadow(
            color: AppTheme.obsidianDark.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppTheme.onSurfaceDark,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppTheme.obsidianGrey,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '${current.toStringAsFixed(1)}g',
                    style: AppTheme.dataDisplay(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.onSurfaceDark,
                    ),
                  ),
                  Text(
                    ' / ${target.toStringAsFixed(0)}g',
                    style: const TextStyle(
                      color: AppTheme.obsidianGrey,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Custom Animated Progress Bar
          Semantics(
            label: '$title progress',
            value: '$percent% complete, ${remaining.toStringAsFixed(1)} grams remaining',
            child: Column(
              children: [
                Stack(
                  children: [
                    Container(
                      height: 12,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceContainer,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        return AnimatedContainer(
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 1000),
                          curve: Curves.easeOutCubic,
                          height: 12,
                          width: constraints.maxWidth * progress,
                          decoration: BoxDecoration(
                            color: progressColor,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '$percent% COMPLETE',
                      style: const TextStyle(
                        color: AppTheme.primaryGold,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                    Text(
                      '${remaining.toStringAsFixed(1)}g REMAINING',
                      style: const TextStyle(
                        color: AppTheme.obsidianGrey,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class WeightWatermarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.obsidianDark.withValues(alpha: 0.04)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;

    final path = Path();
    final double w = size.width;
    final double h = size.height;

    // Cylinder base
    path.moveTo(w * 0.1, h * 0.9);
    path.lineTo(w * 0.9, h * 0.9);
    path.quadraticBezierTo(w * 0.95, h * 0.9, w * 0.95, h * 0.85);
    path.lineTo(w * 0.9, h * 0.45);
    path.quadraticBezierTo(w * 0.88, h * 0.4, w * 0.8, h * 0.4);
    path.lineTo(w * 0.2, h * 0.4);
    path.quadraticBezierTo(w * 0.12, h * 0.4, w * 0.1, h * 0.45);
    path.lineTo(w * 0.05, h * 0.85);
    path.quadraticBezierTo(w * 0.05, h * 0.9, w * 0.1, h * 0.9);
    path.close();

    canvas.drawPath(path, paint);

    // Loop handle
    final ringPaint = Paint()
      ..color = AppTheme.obsidianDark.withValues(alpha: 0.04)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;

    canvas.drawArc(
      Rect.fromLTWH(w * 0.35, h * 0.15, w * 0.3, h * 0.3),
      3.14,
      3.14,
      false,
      ringPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
