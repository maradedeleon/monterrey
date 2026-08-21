# AGENTS.md — Proyecto MONTERREY

## Objetivo del proyecto

Este repositorio contiene una aplicación legacy llamada **Monterrey**, actualmente en funcionamiento.

El objetivo es modernizarla hacia una versión actual de Ruby on Rails, preservando primero el comportamiento funcional existente y realizando mejoras técnicas y de UX únicamente después de que la equivalencia funcional esté comprobada.

La modernización debe realizarse de forma controlada, incremental, verificable y reversible.

## Estado actual

Aplicación original:

* Ruby 1.8.7
* Rails 2.3.8
* SQLite
* Sin Bundler ni Gemfile
* Inicio actual mediante `./script/server -p 3000 -d`
* Uso histórico de Thin / Passenger
* Uso de Prototype y RJS
* Generación de PDF mediante `pdf-writer` / `pdf-simpletable`

Servidor nuevo disponible:

* Debian GNU/Linux 13 (trixie)
* Ruby 3.3.8
* Rails 8.1.3.1
* Bundler 2.6.7

La versión objetivo definitiva de Rails debe validarse técnicamente antes de iniciar la implementación.

## Estrategia general

NO se debe intentar actualizar ciegamente la aplicación existente modificando errores sucesivos hasta lograr que arranque en Rails moderno.

La estrategia preferida es evaluar la construcción de una aplicación Rails moderna limpia y trasladar progresivamente hacia ella:

* modelo de datos;
* reglas de negocio;
* autenticación y permisos;
* ingresos;
* inventarios;
* egresos/salidas;
* clientes;
* productos;
* almacenes/bodegas;
* movimientos;
* ajustes;
* reportes;
* generación de PDFs;
* demás comportamiento funcional activo.

La aplicación Rails 2.3.8 debe tratarse como referencia funcional del sistema actual.

## Protección del sistema original

La aplicación que funciona actualmente en el servidor anterior NO debe modificarse como parte de este trabajo.

En Git:

* `main` representa el estado original depurado antes de la modernización.
* `modernizacion` es la rama de trabajo.

No modificar `main` directamente.

No realizar operaciones destructivas sobre la aplicación original ni sobre la base de datos de producción.

## Base de datos

La aplicación utiliza SQLite.

La base real es:

`db/development.sqlite3`

El mismo archivo es utilizado actualmente por los entornos development y production del sistema legacy.

La base real tiene aproximadamente 677 MB.

Volumen aproximado observado:

* clientes: 65
* usuarios: 46
* contactos: 150
* movimientos: 28
* almacenes: 18
* ajustes: 495
* bitacoras: 744,521
* ordenes: 174,613
* productos: 154
* inventarios: 129,703
* detalles: 244,071

### Regla crítica sobre el esquema

`db/schema.rb` está desactualizado y NO debe considerarse la fuente de verdad.

La fuente de verdad para la estructura real es el esquema existente en `db/development.sqlite3`.

Hay columnas presentes en la base real que no aparecen en `schema.rb`.

Antes de diseñar modelos o migraciones nuevas se debe consultar el esquema real de SQLite.

## Archivos sensibles

No deben agregarse a Git:

* `db/development.sqlite3`
* `config/database.yml`
* `config/initializers/cookie_verification_secret.rb`
* respaldos de bases;
* logs;
* secretos;
* archivos temporales.

Respetar `.gitignore`.

Nunca imprimir, copiar, versionar ni reemplazar secretos sin autorización expresa.

## Código legacy

No asumir que un archivo, método, ruta o campo está obsoleto únicamente porque parezca antiguo.

Antes de eliminar o ignorar comportamiento:

1. buscar referencias;
2. revisar rutas;
3. revisar controladores;
4. revisar vistas;
5. revisar modelos;
6. revisar JavaScript/RJS;
7. revisar llamadas desde otros métodos;
8. comprobar si interviene en reportes, impresión o permisos.

La prioridad inicial es preservar comportamiento, no embellecer el código.

## Áreas especialmente sensibles

### Reportes

`app/controllers/reportes_controller.rb` es especialmente importante y contiene miles de líneas de lógica.

No debe hacerse una reescritura masiva sin primero:

* inventariar las acciones;
* relacionarlas con sus vistas;
* identificar parámetros;
* identificar permisos;
* identificar consultas;
* identificar formatos de salida;
* determinar cuáles están realmente accesibles.

Durante la modernización probablemente deberá dividirse posteriormente en servicios, consultas u objetos especializados, pero no antes de comprender su comportamiento.

### Inventarios y detalles

`inventarios` y `detalles` contienen gran parte de la lógica operacional.

Cambios en saldos, unidades, tarimas, metros cuadrados, peso, CIF, DAI, IVA, pólizas o relaciones deben considerarse de alto riesgo.

No cambiar fórmulas ni semántica sin comprobar el comportamiento legacy.

### PDFs

La aplicación genera documentos mediante código en `lib/`, incluyendo:

* `imporden.rb`
* `impordenimp.rb`
* `impordens.rb`
* `impordensimp.rb`
* `orden.rb`
* `ordens.rb`
* `etiqueta.rb`
* `etiquetapeq.rb`

Los formatos modernos pueden implementarse con otra biblioteca, pero primero debe conservarse la información, cálculos y significado de los documentos actuales.

### RJS / Prototype

Existen vistas `.rjs` y JavaScript basado en Prototype.

No trasladar RJS literalmente a Rails moderno.

Primero documentar qué interacción realiza cada archivo y posteriormente sustituirla por mecanismos modernos equivalentes.

## Autenticación y autorización

La autenticación actual parece ser propia del sistema legacy y utiliza `usuarios`, sesiones y campos de permisos.

Antes de reemplazarla debe documentarse:

* procedimiento de login;
* almacenamiento de credenciales;
* niveles de permiso;
* restricciones por cliente;
* restricciones por vista/controlador;
* comportamiento de sesión;
* bitácora de accesos si existe.

No modificar contraseñas ni mecanismos de acceso durante la fase de análisis.

## Migraciones históricas

Las migraciones Rails antiguas no representan necesariamente el estado actual completo de la base.

No reconstruir la base moderna únicamente ejecutando las migraciones históricas.

Primero generar/documentar el esquema actual real.

## Método de trabajo

Trabajar en etapas pequeñas.

Antes de cambios importantes:

1. explicar qué se encontró;
2. indicar archivos involucrados;
3. identificar riesgos;
4. proponer estrategia;
5. esperar una instrucción explícita de implementación cuando el trabajo solicitado sea solo análisis.

Después de cada etapa de implementación:

* revisar `git diff`;
* ejecutar pruebas posibles;
* documentar lo comprobado;
* indicar claramente lo que todavía no pudo verificarse.

Evitar cambios masivos no relacionados.

No realizar refactorizaciones cosméticas durante una migración funcional salvo que sean necesarias.

## Primera fase

La primera fase es exclusivamente de AUDITORÍA.

Durante esta fase:

* NO modificar archivos;
* NO generar una aplicación Rails nueva;
* NO instalar gems;
* NO cambiar dependencias;
* NO alterar la base SQLite;
* NO crear migraciones;
* NO eliminar archivos;
* NO hacer commits.

La tarea inicial es comprender el sistema existente y producir un plan de modernización fundamentado en el código real.

## Decisiones técnicas confirmadas

### Base de datos

La aplicación modernizada de MONTERREY continuará utilizando SQLite.

No se contempla una migración a PostgreSQL ni a otro motor como parte de esta modernización.

El objetivo es modernizar Ruby, Rails, arquitectura, seguridad, frontend y demás componentes manteniendo SQLite como motor de datos.

Para la fase de análisis en la Mac:

- `db/EsquemaBaseDeDatos.txt` es la fuente de verdad del esquema actual.
- Este archivo fue generado a partir de la base SQLite real del servidor.
- `db/schema.rb` y `db/migrate/` son históricos y pueden estar incompletos o desactualizados.
- No asumir que la herramienta `sqlite3` está instalada localmente.
- No instalar SQLite ni modificar `db/development.sqlite3` sin autorización expresa.

### Migración de datos

No diseñar planes de migración SQLite → PostgreSQL.

Las pruebas, modelos, índices y optimizaciones de la aplicación moderna deben diseñarse para SQLite.

Si en el futuro se evaluara otro motor de base de datos, sería un proyecto independiente y requeriría autorización expresa.