import 'dart:async';

import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'ambient_host.dart';

/// Tiempos de [AmbientAlertNavigator].
abstract final class AmbientAlertNavigatorTiming {
  /// Lo que espera antes de volver a abrir un aviso que se quitó de delante.
  /// Al apagarlo, su pantalla se cierra un poco antes de que el aviso
  /// desaparezca: sin esta espera, volvería a abrirse un instante.
  static const Duration reopenDelay = Duration(milliseconds: 400);
}

/// Abre la pantalla del aviso a pantalla completa que gana (p. ej. la alarma
/// sonando), esté donde esté la app. Cerrarla es cosa del plugin.
///
/// Mientras el aviso siga activo, su pantalla no se puede quitar de delante:
/// si algo la tapa (el botón de inicio, el gesto atrás, la vuelta al reloj),
/// la vuelve a abrir. Sin esto, la alarma seguía sonando sin botón para
/// apagarla.
///
/// Solo los avisos con `route`: el aviso genérico (sin pantalla propia), los
/// banners y los estados los dibuja el reloj.
class AmbientAlertNavigator extends StatefulWidget {
  const AmbientAlertNavigator({
    super.key,
    required this.host,
    required this.router,
    required this.child,
    this.reopenDelay = AmbientAlertNavigatorTiming.reopenDelay,
  });

  final AmbientHost host;
  final GoRouter router;
  final Duration reopenDelay;
  final Widget child;

  @override
  State<AmbientAlertNavigator> createState() => _AmbientAlertNavigatorState();
}

class _AmbientAlertNavigatorState extends State<AmbientAlertNavigator> {
  StreamSubscription<AmbientResolution>? _subscription;
  Timer? _reopen;

  /// El aviso ya abierto, para no abrirlo otra vez en cada emisión.
  String? _openedKey;

  /// La ruta del aviso activo, o `null` si no hay ninguno con pantalla.
  String? _activeRoute;

  GoRouter get _router => widget.router;

  @override
  void initState() {
    super.initState();
    _subscription = widget.host.watch().listen(_onResolution);
    _router.routerDelegate.addListener(_onRouteChanged);
  }

  void _onResolution(AmbientResolution resolution) {
    final AmbientAlert? alert = resolution.fullScreen;
    final String? route = alert?.route;
    if (alert == null || route == null) {
      _openedKey = null;
      _activeRoute = null;
      _reopen?.cancel();
      return;
    }
    final String key = '${alert.sourceId}/${alert.id}';
    _activeRoute = route;
    if (key != _openedKey && !_isShowing(route)) {
      unawaited(_router.push(route));
    }
    _openedKey = key;
  }

  void _onRouteChanged() {
    final String? route = _activeRoute;
    if (route == null || _isShowing(route)) {
      return;
    }
    _reopen?.cancel();
    _reopen = Timer(widget.reopenDelay, () {
      final String? current = _activeRoute;
      if (mounted && current != null && !_isShowing(current)) {
        unawaited(_router.push(current));
      }
    });
  }

  bool _isShowing(String route) => _router.state.matchedLocation == route;

  @override
  void dispose() {
    _reopen?.cancel();
    _router.routerDelegate.removeListener(_onRouteChanged);
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
