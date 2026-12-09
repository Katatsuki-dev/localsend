import 'package:flutter/material.dart';
import 'package:localsend_app/config/glass.dart';
import 'package:routerino/routerino.dart';

class CustomBottomSheet extends StatelessWidget {
  final String title;
  final String? description;
  final Widget child;
  const CustomBottomSheet({
    required this.title,
    required this.description,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return RouterinoBottomSheet(
      title: title,
      description: description,
      // The scaffold colour is transparent now (the app paints a stage behind
      // everything), so the sheet needs its own opaque surface.
      backgroundColor: Glass.stageVeil,
      borderRadius: 20,
      child: child,
    );
  }
}
