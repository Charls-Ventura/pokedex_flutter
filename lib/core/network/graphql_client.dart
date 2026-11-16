import 'dart:convert';

import 'package:http/http.dart' as http;

class GraphqlClient {
  static const String endpoint = 'https://graphql.pokeapi.co/v1beta2';

  final http.Client _client;

  GraphqlClient({http.Client? client}) : _client = client ?? http.Client();

  Future<Map<String, dynamic>> query(
    String document, {
    Map<String, dynamic> variables = const {},
  }) async {
    final http.Response response;

    try {
      response = await _client
          .post(
            Uri.parse(endpoint),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'query': document, 'variables': variables}),
          )
          .timeout(const Duration(seconds: 15));
    } catch (error) {
      throw Exception('No se pudo conectar con PokeAPI: $error');
    }

    if (response.statusCode != 200) {
      throw Exception('Error HTTP ${response.statusCode}');
    }

    final dynamic decoded;

    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const FormatException('PokeAPI devolvió una respuesta inválida');
    }

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'La respuesta GraphQL no es un objeto válido',
      );
    }

    if (decoded['errors'] != null) {
      throw Exception('Error GraphQL: ${decoded['errors']}');
    }

    final data = decoded['data'];

    if (data is! Map<String, dynamic>) {
      throw const FormatException(
        'La respuesta GraphQL no contiene datos válidos',
      );
    }

    return data;
  }

  void dispose() {
    _client.close();
  }
}
