import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Medidas y tiempos del paso entre modos.
abstract final class ModePagerLayout {
  /// Opacidad de los puntos en reposo: se ven, pero sin llamar la atención.
  static const double restingDots = 0.45;

  static const Duration dotsFade = Duration(milliseconds: 200);

  /// Lo que tarda en volver al reloj con el gesto atrás.
  static const Duration back = Duration(milliseconds: 300);
}

/// Los modos que se recorren deslizando (09.1), de izquierda a derecha, y el
/// del centro, al que se vuelve.
class AlbaModes {
  const AlbaModes({required this.routes, required this.home});

  /// Rutas de entrada, de izquierda a derecha.
  final List<String> routes;
  final String home;

  int indexOf(String location) => routes.indexOf(location);

  /// Solo los modos con ruta en [available] (el plugin arrancó).
  AlbaModes onlyAvailable(Set<String> available) => AlbaModes(
    routes: <String>[
      for (final String route in routes)
        if (available.contains(route)) route,
    ],
    home: home,
  );
}

/// Junta las rutas de los modos en un `StatefulShellRoute` con un [ModePager]:
/// cada modo es una rama y se pasa de uno a otro deslizando, con la página
/// siguiendo al dedo. El resto de rutas (alarmas, ajustes, avisos) quedan
/// fuera y se abren encima.
///
/// Con menos de dos modos no hay nada que deslizar y las rutas quedan igual.
List<RouteBase> withModePager(List<RouteBase> routes, AlbaModes modes) {
  final Map<String, GoRoute> byPath = <String, GoRoute>{
    for (final RouteBase route in routes)
      if (route is GoRoute && modes.indexOf(route.path) >= 0) route.path: route,
  };
  if (byPath.length < 2) {
    return routes;
  }
  return <RouteBase>[
    StatefulShellRoute(
      builder:
          (
            BuildContext context,
            GoRouterState state,
            StatefulNavigationShell shell,
          ) => shell,
      navigatorContainerBuilder:
          (
            BuildContext context,
            StatefulNavigationShell shell,
            List<Widget> children,
          ) => ModePager(
            shell: shell,
            home: modes.routes.indexOf(modes.home),
            children: children,
          ),
      branches: <StatefulShellBranch>[
        for (final String path in modes.routes)
          if (byPath[path] case final GoRoute route)
            StatefulShellBranch(routes: <RouteBase>[route], preload: true),
      ],
    ),
    for (final RouteBase route in routes)
      if (!(route is GoRoute && byPath.containsKey(route.path))) route,
  ];
}

/// Los modos uno al lado del otro: se desliza entre ellos con la página
/// siguiendo al dedo. Los puntos de modo se ven siempre, tenues, y del todo
/// mientras se desliza. El gesto atrás de Android vuelve al reloj.
class ModePager extends StatefulWidget {
  const ModePager({
    super.key,
    required this.shell,
    required this.home,
    required this.children,
  });

  final StatefulNavigationShell shell;

  /// La página del reloj.
  final int home;
  final List<Widget> children;

  @override
  State<ModePager> createState() => _ModePagerState();
}

class _ModePagerState extends State<ModePager> {
  late final PageController _controller = PageController(
    initialPage: widget.shell.currentIndex,
  );
  bool _moving = false;

  StatefulNavigationShell get _shell => widget.shell;

  @override
  void didUpdateWidget(ModePager oldWidget) {
    super.didUpdateWidget(oldWidget);
    // La rama cambió desde fuera (tocar el bloque de un sonido, el gesto
    // atrás): la página la sigue.
    final int index = _shell.currentIndex;
    if (_controller.hasClients &&
        _controller.page?.round() != index &&
        !_moving) {
      unawaited(
        _controller.animateToPage(
          index,
          duration: ModePagerLayout.back,
          curve: Curves.easeOutCubic,
        ),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0) {
      return false;
    }
    final bool? moving = switch (notification) {
      ScrollStartNotification() => true,
      ScrollEndNotification() => false,
      _ => null,
    };
    if (moving != null && moving != _moving) {
      setState(() => _moving = moving);
    }
    return false;
  }

  void _onPage(int index) {
    if (index != _shell.currentIndex) {
      _shell.goBranch(index);
    }
  }

  void _onBack(bool didPop, Object? result) {
    if (!didPop) {
      _shell.goBranch(widget.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final int index = _shell.currentIndex;
    return PopScope<Object?>(
      canPop: index == widget.home,
      onPopInvokedWithResult: _onBack,
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: PageView(
                controller: _controller,
                onPageChanged: _onPage,
                children: widget.children,
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: AppSpacing.s400,
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: _moving ? 1 : ModePagerLayout.restingDots,
                duration: ModePagerLayout.dotsFade,
                child: Center(
                  child: AppModeDots(
                    count: widget.children.length,
                    index: index,
                    tone: AppToneScope.of(context),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
