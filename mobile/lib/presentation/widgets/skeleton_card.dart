import 'package:flutter/material.dart';

class SkeletonCard extends StatefulWidget {
  const SkeletonCard({this.showProgress = false, super.key});

  final bool showProgress;

  @override
  State<SkeletonCard> createState() => _SkeletonCardState();
}

class _SkeletonCardState extends State<SkeletonCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
      lowerBound: 0.25,
      upperBound: 0.72,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) {
        final color = Color.lerp(
          colors.surfaceContainerHighest,
          colors.surface,
          _pulse.value,
        )!;
        Widget bar({double? width, double height = 12}) => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(height),
          ),
        );

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(child: bar(width: 190, height: 16)),
                    const SizedBox(width: 18),
                    bar(width: 58, height: 16),
                  ],
                ),
                const SizedBox(height: 16),
                bar(width: double.infinity),
                const SizedBox(height: 9),
                bar(width: 230),
                const SizedBox(height: 15),
                if (widget.showProgress)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Container(height: 8, color: color),
                  )
                else
                  Row(
                    children: [
                      bar(width: 86, height: 28),
                      const SizedBox(width: 8),
                      bar(width: 104, height: 28),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
