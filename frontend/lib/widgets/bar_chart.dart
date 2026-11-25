import 'dart:math';
import 'package:flutter/material.dart';
import '../../theme.dart';

/// Small dependency-free bar chart. [labels] must be the same length as [values]
/// (use '' for bars that should have no label). [goal] draws an orange line.
class SimpleBarChart extends StatelessWidget {
  final List<double> values;
  final List<String> labels;
  final double? goal;
  final bool highlightOver; // colour bars above the goal orange (e.g. calories)
  final double height;

  const SimpleBarChart({
    super.key,
    required this.values,
    required this.labels,
    this.goal,
    this.highlightOver = false,
    this.height = 160,
  });

  @override
  Widget build(BuildContext context) {
    final g = goal;
    final tallest = values.fold(0.0, (a, b) => max(a, b));
    final maxV = max(1.0, max(tallest, g ?? 0)) * 1.1;
    final dense = values.length > 15;

    return Column(
      children: [
        SizedBox(
          height: height,
          child: Stack(
            children: [
              Positioned.fill(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final v in values)
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: dense ? 1 : 4),
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: FractionallySizedBox(
                              heightFactor: (v / maxV).clamp(0.0, 1.0),
                              widthFactor: 1,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: (highlightOver && g != null && v > g)
                                      ? AppColors.orange
                                      : AppColors.green,
                                  borderRadius:
                                      const BorderRadius.vertical(top: Radius.circular(3)),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (g != null)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: height * (g / maxV),
                  child: Container(height: 1, color: AppColors.orange),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (final l in labels)
              Expanded(
                child: Text(
                  l,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.visible,
                  style: const TextStyle(fontSize: 9, color: AppColors.textMuted),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
