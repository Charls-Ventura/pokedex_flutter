import 'package:material_ui/material_ui.dart';

import 'package:pokedex_flutter/features/connectivity/presentation/widgets/connectivity_indicator.dart';

class AppShell extends StatelessWidget {
  final Widget child;

  const AppShell({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pokédex'),
        centerTitle: false,
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Center(
              child: ConnectivityIndicator(),
            ),
          ),
        ],
      ),
      body: child,
    );
  }
}
