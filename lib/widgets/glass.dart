import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme.dart';

/// A scaffold over the app's shared photo and colour-glow background.
class GlassScaffold extends StatelessWidget {
  const GlassScaffold({super.key, this.appBar, required this.body});

  final PreferredSizeWidget? appBar;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const RepaintBoundary(child: _Background()),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: appBar,
          body: body,
        ),
      ],
    );
  }
}

class _Background extends StatelessWidget {
  const _Background();

  static Widget _glow(Alignment center, Color color, double radius) =>
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: center,
            radius: radius,
            colors: [color, color.withValues(alpha: 0)],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.night,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Already blurred, so nothing has to be blurred while scrolling.
          Image.asset(
            'assets/images/background.jpg',
            fit: BoxFit.cover,
            excludeFromSemantics: true,
            frameBuilder: (context, child, frame, loadedAlready) =>
                AnimatedOpacity(
                  opacity: frame == null ? 0 : 0.2,
                  duration: loadedAlready
                      ? Duration.zero
                      : const Duration(milliseconds: 500),
                  child: child,
                ),
          ),
          _glow(const Alignment(-0.9, -0.8), const Color(0xAA8E1B1B), 0.9),
          _glow(const Alignment(1, 0.1), const Color(0x99571A6E), 0.9),
          _glow(const Alignment(-0.5, 1.1), const Color(0x66B88A2B), 0.8),
        ],
      ),
    );
  }
}

/// A translucent panel with a lit edge.
///
/// Set [blur] only for a few panels per screen: it is costly on the web, and
/// barely visible over the background, which is already soft.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.margin = EdgeInsets.zero,
    this.padding = EdgeInsets.zero,
    this.blur = false,
    this.highlighted = false,
  });

  final Widget child;
  final EdgeInsets margin;
  final EdgeInsets padding;
  final bool blur;

  /// Draws a gold edge.
  final bool highlighted;

  static final _radius = BorderRadius.circular(22);

  @override
  Widget build(BuildContext context) {
    Widget panel = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: _radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.17),
            Colors.white.withValues(alpha: 0.06),
          ],
        ),
        border: Border.all(
          color: highlighted
              ? AppColors.gold.withValues(alpha: 0.75)
              : Colors.white.withValues(alpha: 0.24),
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Padding(padding: padding, child: child),
      ),
    );
    if (blur) {
      panel = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: panel,
      );
    }
    return Padding(
      padding: margin,
      child: ClipRRect(borderRadius: _radius, child: panel),
    );
  }
}

/// The logo recoloured for dark backgrounds.
class GlassLogo extends StatelessWidget {
  const GlassLogo({super.key, this.width = 311});

  final double width;

  @override
  Widget build(BuildContext context) {
    return ColorFiltered(
      // Paints every pixel cream, with white areas transparent and the darker
      // logo artwork opaque.
      colorFilter: const ColorFilter.matrix([
        0, 0, 0, 0, 251, //
        0, 0, 0, 0, 226, //
        0, 0, 0, 0, 170, //
        -0.45, -0.45, -0.45, 1.35, 0, //
      ]),
      child: Image.asset(
        'assets/images/logo.png',
        width: width,
        height: width * 420 / 1450,
        semanticLabel: 'Hotel GVR Aahwanam Elite Grand',
      ),
    );
  }
}
