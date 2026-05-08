import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

/// Animated waveform that reflects live microphone amplitude.
///
/// Feed it a stream of normalized levels in [0..1]. The widget keeps a small
/// FIFO history and renders rounded bars from oldest (left) to newest (right).
class WaveformIndicator extends StatefulWidget {
  final Stream<double> levels;
  final int barCount;
  final double height;

  const WaveformIndicator({
    super.key,
    required this.levels,
    this.barCount = 24,
    this.height = 36,
  });

  @override
  State<WaveformIndicator> createState() => _WaveformIndicatorState();
}

class _WaveformIndicatorState extends State<WaveformIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ticker;
  late List<double> _samples;
  double _last = 0;

  @override
  void initState() {
    super.initState();
    _samples = List<double>.filled(widget.barCount, 0.05);
    _ticker = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 80),
    )..repeat();
    widget.levels.listen(_onLevel);
  }

  void _onLevel(double level) {
    // speech_to_text emits a value roughly between -2 and 10; normalize.
    final normalized = level > 1 ? (level / 10.0).clamp(0.0, 1.0) : level.abs();
    _last = normalized.clamp(0.0, 1.0);
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ticker,
      builder: (context, _) {
        // Push new sample on each tick.
        _samples = [..._samples.sublist(1), _last];
        return SizedBox(
          height: widget.height,
          child: CustomPaint(
            painter: _WaveformPainter(_samples),
            size: Size.fromHeight(widget.height),
          ),
        );
      },
    );
  }
}

class _WaveformPainter extends CustomPainter {
  final List<double> samples;
  _WaveformPainter(this.samples);

  @override
  void paint(Canvas canvas, Size size) {
    final n = samples.length;
    final gap = 3.0;
    final barWidth = (size.width - gap * (n - 1)) / n;
    final paint = Paint()
      ..color = AppColors.primary
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < n; i++) {
      final h = math.max(2.0, samples[i] * size.height);
      final x = i * (barWidth + gap) + barWidth / 2;
      canvas.drawLine(
        Offset(x, (size.height - h) / 2),
        Offset(x, (size.height + h) / 2),
        paint..strokeWidth = barWidth,
      );
    }
  }

  @override
  bool shouldRepaint(_WaveformPainter old) => true;
}
