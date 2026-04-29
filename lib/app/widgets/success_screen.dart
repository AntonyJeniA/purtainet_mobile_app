// 🐦 Flutter imports:
import 'package:flutter/material.dart';
import 'dart:math' as math;

class SuccessScreen extends StatefulWidget {
  final String title;
  final String? subtitle;
  final List<String>? details; // New: List of detail lines
  final VoidCallback? onComplete;
  final Duration displayDuration;
  final Color? backgroundColor;
  final IconData? icon; // New: Custom icon

  const SuccessScreen({
    super.key,
    required this.title,
    this.subtitle,
    this.details,
    this.onComplete,
    this.displayDuration = const Duration(seconds: 2),
    this.backgroundColor,
    this.icon,
  });

  @override
  State<SuccessScreen> createState() => _SuccessScreenState();
}

class _SuccessScreenState extends State<SuccessScreen>
    with TickerProviderStateMixin {
  late AnimationController _scaleController;
  late AnimationController _decorationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _decorationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _scaleAnimation = CurvedAnimation(
      parent: _scaleController,
      curve: Curves.elasticOut,
    );

    _fadeAnimation = CurvedAnimation(
      parent: _scaleController,
      curve: Curves.easeIn,
    );

    _scaleController.forward();
    _decorationController.repeat();

    // Auto dismiss after duration
    Future.delayed(widget.displayDuration, () {
      if (mounted) {
        widget.onComplete?.call();
      }
    });
  }

  @override
  void dispose() {
    _scaleController.dispose();
    _decorationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final backgroundColor = widget.backgroundColor ??
        const Color(0xFF00A86B); // Green color like in the image

    return Scaffold(
      backgroundColor: backgroundColor,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Animated decorative elements
            SizedBox(
              width: 300,
              height: 300,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Decorative shapes
                  AnimatedBuilder(
                    animation: _decorationController,
                    builder: (context, child) {
                      return CustomPaint(
                        size: const Size(300, 300),
                        painter: DecorativePainter(
                          animation: _decorationController.value,
                        ),
                      );
                    },
                  ),

                  // Main icon with scale animation
                  ScaleTransition(
                    scale: _scaleAnimation,
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 20,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: Icon(
                        widget.icon ?? Icons.check,
                        size: 60,
                        color: backgroundColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 40),

            // Title with fade animation
            FadeTransition(
              opacity: _fadeAnimation,
              child: Text(
                widget.title,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
            ),

            if (widget.subtitle != null) ...[
              const SizedBox(height: 16),
              FadeTransition(
                opacity: _fadeAnimation,
                child: Text(
                  widget.subtitle!,
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white.withOpacity(0.9),
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],

            // Show details if provided
            if (widget.details != null && widget.details!.isNotEmpty) ...[
              const SizedBox(height: 24),
              FadeTransition(
                opacity: _fadeAnimation,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 40),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: widget.details!.map((detail) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_circle_outline,
                              size: 16,
                              color: Colors.white.withOpacity(0.9),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                detail,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.white.withOpacity(0.9),
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class DecorativePainter extends CustomPainter {
  final double animation;

  DecorativePainter({required this.animation});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..color = Colors.white.withOpacity(0.2);

    final center = Offset(size.width / 2, size.height / 2);

    // Draw decorative circles
    final circles = [
      {'offset': const Offset(-80, -60), 'size': 15.0},
      {'offset': const Offset(90, -50), 'size': 20.0},
      {'offset': const Offset(-70, 80), 'size': 18.0},
      {'offset': const Offset(85, 75), 'size': 12.0},
    ];

    for (var i = 0; i < circles.length; i++) {
      final circle = circles[i];
      final offset = circle['offset'] as Offset;
      final circleSize = circle['size'] as double;

      // Animate position in circular motion
      final angle = (animation * 2 * math.pi) + (i * math.pi / 2);
      final animatedOffset = Offset(
        center.dx + offset.dx + math.cos(angle) * 10,
        center.dy + offset.dy + math.sin(angle) * 10,
      );

      canvas.drawCircle(animatedOffset, circleSize, paint);
    }

    // Draw decorative curved lines
    final linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withOpacity(0.3);

    final curves = [
      {
        'start': const Offset(-100, -20),
        'control': const Offset(-80, -40),
        'end': const Offset(-60, -30)
      },
      {
        'start': const Offset(60, -35),
        'control': const Offset(80, -25),
        'end': const Offset(100, -40)
      },
      {
        'start': const Offset(-90, 50),
        'control': const Offset(-70, 60),
        'end': const Offset(-50, 55)
      },
    ];

    for (var i = 0; i < curves.length; i++) {
      final curve = curves[i];
      final path = Path();

      final startOffset = curve['start'] as Offset;
      final controlOffset = curve['control'] as Offset;
      final endOffset = curve['end'] as Offset;

      // Animate curves
      final angle = (animation * 2 * math.pi) + (i * math.pi / 3);
      final yOffset = math.sin(angle) * 5;

      path.moveTo(
        center.dx + startOffset.dx,
        center.dy + startOffset.dy + yOffset,
      );
      path.quadraticBezierTo(
        center.dx + controlOffset.dx,
        center.dy + controlOffset.dy + yOffset,
        center.dx + endOffset.dx,
        center.dy + endOffset.dy + yOffset,
      );

      canvas.drawPath(path, linePaint);
    }
  }

  @override
  bool shouldRepaint(DecorativePainter oldDelegate) {
    return animation != oldDelegate.animation;
  }
}

// Helper function to show success screen
Future<void> showSuccessScreen({
  required BuildContext context,
  required String title,
  String? subtitle,
  List<String>? details,
  Duration displayDuration = const Duration(seconds: 2),
  Color? backgroundColor,
  IconData? icon,
  VoidCallback? onComplete,
}) async {
  await Navigator.of(context).push(
    PageRouteBuilder(
      opaque: false,
      pageBuilder: (context, animation, secondaryAnimation) {
        return FadeTransition(
          opacity: animation,
          child: SuccessScreen(
            title: title,
            subtitle: subtitle,
            details: details,
            displayDuration: displayDuration,
            backgroundColor: backgroundColor,
            icon: icon,
            onComplete: () {
              Navigator.of(context).pop();
              onComplete?.call();
            },
          ),
        );
      },
      transitionDuration: const Duration(milliseconds: 300),
    ),
  );
}
