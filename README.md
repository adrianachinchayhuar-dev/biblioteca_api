# app_biblioteca_api – CRUD con API REST en Flutter

Aplicación móvil Android desarrollada en Flutter para el curso de Desarrollo Multiplataforma. Es la versión con API REST de la biblioteca que antes usaba SQLite local.

Administra una biblioteca personal de libros con un **CRUD completo sobre una API REST de MockAPI** (paquete `http`). Los datos se guardan en el servidor, así que la app **necesita internet** para funcionar.

## Funcionalidades

- **Crear** libros con título, autor, género, año, páginas, estado de lectura, calificación, ISBN/URL de portada, reseña y recordatorio.
- **Leer** la lista de libros con búsqueda, filtros por estado y género, y cambio entre cuadrícula y lista.
- **Editar** cualquier dato de un libro, incluido el progreso de lectura.
- **Eliminar** un libro con confirmación.
- Calendario con recordatorios de lectura y notificaciones locales.
- Estadísticas de lectura (meta anual, libros por estado y por género).
- **Mi estante:** los libros como lomos sobre repisas de madera, con el color de su portada, agrupados por estado, género o calificación.
- **Escuchar:** audiolibros gratuitos de LibriVox con búsqueda, filtro en español y reproductor por capítulos.
- Modo claro y modo oscuro.
- Si la API está vacía, la app sube 12 libros de ejemplo (una sola vez por instalación).
- Indicadores de carga, avisos de error de conexión con opción de reintentar y mensajes de confirmación.
- Deslizar hacia abajo en Inicio o Biblioteca para volver a descargar los libros.

## Requisitos

| Herramienta | Versión / nota |
|---|---|
| Flutter SDK | 3.35.3 (canal stable) o compatible |
| Android Studio | Con Android SDK, Build-Tools y Command-line Tools instalados |
| Dispositivo | Celular Android (o emulador) con Android 8.0 o superior |
| Internet | Necesario (API, portadas y fuentes) |

> El proyecto solo incluye la plataforma **Android**.

Comprueba tu instalación con:

```
flutter doctor
```

El apartado de Android debe aparecer sin errores graves.

## Cómo levantar el proyecto

1. **Clonar el repositorio**

   ```
   git clone <URL-DEL-REPOSITORIO>
   cd app_biblioteca_api
   ```

2. **Instalar las dependencias**

   ```
   flutter pub get
   ```

3. **Preparar el celular**
   - Activa las *Opciones de desarrollador* (toca 7 veces el *Número de compilación* en Acerca del teléfono).
   - Activa la **Depuración USB** y conecta el celular con un cable que transmita datos.
   - Acepta el aviso «¿Permitir depuración USB?» en la pantalla del celular.

4. **Verificar que Flutter ve el dispositivo**

   ```
   flutter devices
   ```

   Debe aparecer tu celular con el tipo `mobile`.

5. **Ejecutar la app**

   ```
   flutter run -d <ID-DEL-DISPOSITIVO>
   ```

   El primer arranque tarda varios minutos porque Gradle compila el proyecto. Las siguientes ejecuciones son mucho más rápidas.

### Alternativa: instalar el APK sin cable

```
flutter build apk --debug
```

El archivo se genera en `build/app/outputs/flutter-apk/app-debug.apk`. Pásalo al celular e instálalo (si lo pide, permite instalar apps de orígenes desconocidos).

## Recordatorios y notificaciones

- En Android 13 o superior, acepta el permiso de notificaciones cuando la app lo pida.
- En Android 12 o superior, activa en *Ajustes → Apps → app_biblioteca_api → Alarmas y recordatorios* el permiso para alarmas exactas. Si no, el recordatorio puede no llegar a la hora indicada.

## API REST

Recurso: `https://6b1877e2024dcaf4a4c15bf0.mockapi.io/api/v1/libros`

| Método | Ruta | Uso en la app |
|---|---|---|
| GET | `/libros` | Descargar la lista |
| GET | `/libros/:id` | Leer un libro |
| POST | `/libros` | Agregar un libro |
| PUT | `/libros/:id` | Editar, favorito, progreso y recordatorio |
| DELETE | `/libros/:id` | Eliminar un libro |

Campos: `id` (texto, lo genera MockAPI), `titulo`, `autor`, `genero`, `anioPublicacion`, `paginasTotal`, `paginaActual`, `calificacion`, `estado` (`quiero_leer`, `leyendo` o `leido`), `resena`, `portadaUrl`, `favorito` (booleano), `fechaRegistro` y `fechaRecordatorio` (texto en formato ISO 8601).

La búsqueda, los filtros, el orden y las estadísticas se calculan en la app con la lista descargada.

Para ver los datos, abre la URL del recurso en el navegador.

### Organización del código

- `lib/services/libro_api_service.dart`: peticiones HTTP y mensajes de error.
- `lib/services/libro_repository.dart`: lista en memoria, filtros, estadísticas y libros de ejemplo.
- `lib/models/libro.dart`: modelo y conversión a/desde JSON.

## Audiolibros (LibriVox)

Se usa `https://librivox.org/api/feed/audiobooks` desde `lib/services/librivox_service.dart`.

- La búsqueda es por el comienzo del título.
- La API no filtra por idioma: con «Solo en español» la app revisa el catálogo por tramos, por eso puede tardar.
- El audio se detiene al salir del reproductor.

## Pruebas

```
flutter test
```

Las pruebas de la API usan un cliente HTTP simulado y no modifican los datos reales.

## Tecnologías

- Flutter y Dart
- API REST de MockAPI con `http`
- `cached_network_image` (portadas), `google_fonts` (tipografías) y `table_calendar` (calendario)
- `flutter_local_notifications` y `timezone` (recordatorios)
- `palette_generator` (color de los lomos) y `just_audio` (reproductor)
- `shared_preferences` (modo oscuro, meta anual y marca de la precarga)

El detalle completo de versiones está en `pubspec.yaml`.

## Solución de problemas

| Problema | Qué hacer |
|---|---|
| Aparece «Sin conexión con la biblioteca» | Revisa el wifi o los datos del celular y toca **Reintentar** |
| `flutter devices` no muestra el celular | Revisa el cable, la Depuración USB y el aviso de autorización en el celular; reinicia adb con `adb kill-server` y `adb start-server` |
| Falla el primer build en Gradle | Es normal que tarde: descarga componentes del SDK. Verifica que Build-Tools esté instalado en Android Studio |
| El aviso de licencias en `flutter doctor` | Suele no impedir compilar; si el build lo exige, acepta las licencias desde Android Studio (SDK Manager) |
| No llega la notificación | Activa el permiso de notificaciones y de alarmas y recordatorios para la app |