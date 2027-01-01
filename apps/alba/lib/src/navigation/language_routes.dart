import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:time_format/time_format.dart';

/// Envuelve el contenido de cada `GoRoute` con [LanguageRebuilder] y
/// [TimeFormatRebuilder] para que las páginas abiertas cambien de idioma y de
/// formato de hora (los dos son globales). Las rutas con `pageBuilder` se dejan
/// igual: ningún plugin lo usa todavía.
List<RouteBase> withLanguageRebuild(List<RouteBase> routes) => <RouteBase>[
  for (final RouteBase route in routes)
    if (route is GoRoute && route.builder != null)
      GoRoute(
        path: route.path,
        name: route.name,
        redirect: route.redirect,
        parentNavigatorKey: route.parentNavigatorKey,
        builder: (BuildContext context, GoRouterState state) =>
            LanguageRebuilder(
              child: TimeFormatRebuilder(child: route.builder!(context, state)),
            ),
        routes: withLanguageRebuild(route.routes),
      )
    else
      route,
];

/// Vuelve a montar [child] cuando cambia el formato de hora, igual que
/// [LanguageRebuilder] con el idioma.
class TimeFormatRebuilder extends StatelessWidget {
  const TimeFormatRebuilder({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => StreamBuilder<TimeFormatter>(
    stream: TimeFormatCoordinator.instance.changes,
    builder: (BuildContext context, AsyncSnapshot<TimeFormatter> snapshot) =>
        KeyedSubtree(
          key: ValueKey<TimeFormat>(
            TimeFormatCoordinator.instance.formatter.format,
          ),
          child: child,
        ),
  );
}
