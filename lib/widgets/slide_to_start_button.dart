import 'package:flutter/material.dart';

class SlideToStartButton extends StatefulWidget {
  const SlideToStartButton({
    super.key,
    required this.label,
    required this.onCompleted,
    this.icon = Icons.keyboard_arrow_right,
    this.enabled = true,
    this.loading = false,
  });

  final String label;
  final VoidCallback onCompleted;
  final IconData icon;
  final bool enabled;
  final bool loading;

  @override
  State<SlideToStartButton> createState() => _SlideToStartButtonState();
}

class _SlideToStartButtonState extends State<SlideToStartButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _isCompleting = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
  }

  @override
  void didUpdateWidget(covariant SlideToStartButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled || widget.loading) {
      _animateTo(0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final knobSize = 62.0;
        final horizontalPadding = 4.0;
        final availableWidth = maxWidth - (horizontalPadding * 2) - knobSize;

        return GestureDetector(
          onHorizontalDragUpdate: (details) {
            if (!widget.enabled || widget.loading || _isCompleting) return;
            final delta = details.primaryDelta ?? 0;
            if (availableWidth <= 0) return;
            final valueDelta = delta / availableWidth;
            _controller.value = (_controller.value + valueDelta).clamp(0.0, 1.0);
          },
          onHorizontalDragEnd: (_) => _handleDragEnd(),
          onHorizontalDragCancel: _handleDragEnd,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final knobOffset =
                  horizontalPadding + availableWidth * _controller.value;
              final bool isReady = _controller.value >= 0.92;

              return Stack(
                alignment: Alignment.centerLeft,
                children: [
                  _SlideTrack(
                    enabled: widget.enabled && !widget.loading,
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF30F7FE),
                        const Color(0xFF02D6DD),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    isReady: isReady,
                  ),
                  Positioned.fill(
                    child: Center(
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 120),
                        opacity:
                            widget.loading ? 0.0 : (1.0 - _controller.value).clamp(0.0, 1.0),
                        child: widget.loading
                            ? const SizedBox(
                                width: 26,
                                height: 26,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  valueColor:
                                      AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              )
                            : Stack(
                                alignment: Alignment.center,
                                children: [
                                  Text(
                                    widget.label.toUpperCase(),
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontSize: 26,
                                      foreground: Paint()
                                        ..style = PaintingStyle.stroke
                                        ..strokeWidth = 4
                                        ..color = const Color(0xFF04909E),
                                    ),
                                  ),
                                  Text(
                                    widget.label.toUpperCase(),
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      color: Colors.white,
                                      fontSize: 26,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: knobOffset,
                    child: _SlideKnob(
                      size: knobSize,
                      icon: widget.icon,
                      enabled: widget.enabled && !widget.loading,
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  void _handleDragEnd() {
    if (!widget.enabled || widget.loading || _isCompleting) return;
    final shouldComplete = _controller.value >= 0.92;
    if (shouldComplete) {
      _completeAction();
    } else {
      _animateTo(0);
    }
  }

  Future<void> _completeAction() async {
    if (_isCompleting) return;
    _isCompleting = true;
    await _animateTo(1.0);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;
    widget.onCompleted();
    _isCompleting = false;
    _controller.value = 0;
  }

  Future<void> _animateTo(double target) async {
    if (!mounted) return;
    await _controller.animateTo(
      target,
      curve: Curves.easeOutCubic,
    );
  }
}

class _SlideTrack extends StatelessWidget {
  const _SlideTrack({
    required this.enabled,
    required this.gradient,
    required this.isReady,
  });

  final bool enabled;
  final LinearGradient gradient;
  final bool isReady;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 70,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(40),
        gradient: enabled ? gradient : null,
        color: enabled ? null : Colors.white12,
        boxShadow: [
          BoxShadow(
            color: Colors.white,
            spreadRadius: 4,
            blurRadius: 0,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(40),
        child: CustomPaint(
          painter: _DotsPatternPainter(isReady: isReady),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _DotsPatternPainter extends CustomPainter {
  const _DotsPatternPainter({
    required this.isReady,
  });

  final bool isReady;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = isReady ? Colors.transparent : Colors.white.withOpacity(0.6)
      ..style = PaintingStyle.fill;

    const spacingX = 14.0;
    const spacingY = 12.0;
    const radius = 1.3;

    for (double y = spacingY / 2; y < size.height; y += spacingY) {
      for (double x = spacingX / 2; x < size.width; x += spacingX) {
        canvas.drawCircle(Offset(x, y), radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SlideKnob extends StatelessWidget {
  const _SlideKnob({
    required this.size,
    required this.icon,
    required this.enabled,
  });

  final double size;
  final IconData icon;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            const Color(0xFF30F7FE),
            const Color(0xFF02D6DD),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        border: Border.all(
          color: const Color(0xFFFFFFFF),
          width: 3,
        ),
      ),
      child: Icon(
        icon,
        color: const Color(0xFFFFFFFF),
        size: 36,
      ),
    );
  }
}
