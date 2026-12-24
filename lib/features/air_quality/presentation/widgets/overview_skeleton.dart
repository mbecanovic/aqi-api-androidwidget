import 'package:material_ui/material_ui.dart';

class OverviewSkeleton extends StatefulWidget {
  const OverviewSkeleton({super.key});

  @override
  State<OverviewSkeleton> createState() => _OverviewSkeletonState();
}

class _OverviewSkeletonState extends State<OverviewSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseColor = Theme.of(context).colorScheme.surfaceContainerHighest;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final alpha = 0.35 + (_controller.value * 0.35);
        final color = baseColor.withValues(alpha: alpha);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _box(color, height: 22, width: 220),
            const SizedBox(height: 8),
            _box(color, height: 14, width: 140),
            const SizedBox(height: 28),
            Center(
              child: Container(
                width: 240,
                height: 200,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(120),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(child: _box(color, height: 78)),
                const SizedBox(width: 12),
                Expanded(child: _box(color, height: 78)),
              ],
            ),
            const SizedBox(height: 16),
            _box(color, height: 210),
          ],
        );
      },
    );
  }

  Widget _box(Color color, {required double height, double? width}) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        width: width ?? double.infinity,
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(18),
        ),
      ),
    );
  }
}
