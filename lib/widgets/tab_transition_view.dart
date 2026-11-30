import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// One-shot fade + upward slide (12 dp) transition when switching tabs.
class TabTransitionView extends StatefulWidget {
  const TabTransitionView({
    super.key,
    required this.tabIndex,
    required this.child,
  });

  final int tabIndex;
  final Widget child;

  @override
  State<TabTransitionView> createState() => _TabTransitionViewState();
}

class _TabTransitionViewState extends State<TabTransitionView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.normal,
      value: 1.0,
    );
    final curved = CurvedAnimation(
      parent: _controller,
      curve: AppMotion.curve,
    );
    _opacity = Tween<double>(begin: 0.0, end: 1.0).animate(curved);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.02),
      end: Offset.zero,
    ).animate(curved);
  }

  @override
  void didUpdateWidget(covariant TabTransitionView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tabIndex != widget.tabIndex) {
      final duration = AppMotion.resolve(context, AppMotion.normal);
      if (duration == Duration.zero) {
        _controller.value = 1.0;
      } else {
        _controller
          ..duration = duration
          ..forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _slide,
        child: widget.child,
      ),
    );
  }
}
