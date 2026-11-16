
# Pokédex Flutter Offline-First

Proyecto académico de Desarrollo de Aplicaciones Móviles de la Pontificia Universidad Católica Madre y Maestra (PUCMM).

## Objetivo

Desarrollar una Pokédex utilizando Flutter y Dart que permita consultar información de Pokémon con y sin conexión a Internet.

La aplicación obtiene los datos desde PokeAPI mediante GraphQL y los almacena en SQLite, utilizando Drift como herramienta de persistencia.

La base de datos local funciona como fuente principal de lectura, permitiendo conservar el catálogo entre sesiones.

## Arquitectura

Se utiliza una arquitectura Feature-First con separación de responsabilidades.

- **Presentation:** interfaz, widgets y estados visuales.
- **Domain:** entidades y contratos de repositorios.
- **Data:** fuentes de datos locales y remotas, y repositorios.
- **Core:** base de datos, conexión GraphQL y sincronización.

### Flujo de datos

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

La interfaz obtiene sus datos desde SQLite mediante consultas observables.

Ningún widget necesita consultar directamente las respuestas de GraphQL para mostrar el catálogo.

## Tecnologías utilizadas

- Flutter y Dart
- SQLite
- Drift y drift_flutter
- PokeAPI GraphQL
- HTTP
- cached_network_image
- connectivity_plus
- Git y GitHub

## Modelo de datos local

La base de datos contiene cinco tablas:

1. **pokemons:** información principal de los Pokémon.
2. **pokemon_types:** tipos disponibles.
3. **pokemon_type_links:** relaciones entre Pokémon y tipos.
4. **favorites:** identificadores de Pokémon favoritos.
5. **sync_records:** estados y progreso de sincronización.

Se utilizan operaciones UPSERT para insertar o actualizar registros existentes sin duplicarlos.

Drift permite observar cambios en la base de datos mediante Streams, de modo que la interfaz puede actualizarse cuando cambia la información local.

## Integración GraphQL

La aplicación obtiene información de PokeAPI mediante consultas GraphQL.

Los datos recibidos se transforman en entidades del dominio y posteriormente se almacenan en SQLite.

La consulta utiliza paginación mediante los parámetros limit y offset.

La interfaz no depende directamente de GraphQL para mostrar los Pokémon.

## Estrategia de sincronización

El catálogo se descarga en páginas de 20 Pokémon.

El servicio CatalogSyncService controla la descarga y evita ejecutar simultáneamente dos sincronizaciones desde la misma instancia.

El progreso se conserva en SQLite utilizando metadatos de sincronización.

Los datos de cada página y su progreso se guardan mediante una transacción.

Si ocurre un error de red, se conserva el marcador anterior para permitir un nuevo intento sin perder los Pokémon existentes.

La aplicación permite solicitar manualmente más Pokémon y recuperarse de errores de conexión.

## Interfaz del catálogo

El catálogo presenta:

- Nombre del Pokémon.
- Número nacional.
- Imagen.
- Tipos.
- Botón para cargar más Pokémon.
- Indicadores de carga.
- Estado vacío.
- Mensajes de error.
- Opción Reintentar.

Las imágenes se manejan mediante cached_network_image.

Si una imagen no está disponible, la aplicación puede mostrar un icono alternativo.

## Funcionamiento Offline-First

El catálogo se consulta desde SQLite y permanece disponible aunque no exista conexión a Internet.

### Validaciones realizadas en Android

Se comprobó manualmente lo siguiente:

1. La aplicación descarga Pokémon con conexión a Internet.
2. Los Pokémon descargados permanecen visibles al desconectar Internet.
3. El catálogo continúa disponible después de cerrar completamente y volver a abrir la aplicación sin conexión.
4. Al intentar cargar más Pokémon sin Internet, no se descargan registros nuevos.
5. Al restablecer Internet, la aplicación permite continuar descargando Pokémon.
6. Los registros previamente guardados permanecen disponibles durante los fallos de conexión.

### Imágenes sin conexión

Las imágenes descargadas pueden conservarse mediante caché.

Las imágenes que no llegaron a descargarse correctamente pueden no mostrarse cuando el dispositivo está sin conexión.

Esta limitación de las imágenes no impide consultar los nombres, números y tipos de los Pokémon almacenados en SQLite.

## Indicador de conectividad

La aplicación utiliza connectivity_plus para detectar cambios en la conectividad del dispositivo.

El indicador muestra texto e icono para:

- **Online:** existe una conexión de red detectada.
- **Offline:** no existe una conexión de red detectada.
- **Comprobando:** todavía se está determinando el estado de conexión.

Se comprobó el funcionamiento del indicador durante las pruebas de conectividad en Android.

Una conexión de red detectada no garantiza necesariamente que PokeAPI esté disponible.

## Ejecución del proyecto

### Requisitos

- Flutter SDK configurado.
- Android Studio.
- Android SDK.
- Emulador Android o dispositivo físico compatible.

### Instalación

Desde la raíz del proyecto:

```bash
flutter pub get
```

### Ejecutar la aplicación

Con un dispositivo Android disponible:

```bash
flutter run
```

## Pruebas y verificación

Analizar el código:

```bash
flutter analyze
```

Ejecutar todas las pruebas:

```bash
flutter test
```

### Resultados obtenidos

En la última verificación realizada sobre la rama master:

- flutter analyze: sin errores reportados.
- flutter test: 7 pruebas automatizadas superadas.
- Aplicación ejecutada correctamente en un emulador Android.

Las pruebas abarcan persistencia, repositorios, integración remota, sincronización y widgets.

Las verificaciones de funcionamiento sin Internet se realizaron manualmente en Android.

## Estado actual del avance académico

Para la primera entrega del proyecto se encuentran implementados:

- Arquitectura Feature-First.
- Persistencia local con SQLite y Drift.
- Integración GraphQL con PokeAPI.
- Sincronización paginada.
- Lectura del catálogo desde SQLite.
- Catálogo visual.
- Estados de carga, vacío y error.
- Opción de reintento.
- Funcionamiento offline después de reiniciar la aplicación.
- Indicador Online/Offline.
- Documentación arquitectónica.
- Historial Git con contribuciones de ambos integrantes.

La aplicación ha sido ejecutada y probada en Android.

Quedan pendientes las funcionalidades adicionales correspondientes a la entrega final, como el detalle completo, búsqueda, filtros, trivia y otros requisitos especificados en el enunciado completo.

## Decisiones arquitectónicas

Consultar:

[ADR-001: SQLite como fuente local de lectura](docs/ADR-001-fuente-local.md)

## Colaboración y control de versiones

El proyecto se desarrolla en equipo mediante Git y GitHub.

El historial del repositorio contiene contribuciones de ambos integrantes.

Las funcionalidades se desarrollan utilizando ramas y Pull Requests para mantener organizado el código fuente.
