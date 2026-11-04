import 'pokemon_type.dart';

class Pokemon {
  final int id;
  final int nationalDexNumber;
  final String name;
  final String? artworkUrl;
  final String? spriteUrl;
  final List<PokemonType> types;
  final DateTime? updatedAt;

  Pokemon({
    required this.id,
    required this.nationalDexNumber,
    required this.name,
    required List<PokemonType> types,
    this.artworkUrl,
    this.spriteUrl,
    this.updatedAt,
  }) : types = List.unmodifiable(types);
}
