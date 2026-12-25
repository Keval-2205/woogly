import 'package:flutter/material.dart' as legacy
    show Material, MaterialType, ScaffoldMessenger;
import 'package:material_ui/material_ui.dart';

/// Some packages (awesome_snackbar_content, calendar_view, flutter_slidable)
/// still use Flutter's built-in Material library. This gives them the parent
/// widgets they expect inside our material_ui app.
class LegacyHost extends StatelessWidget {
  final Widget child;
  const LegacyHost({super.key, required this.child});

  @override
  Widget build(BuildContext context) => legacy.Material(
    type: legacy.MaterialType.transparency,
    child: legacy.ScaffoldMessenger(child: child),
  );
}
