import 'dart:async';

import 'package:flutter/widgets.dart';

/// Tiempos de [IdleReturn].
abstract final class IdleReturnTiming {
  /// Sin tocar la pantalla este tiempo, se vuelve al inicio (09.1).
  static const Duration timeout = Duration(seconds: 60);
}

/// Vuelve al inicio ([onReturn]) cuando nadie toca la pantalla durante
/// [timeout] fuera de él ([isHome]).
///
/// No vuelve mientras [blocked] diga que hay algo que no se puede quitar de
/// en medio (un aviso a pantalla completa, como la alarma sonando): en ese
/// caso espera otro [timeout] desde que deja de estarlo.
class IdleReturn extends StatefulWidget {
  const IdleReturn({
    super.key,
    required this.isHome,
    required this.onReturn,
    required this.child,
    this.blocked,
    this.timeout = IdleReturnTiming.timeout,
  });

  /// Si la pantalla actual ya es el inicio.
  final bool Function() isHome;
  final VoidCallback onReturn;

  /// `true` mientras no se debe volver.
  final Stream<bool>? blocked;
  final Duration timeout;
  final Widget child;

  @override
  State<IdleReturn> createState() => _IdleReturnState();
}

class _IdleReturnState extends State<IdleReturn> {
  Timer? _timer;
  StreamSubscription<bool>? _blockedSubscription;
  bool _blocked = false;

  @override
  void initState() {
    super.initState();
    _blockedSubscription = widget.blocked?.listen((bool blocked) {
      final bool released = _blocked && !blocked;
      _blocked = blocked;
      if (released) {
        _restart();
      }
    });
    _restart();
  }

  void _restart() {
    _timer?.cancel();
    _timer = Timer(widget.timeout, _onTimeout);
  }

  void _onTimeout() {
    if (!_blocked && !widget.isHome()) {
      widget.onReturn();
    }
    _restart();
  }

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(_blockedSubscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (PointerDownEvent _) => _restart(),
        onPointerMove: (PointerMoveEvent _) => _restart(),
        onPointerUp: (PointerUpEvent _) => _restart(),
        child: widget.child,
      );
}
