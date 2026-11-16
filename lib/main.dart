import 'package:material_ui/material_ui.dart';

import 'core/database/app_database.dart';
import 'core/network/graphql_client.dart';
import 'core/sync/catalog_sync_service.dart';
import 'core/sync/sync_metadata_local_data_source.dart';
import 'features/pokemon/data/local/pokemon_local_data_source.dart';
import 'features/pokemon/data/remote/pokemon_remote_data_source.dart';
import 'features/pokemon/data/repositories/pokemon_local_repository.dart';
import 'features/pokemon/presentation/pages/catalog_page.dart';
import 'app/app_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PokedexApp());
}

class PokedexApp extends StatefulWidget {
  const PokedexApp({super.key});

  @override
  State<PokedexApp> createState() => _PokedexAppState();
}

class _PokedexAppState extends State<PokedexApp> {
  late final AppDatabase database;
  late final GraphqlClient graphqlClient;
  late final PokemonLocalRepository pokemonRepository;
  late final CatalogSyncService syncService;

  @override
  void initState() {
    super.initState();

    // Abrimos la base local.
    database = AppDatabase();

    // Preparamos las fuentes de datos.
    final local = PokemonLocalDataSource(database);
    final remoteClient = GraphqlClient();
    graphqlClient = remoteClient;

    final remote = PokemonRemoteDataSource(remoteClient);
    final metadata = SyncMetadataLocalDataSource(database);

    // Repositorio de lectura local.
    pokemonRepository = PokemonLocalRepository(local);

    // Servicio que descarga y guarda Pokémon.
    syncService = CatalogSyncService(
      db: database,
      remote: remote,
      local: local,
      metadata: metadata,
    );
  }

  @override
  void dispose() {
    graphqlClient.dispose();
    database.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pokédex Flutter',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.red),
        useMaterial3: true,
      ),

      builder: (context, child) {
        return AppShell(child: child ?? const SizedBox.shrink());
      },

      home: CatalogPage(
        repository: pokemonRepository,
        syncService: syncService,
      ),
    );
  }
}
