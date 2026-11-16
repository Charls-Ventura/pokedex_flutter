# ADR-001: SQLite como única fuente de lectura

**Estado:** Aceptada

## Contexto

La Pokédex debe funcionar con y sin conexión
a Internet.

Si la interfaz dependiera directamente de
GraphQL, no podría mostrar el catálogo
cuando el dispositivo estuviera desconectado.

## Decisión

Utilizar SQLite mediante Drift como fuente
principal de lectura de la aplicación.

Las respuestas GraphQL se procesan desde
la capa de datos y se guardan en SQLite.

Los repositorios consultan la base local y
entregan los datos a la interfaz mediante Streams.

Flujo seleccionado:

GraphQL → Sincronización → SQLite → Repositorio → UI

## Justificación

Esta decisión permite:

- Mantener datos disponibles sin conexión.
- Conservar información entre reinicios.
- Actualizar la interfaz cuando cambia SQLite.
- Evitar que los widgets dependan de PokeAPI.
- Separar la lógica de red de la presentación.

## Consecuencias

Se necesita administrar una base de datos local,
controlar duplicados y almacenar el progreso
de las sincronizaciones.

También deben manejarse los errores de red sin
eliminar los datos que ya se encuentran guardados.

Las imágenes requieren una estrategia de caché
independiente del almacenamiento del catálogo.

## Alternativas consideradas

Consumir GraphQL directamente desde los widgets
se descartó porque no satisface el objetivo
Offline-First.

Guardar únicamente respuestas temporales en memoria
se descartó porque los datos se perderían al
reiniciar la aplicación.

## Implementación

La aplicación utiliza Drift con cinco tablas,
repositorios locales y un servicio de
sincronización paginada.

La interfaz del catálogo utiliza datos observados
desde SQLite.

## Validation

Existen pruebas automatizadas de persistencia,
repositorios y sincronización.

La prueba integral de cierre, reinicio y
funcionamiento sin conexión está pendiente
de confirmación en Android.
