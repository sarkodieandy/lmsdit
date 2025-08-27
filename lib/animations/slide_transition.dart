// lib/animations/slide_transition.dart
import 'package:flutter/material.dart';

class SlideTransitionAnimation extends StatelessWidget {
  final Widget child;

  const SlideTransitionAnimation({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
          .animate(
            CurvedAnimation(
              parent: ModalRoute.of(context)!.animation!,
              curve: Curves.easeInOut,
            ),
          ),
      child: child,
    );
  }
}
