import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../common/agenda_header.dart';

/// Marco de las pantallas donde se elige algo (10.5 a 10.8): volver, también
/// con el gesto de Android, entrega lo elegido.
class AgendaPickerScaffold extends StatelessWidget {
  const AgendaPickerScaffold({
    super.key,
    required this.title,
    required this.backLabel,
    required this.onBack,
    required this.child,
    this.subtitle = '',
  });

  final String title;
  final String subtitle;
  final String backLabel;
  final VoidCallback onBack;
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
    canPop: false,
    onPopInvokedWithResult: (bool didPop, Object? result) {
      if (!didPop) {
        onBack();
      }
    },
    child: Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AgendaHeader(
              title: title,
              subtitle: subtitle,
              leading: AppIcons.chevronLeft,
              leadingLabel: backLabel,
              onLeading: onBack,
            ),
            Expanded(child: SingleChildScrollView(child: child)),
          ],
        ),
      ),
    ),
  );
}
