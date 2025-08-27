// lib/animations/fade_transition.dart
import 'package:flutter/material.dart';

class FadeTransitionAnimation extends StatelessWidget {
  final Widget child;

  const FadeTransitionAnimation({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: CurvedAnimation(
        parent: ModalRoute.of(context)!.animation!,
        curve: Curves.easeIn,
      ),
      child: child,
    );
  }
}
