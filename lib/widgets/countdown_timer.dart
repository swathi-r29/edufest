import 'dart:async';
import 'package:flutter/material.dart';
import '../utils/theme.dart';

class CountdownTimer extends StatefulWidget {
  final DateTime eventDate;
  const CountdownTimer({super.key, required this.eventDate});

  @override
  State<CountdownTimer> createState() => _CountdownTimerState();
}

class _CountdownTimerState extends State<CountdownTimer> {
  late Timer _timer;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _remaining = widget.eventDate.difference(DateTime.now());
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {
        _remaining = widget.eventDate.difference(DateTime.now());
      });
    });
  }

  @override
  void dispose() { _timer.cancel(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    if (_remaining.isNegative) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.accent.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.accent.withOpacity(0.3)),
        ),
        child: const Center(
          child: Text('🎉 Event Started!',
            style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.w800)),
        ),
      );
    }

    final days  = _remaining.inDays;
    final hours = _remaining.inHours.remainder(24);
    final mins  = _remaining.inMinutes.remainder(60);
    final secs  = _remaining.inSeconds.remainder(60);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary.withOpacity(0.1),
              AppColors.secondary.withOpacity(0.05)]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withOpacity(0.2)),
      ),
      child: Column(children: [
        Row(children: [
          Container(width: 6, height: 6, decoration: const BoxDecoration(
            shape: BoxShape.circle, color: AppColors.accent)),
          const SizedBox(width: 8),
          const Text('STARTS IN', style: TextStyle(
            fontSize: 10, fontWeight: FontWeight.w800,
            color: AppColors.primary, letterSpacing: 2)),
        ]),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildBox(days.toString().padLeft(2, '0'), 'DAYS'),
            _buildSep(),
            _buildBox(hours.toString().padLeft(2, '0'), 'HRS'),
            _buildSep(),
            _buildBox(mins.toString().padLeft(2, '0'), 'MINS'),
            _buildSep(),
            _buildBox(secs.toString().padLeft(2, '0'), 'SECS'),
          ],
        ),
      ]),
    );
  }

  Widget _buildBox(String value, String label) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
      child: Column(children: [
        ShaderMask(
          shaderCallback: (b) => const LinearGradient(
            colors: [AppColors.primary, AppColors.secondary]).createShader(b),
          child: Text(value, style: const TextStyle(
              fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white)),
        ),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(
            fontSize: 8, color: Theme.of(context).textTheme.bodySmall?.color, letterSpacing: 0.5)),
      ]),
    ),
  );

  Widget _buildSep() => const Padding(
    padding: EdgeInsets.only(bottom: 14),
    child: Text(':', style: TextStyle(
        fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.primary)),
  );
}
