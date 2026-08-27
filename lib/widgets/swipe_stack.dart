import 'package:flutter/material.dart';

class SwipeStack extends StatefulWidget {
  final List<Widget> cards;
  final VoidCallback? onSwipeRight;
  final VoidCallback? onSwipeLeft;
  final Widget? rightOverlay;
  final Widget? leftOverlay;

  const SwipeStack({
    super.key,
    required this.cards,
    this.onSwipeRight,
    this.onSwipeLeft,
    this.rightOverlay,
    this.leftOverlay,
  });

  @override
  State<SwipeStack> createState() => _SwipeStackState();
}

class _SwipeStackState extends State<SwipeStack>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  double _dragExtent = 0;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.cards.isEmpty) return const SizedBox.shrink();

    final cards = widget.cards.reversed.toList();

    return GestureDetector(
      onHorizontalDragUpdate: (details) {
        setState(() {
          _dragExtent += details.delta.dx;
          _dragExtent = _dragExtent.clamp(-200.0, 200.0);
        });
      },
      onHorizontalDragEnd: (details) {
        if (_dragExtent.abs() > 100) {
          if (_dragExtent > 0) {
            widget.onSwipeRight?.call();
          } else {
            widget.onSwipeLeft?.call();
          }
        }
        setState(() => _dragExtent = 0);
      },
      child: SizedBox(
        height: 300,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (cards.length > 1)
              Transform.translate(
                offset: const Offset(0, 8),
                child: Transform.scale(
                  scale: 0.95,
                  child: Opacity(
                    opacity: 0.7,
                    child: cards[1],
                  ),
                ),
              ),
            Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..translateByDouble(_dragExtent, 0.0, 0.0, 1.0)
                ..rotateZ(_dragExtent * 0.001),
              child: Stack(
                children: [
                  cards[0],
                  if (_dragExtent > 20)
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(
                            alpha: (_dragExtent / 200).clamp(0.0, 0.3),
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: widget.rightOverlay ??
                            const Center(
                              child: Icon(Icons.check_circle_rounded,
                                  color: Colors.green, size: 48),
                            ),
                      ),
                    ),
                  if (_dragExtent < -20)
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(
                            alpha: (_dragExtent.abs() / 200).clamp(0.0, 0.3),
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: widget.leftOverlay ??
                            const Center(
                              child: Icon(Icons.close_rounded,
                                  color: Colors.red, size: 48),
                            ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
