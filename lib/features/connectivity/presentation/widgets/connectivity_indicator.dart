import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';

class ConnectivityIndicator extends StatefulWidget {
  const ConnectivityIndicator({super.key});

  @override
  State<ConnectivityIndicator> createState() => _ConnectivityIndicatorState();
}

class _ConnectivityIndicatorState extends State<ConnectivityIndicator>
    with WidgetsBindingObserver {
  final Connectivity _connectivity = Connectivity();

  StreamSubscription<List<ConnectivityResult>>? _subscription;

  bool? _isOnline;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    // Escuchamos los cambios de conexión.
    _subscription = _connectivity.onConnectivityChanged.listen(_updateStatus);

    // Comprobamos la conexión al abrir la aplicación.
    _checkConnection();
  }

  Future<void> _checkConnection() async {
    try {
      final results = await _connectivity.checkConnectivity();
      _updateStatus(results);
    } catch (_) {
      // Si no podemos comprobarlo, no afirmamos
      // que existe o que falta conexión.
      if (mounted) {
        setState(() => _isOnline = null);
      }
    }
  }

  void _updateStatus(List<ConnectivityResult> results) {
    if (!mounted) return;

    final connected = results.any(
      (result) => result != ConnectivityResult.none,
    );

    if (_isOnline != connected) {
      setState(() {
        _isOnline = connected;
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Android puede no enviar cambios de red
    // mientras la aplicación está en segundo plano.
    if (state == AppLifecycleState.resumed) {
      _checkConnection();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final online = _isOnline == true;
    final checking = _isOnline == null;

    final color = checking
        ? Colors.grey
        : online
        ? Colors.green.shade700
        : Colors.red.shade700;

    final icon = checking
        ? Icons.sync
        : online
        ? Icons.wifi
        : Icons.wifi_off;

    final label = checking
        ? 'Comprobando'
        : online
        ? 'Online'
        : 'Offline';

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: color,
            size: 15,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
