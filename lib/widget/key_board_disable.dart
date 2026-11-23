import 'package:flutter/material.dart';

class KeyBoardDisable extends StatelessWidget {
  final Widget? child;
  const KeyBoardDisable({super.key, this.child});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: child,
    );
  }
}
