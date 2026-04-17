import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../utils/theme.dart';

class ShimmerLoader extends StatelessWidget {
  final double width;
  final double height;
  final double radius;

  const ShimmerLoader({
    super.key, this.width = double.infinity,
    this.height = 20, this.radius = 8,
  });

  @override
  Widget build(BuildContext context) => Shimmer.fromColors(
    baseColor: Theme.of(context).dividerColor.withOpacity(0.05),
    highlightColor: Theme.of(context).dividerColor.withOpacity(0.1),
    child: Container(
      width: width, height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius)),
    ),
  );
}

class EventCardShimmer extends StatelessWidget {
  const EventCardShimmer({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
    child: Shimmer.fromColors(
      baseColor: Theme.of(context).dividerColor.withOpacity(0.05),
      highlightColor: Theme.of(context).dividerColor.withOpacity(0.1),
      child: Container(
        height: 90,
        decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(18)),
      ),
    ),
  );
}
