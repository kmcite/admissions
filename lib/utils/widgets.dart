import 'dart:math' as math;

import 'package:flutter/material.dart';

// The aurora header keeps its own palette in both brightnesses, so it reads
// like cover art instead of another tinted surface.
const heroTop = Color(0xFF1E1B4B);
const heroMiddle = Color(0xFF4338CA);
const heroBottom = Color(0xFF6D28D9);
const auroraCyan = Color(0xFF22D3EE);
const auroraPink = Color(0xFFF472B6);
const auroraLime = Color(0xFFA3E635);

/// A compact banner used to surface validation and business errors.
class ErrorMessage extends StatelessWidget {
  const ErrorMessage(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, size: 20, color: scheme.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: scheme.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}

/// A centred icon + message shown when a list has no entries.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            Icon(icon, size: 48, color: theme.colorScheme.outline),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A small heading that separates sections inside a form.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Text(
        title.toUpperCase(),
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.primary,
          letterSpacing: 1.2,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Animated aurora backdrop for hero headers: a diagonal indigo gradient with
/// slow drifting colour clouds and a fine dusting of dots.
class AuroraBackground extends StatefulWidget {
  const AuroraBackground({super.key, required this.child});

  final Widget child;

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
    with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 26),
  )..repeat();

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [heroTop, heroTop, heroMiddle, heroBottom],
          stops: [0, 0.10, 0.55, 1],
        ),
      ),
      child: CustomPaint(
        painter: _AuroraPainter(_animation),
        child: widget.child,
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter(this.animation) : super(repaint: animation);

  final Animation<double> animation;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value * 2 * math.pi;
    _cloud(
      canvas,
      center: Offset(
        size.width * (0.18 + 0.10 * math.sin(t)),
        size.height * (0.34 + 0.09 * math.cos(t * 0.7)),
      ),
      radius: size.shortestSide * 0.66,
      color: auroraCyan,
      alpha: 0.38,
    );
    _cloud(
      canvas,
      center: Offset(
        size.width * (0.86 + 0.08 * math.cos(t * 0.6)),
        size.height * (0.24 + 0.10 * math.sin(t * 0.8)),
      ),
      radius: size.shortestSide * 0.58,
      color: auroraPink,
      alpha: 0.32,
    );
    _cloud(
      canvas,
      center: Offset(
        size.width * (0.55 + 0.16 * math.sin(t * 0.5)),
        size.height * (0.92 + 0.06 * math.cos(t * 0.9)),
      ),
      radius: size.shortestSide * 0.46,
      color: auroraLime,
      alpha: 0.16,
    );

    // A deterministic dusting of dots keeps the gradient from looking flat.
    final dot = Paint()..color = Colors.white.withValues(alpha: 0.07);
    for (var i = 0; i < 26; i++) {
      canvas.drawCircle(
        Offset(
          ((i * 47) % 100) / 100 * size.width,
          ((i * 73) % 100) / 100 * size.height,
        ),
        1.4,
        dot,
      );
    }

    // Solid at the top edge, so anything pinned over the header (status bar,
    // app bar) never shows the gradient shifting underneath it.
    const seamHeight = 0.26;
    final topScrim = Paint()
      ..shader =
          LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [heroTop, heroTop.withValues(alpha: 0)],
          ).createShader(
            Rect.fromLTWH(0, 0, size.width, size.height * seamHeight),
          );
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height * seamHeight),
      topScrim,
    );

    // And a soft shade at the bottom, so the white type keeps its contrast.
    final bottomShade = Paint()
      ..shader =
          LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              heroTop.withValues(alpha: 0),
              heroTop.withValues(alpha: 0.4),
            ],
          ).createShader(
            Rect.fromLTWH(0, size.height * 0.5, size.width, size.height * 0.5),
          );
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.5, size.width, size.height * 0.5),
      bottomShade,
    );
  }

  void _cloud(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required Color color,
    required double alpha,
  }) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color.withValues(alpha: alpha), color.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter old) => false;
}

/// Two-letter initials used by avatars.
String initialsOf(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  final first = parts.first.substring(0, 1);
  if (parts.length == 1) return first.toUpperCase();
  final last = parts.last.substring(0, 1);
  return '$first$last'.toUpperCase();
}

/// Formats a date without pulling in an internationalisation package.
String formatDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day/$month/${date.year}';
}
