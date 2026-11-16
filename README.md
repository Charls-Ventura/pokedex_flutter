
# Pokédex Flutter Offline-First

Proyecto académico de Desarrollo de Aplicaciones Móviles,
PUCMM.

## Objetivo

Construir una Pokédex con Flutter que descargue Pokémon
desde PokeAPI mediante GraphQL y utilice una base de
datos local SQLite como fuente principal de lectura.

La aplicación debe permitir consultar el catálogo
incluso cuando no exista conexión a Internet.

## Arquitectura

Se utiliza una arquitectura Feature-First con
separación de responsabilidades en capas:

- Presentation: interfaz y manejo de estados.
- Domain: entidades y contratos de repositorios.
- Data: implementaciones, fuentes locales y remotas.
- Core: base de datos, red y sincronización.

Flujo de datos:

PokeAPI GraphQL
↓
PokemonRemoteDataSource
↓
CatalogSyncService
↓
SQLite / Drift
↓
PokemonLocalRepository
↓
CatalogPage

La interfaz no consume GraphQL directamente.

## Tecnologías

- Flutter y Dart
- Drift y SQLite
- PokeAPI GraphQL
- HTTP
- cached_network_image
- connectivity_plus

## Persistencia local

La base de datos contiene cinco tablas:

1. pokemons
2. pokemon_types
3. pokemon_type_links
4. favorites
5. sync_records

Las operaciones UPSERT permiten actualizar los
Pokémon existentes sin crear duplicados.

## Estrategia de sincronización

El catálogo se descarga en páginas de 20 Pokémon.

La aplicación conserva el progreso mediante un
marcador de paginación en SQLite.

Los datos y el progreso de cada página se guardan
en una transacción.

Si una descarga falla, se conserva el progreso
anterior para permitir un nuevo intento.

La sincronización se ejecuta de forma asíncrona
sin impedir el acceso al catálogo local.

Actualmente se permite solicitar manualmente la
siguiente página y reintentar una descarga fallida.

## Funcionamiento offline

El catálogo se consulta desde SQLite.

Las imágenes utilizan cached_network_image,
que permite almacenar imágenes descargadas en caché.

La persistencia de los datos ha sido probada
mediante pruebas automatizadas.

La prueba integral de la aplicación sin conexión,
incluyendo imágenes y reinicio, debe verificarse
en un dispositivo Android.

## Indicador de conectividad

El indicador muestra Online y Offline, además
de un estado inicial de comprobación.

Utiliza connectivity_plus para detectar el
estado de la conexión de red.

La presencia de una conexión de red no garantiza
por sí sola acceso a Internet o a PokeAPI.

## Ejecución

Desde la carpeta del proyecto:

```bash
flutter pub get
flutter run
```

## Verificación

```bash
flutter analyze
flutter test
```

## Pruebas implementadas

Se incluyen pruebas para:

- Persistencia SQLite y UPSERT
- Conservación de favoritos
- Repositorios locales
- Transformación de respuestas GraphQL
- Sincronización paginada y reintentos manuales
- Una prueba básica de widgets

## Estado actual

La base de datos, la integración GraphQL,
la sincronización paginada, el catálogo visual,
la caché de imágenes y el indicador de conectividad
están implementados.

Quedan pendientes la validación integral offline,
la revisión de la interfaz y los requisitos
adicionales de la entrega final.

## Decisiones arquitectónicas

Consultar docs/ADR-001-fuente-local.md.

## Colaboración

El trabajo se desarrolla en equipo mediante Git
y GitHub, con commits y ramas de desarrollo.

La contribución individual se verifica mediante
el historial de Git.
