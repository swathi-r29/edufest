import 'package:flutter/material.dart';
import '../utils/theme.dart';

class StarRating extends StatefulWidget {
  final double rating;
  final double size;
  final bool interactive;
  final ValueChanged<double>? onRatingChanged;

  const StarRating({
    super.key, required this.rating,
    this.size = 32, this.interactive = false, this.onRatingChanged,
  });

  @override
  State<StarRating> createState() => _StarRatingState();
}

class _StarRatingState extends State<StarRating> {
  late double _current;

  @override
  void initState() { super.initState(); _current = widget.rating; }

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: List.generate(5, (i) {
      final filled = i < _current;
      final half   = !filled && i < _current + 0.5;
      return GestureDetector(
        onTap: widget.interactive ? () {
          setState(() => _current = i + 1.0);
          widget.onRatingChanged?.call(_current);
        } : null,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: widget.size * 0.06),
          child: Icon(
            filled ? Icons.star_rounded
                : half ? Icons.star_half_rounded : Icons.star_outline_rounded,
            size: widget.size,
            color: filled || half ? AppColors.accentOrange : (Theme.of(context).textTheme.bodySmall?.color ?? AppColors.textDim),
          ),
        ),
      );
    }),
  );
}
