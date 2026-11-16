import 'package:material_ui/material_ui.dart';

import 'package:pokedex_flutter/core/sync/catalog_sync_service.dart';
import 'package:pokedex_flutter/features/pokemon/domain/entities/pokemon.dart';
import 'package:pokedex_flutter/features/pokemon/domain/repositories/pokemon_repository.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:pokedex_flutter/features/connectivity/presentation/widgets/connectivity_indicator.dart';

class CatalogPage extends StatefulWidget {
  final PokemonRepository repository;
  final CatalogSyncService syncService;

  const CatalogPage({
    super.key,
    required this.repository,
    required this.syncService,
  });

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  late final Stream<List<Pokemon>> catalogStream;

  bool isSyncing = true;
  bool hasMore = true;
  String? syncError;

  @override
  void initState() {
    super.initState();

    // La interfaz observa exclusivamente SQLite.
    catalogStream = widget.repository.watchCatalog(
      limit: 10000,
      offset: 0,
    );

    // Inicia la descarga sin bloquear la pantalla.
    _syncNextPage();
  }

  Future<void> _syncNextPage() async {
    if (!hasMore) return;

    setState(() {
      isSyncing = true;
      syncError = null;
    });

    try {
      final received = await widget.syncService.syncNextPage();

      if (!mounted) return;

      setState(() {
        hasMore = received == CatalogSyncService.pageSize;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        syncError = 'No se pudo actualizar el catálogo.';
      });
    } finally {
      if (mounted) {
        setState(() {
          isSyncing = false;
        });
      }
    }
  }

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
      body: StreamBuilder<List<Pokemon>>(
        stream: catalogStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Error al consultar la base de datos local.',
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final pokemons = snapshot.data!;

          // Primera ejecución: todavía no hay Pokémon.
          if (pokemons.isEmpty) {
            return _buildEmptyState();
          }

          // Si hay datos, siempre los mostramos.
          return Column(
            children: [
              if (syncError != null)
                _buildErrorMessage(),

              Expanded(
                child: ListView.builder(
                  itemCount: pokemons.length,
                  itemBuilder: (context, index) {
                    return _buildPokemonCard(
                      pokemons[index],
                    );
                  },
                ),
              ),

              _buildPaginationControls(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    if (isSyncing) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Cargando Pokémon...'),
          ],
        ),
      );
    }

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.catching_pokemon,
            size: 64,
          ),
          const SizedBox(height: 12),

          Text(
            syncError ??
                'Todavía no hay Pokémon guardados.',
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 16),

          if (syncError != null || hasMore)
            ElevatedButton(
              onPressed: _syncNextPage,
              child: const Text('Reintentar'),
            ),
        ],
      ),
    );
  }

  Widget _buildErrorMessage() {
    return MaterialBanner(
      content: Text(syncError!),
      leading: const Icon(Icons.warning_amber),
      actions: [
        TextButton(
          onPressed: isSyncing ? null : _syncNextPage,
          child: const Text('Reintentar'),
        ),
      ],
    );
  }


  Widget _buildPokemonCard(Pokemon pokemon) {
    final imageUrl = pokemon.artworkUrl ??
        pokemon.spriteUrl;

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 5,
      ),
      child: ListTile(
        leading: SizedBox(
          width: 64,
          height: 64,
          child: imageUrl == null
              ? const Icon(Icons.catching_pokemon)
              : CachedNetworkImage(
            imageUrl: imageUrl,
            fit: BoxFit.contain,
            placeholder: (context, url) {
              return const Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              );
            },
            errorWidget: (context, url, error) {
              return const Icon(
                Icons.catching_pokemon,
              );
            },
          ),
        ),
        title: Text(
          pokemon.name.toUpperCase(),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          pokemon.types
              .map((type) => type.name)
              .join(' / '),
        ),
        trailing: Text(
          '#${pokemon.nationalDexNumber.toString().padLeft(3, '0')}',
        ),
      ),
    );
  }

  Widget _buildPaginationControls() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Center(
        child: isSyncing
            ? const CircularProgressIndicator()
            : hasMore
            ? ElevatedButton.icon(
          onPressed: _syncNextPage,
          icon: const Icon(Icons.download),
          label: const Text('Cargar más Pokémon'),
        )
            : const Text(
          'No hay más Pokémon para descargar.',
        ),
      ),
    );
  }
}
