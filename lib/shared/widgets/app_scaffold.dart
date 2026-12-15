import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Shared dark wooden-accented scaffold used across top-level screens.
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.body,
    this.title,
    this.actions,
  });

  final Widget body;
  final String? title;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: title == null
          ? null
          : AppBar(
              title: Text(title!),
              actions: actions,
            ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppTheme.backgroundTop,
              AppTheme.backgroundDark,
            ],
          ),
        ),
        child: SafeArea(child: body),
      ),
    );
  }
}
