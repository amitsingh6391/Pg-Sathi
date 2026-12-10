import 'package:material_ui/material_ui.dart';

import '../../../core/app_ui_constants.dart';

/// Pulsing placeholder shown while revenue analytics first loads.
class RevenueLoadingSkeleton extends StatefulWidget {
  const RevenueLoadingSkeleton({super.key});

  @override
  State<RevenueLoadingSkeleton> createState() => _RevenueLoadingSkeletonState();
}

class _RevenueLoadingSkeletonState extends State<RevenueLoadingSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.45, end: 1.0).animate(_controller),
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          const _Block(height: 130),
          const SizedBox(height: 16),
          Row(
            children: const [
              Expanded(child: _Block(height: 70)),
              SizedBox(width: 10),
              Expanded(child: _Block(height: 70)),
              SizedBox(width: 10),
              Expanded(child: _Block(height: 70)),
            ],
          ),
          const SizedBox(height: 16),
          const _Block(height: 110),
          const SizedBox(height: 16),
          const _Block(height: 290),
          const SizedBox(height: 16),
          const _Block(height: 210),
        ],
      ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppUIConstants.border,
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }
}
