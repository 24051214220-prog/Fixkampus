import 'package:flutter/material.dart';

import '../core/app_theme.dart';

/// Google-style thin top loading bar that sweeps while [isLoading] is true
/// and animates cleanly to 100% right before fading out when loading completes.
class GoogleTopLoadingBar extends StatefulWidget {
  final bool isLoading;
  final double height;
  final Color? backgroundColor;

  const GoogleTopLoadingBar({
    super.key,
    required this.isLoading,
    this.height = 3.0,
    this.backgroundColor,
  });

  @override
  State<GoogleTopLoadingBar> createState() => _GoogleTopLoadingBarState();
}

class _GoogleTopLoadingBarState extends State<GoogleTopLoadingBar>
    with TickerProviderStateMixin {
  late final AnimationController _sweepCtrl;
  late final AnimationController _finishCtrl;
  late final Animation<double> _finishCurve;

  bool _visible = false;
  bool _completing = false;

  @override
  void initState() {
    super.initState();
    _sweepCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    );
    _finishCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
    _finishCurve = CurvedAnimation(
      parent: _finishCtrl,
      curve: Curves.easeOutCubic,
    );

    if (widget.isLoading) {
      _visible = true;
      _sweepCtrl.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant GoogleTopLoadingBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isLoading && !oldWidget.isLoading) {
      _finishCtrl.reset();
      setState(() {
        _visible = true;
        _completing = false;
      });
      if (!_sweepCtrl.isAnimating) {
        _sweepCtrl.repeat();
      }
    } else if (!widget.isLoading && oldWidget.isLoading) {
      _runFinishSequence();
    }
  }

  Future<void> _runFinishSequence() async {
    _sweepCtrl.stop();
    if (!mounted) return;
    setState(() => _completing = true);
    await _finishCtrl.forward(from: 0.0);
    if (!mounted || widget.isLoading) return;
    setState(() {
      _visible = false;
      _completing = false;
    });
  }

  @override
  void dispose() {
    _sweepCtrl.dispose();
    _finishCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: _completing
          ? AnimatedBuilder(
              animation: _finishCurve,
              builder: (_, __) {
                final v = _finishCurve.value;
                final fill = (0.35 + 0.65 * (v / 0.72).clamp(0.0, 1.0));
                final opacity = v > 0.72 ? (1.0 - (v - 0.72) / 0.28).clamp(0.0, 1.0) : 1.0;

                return Opacity(
                  opacity: opacity,
                  child: Stack(
                    children: [
                      Container(
                        color: widget.backgroundColor ?? AppColors.verifiedBg,
                      ),
                      FractionallySizedBox(
                        widthFactor: fill,
                        alignment: Alignment.centerLeft,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppColors.primaryLight,
                                AppColors.primary,
                                AppColors.accent,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            )
          : AnimatedBuilder(
              animation: _sweepCtrl,
              builder: (_, __) {
                final t = _sweepCtrl.value;
                return ClipRect(
                  child: Stack(
                    children: [
                      Container(
                        color: widget.backgroundColor ?? AppColors.verifiedBg,
                      ),
                      FractionallySizedBox(
                        alignment: Alignment(-1.0 + 3.0 * t, 0),
                        widthFactor: 0.42,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppColors.primaryLight,
                                AppColors.primary,
                                AppColors.accent,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
