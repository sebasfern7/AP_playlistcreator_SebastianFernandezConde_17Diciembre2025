# Guía de Estudio: App Flutter con MVVM y API de Spotify

## 📚 Índice
1. [Arquitectura MVVM](#1-arquitectura-mvvm)
2. [Estructura del Proyecto](#2-estructura-del-proyecto)
3. [Configuración Inicial](#3-configuración-inicial)
4. [Modelo de Datos](#4-modelo-de-datos)
5. [Servicio de API](#5-servicio-de-api)
6. [ViewModel](#6-viewmodel)
7. [Vistas (Views)](#7-vistas-views)
8. [Flujo de Datos](#8-flujo-de-datos)
9. [Gestión de Estado](#9-gestión-de-estado)
10. [Autenticación y Tokens](#10-autenticación-y-tokens)

---

## 1. Arquitectura MVVM

### ¿Qué es MVVM?
**Model-View-ViewModel** es un patrón de arquitectura que separa la lógica de negocio de la interfaz de usuario.

### Componentes:

#### **Model (Modelo)**
- Representa los datos de la aplicación
- Clases simples con propiedades
- No contiene lógica de negocio
- Ejemplo: `PlaylistModel` con `id` y `name`

#### **View (Vista)**
- Interfaz de usuario (UI)
- Widgets de Flutter
- Solo muestra datos y captura eventos del usuario
- No contiene lógica de negocio
- Ejemplo: `LibraryView`, `PlaylistDetailView`

#### **ViewModel**
- Conecta Model y View
- Contiene la lógica de negocio
- Gestiona el estado de la aplicación
- Se comunica con el servicio de API
- Notifica cambios a la View usando `ChangeNotifier`
- Ejemplo: `PlaylistViewModel`

### Ventajas de MVVM:
- ✅ Separación de responsabilidades
- ✅ Fácil de testear
- ✅ Reutilizable
- ✅ Mantenible

---

## 2. Estructura del Proyecto

```
lib/
├── core/
│   └── spotify_config.dart          # Configuración de Spotify (Client ID, Redirect URI, Scopes)
├── models/
│   └── playlist_model.dart          # Modelo de datos de Playlist
├── services/
│   └── api/
│       └── spotify_service.dart      # Servicio para comunicarse con la API de Spotify
├── viewmodels/
│   └── playlist_viewmodel.dart       # Lógica de negocio y estado
├── views/
│   ├── library/
│   │   └── library_view.dart        # Vista principal con lista de playlists
│   └── playlist/
│       └── playlist_detail_view.dart # Vista de detalle de playlist
└── main.dart                         # Punto de entrada de la app
```

### Explicación de cada carpeta:

**`core/`**: Configuraciones globales de la aplicación
- Client ID de Spotify
- Redirect URI para OAuth
- Scopes (permisos) necesarios

**`models/`**: Estructuras de datos
- Representan entidades del dominio (Playlist, Song, etc.)

**`services/`**: Comunicación con servicios externos
- Llamadas HTTP a APIs
- Autenticación
- Manejo de tokens

**`viewmodels/`**: Lógica de negocio
- Transforman datos del servicio para la vista
- Gestionan estado
- Validaciones

**`views/`**: Interfaz de usuario
- Widgets de Flutter
- Solo muestran datos y capturan eventos

---

## 3. Configuración Inicial

### 3.1 Dependencias en `pubspec.yaml`

```yaml
dependencies:
  flutter:
    sdk: flutter
  http: ^1.3.0                    # Para hacer peticiones HTTP
  provider: ^6.1.2                # Para gestión de estado (MVVM)
  shared_preferences: ^2.2.0      # Para guardar tokens persistentemente
  flutter_web_auth_2: ^4.1.0     # Para autenticación OAuth
```

### 3.2 Configuración de Spotify

**Archivo: `lib/core/spotify_config.dart`**

```dart
class SpotifyConfig {
  static const String clientId = 'TU_CLIENT_ID';
  static const String redirectUri = 'myspotifyapp://callback';
  
  static final String scopes = const [
    'playlist-read-private',      // Leer playlists privadas
    'playlist-modify-private',    // Modificar playlists privadas
    'playlist-modify-public',     // Modificar playlists públicas
  ].join(' ');
}
```

**Pasos para obtener Client ID:**
1. Ir a https://developer.spotify.com/dashboard
2. Crear una nueva app
3. Copiar el Client ID
4. Agregar Redirect URI: `myspotifyapp://callback`

### 3.3 Configuración de Deep Linking

**Android: `android/app/src/main/AndroidManifest.xml`**
```xml
<intent-filter>
    <action android:name="android.intent.action.VIEW" />
    <category android:name="android.intent.category.DEFAULT" />
    <category android:name="android.intent.category.BROWSABLE" />
    <data android:scheme="myspotifyapp" />
</intent-filter>
```

**iOS: `ios/Runner/Info.plist`**
```xml
<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleURLSchemes</key>
        <array>
            <string>myspotifyapp</string>
        </array>
    </dict>
</array>
```

---

## 4. Modelo de Datos

### 4.1 Crear el Modelo

**Archivo: `lib/models/playlist_model.dart`**

```dart
class PlaylistModel {
  final String id;
  final String name;

  const PlaylistModel({
    required this.id,
    required this.name,
  });
}
```

### ¿Por qué es importante?
- Define la estructura de datos
- Type-safe (seguro de tipos)
- Fácil de serializar/deserializar
- Documenta qué datos maneja la app

---

## 5. Servicio de API

### 5.1 Interfaz del Servicio

**Archivo: `lib/services/api/spotify_service.dart`**

```dart
abstract class ISpotifyService {
  // Autenticación
  Future<void> authenticate();
  Future<void> setTokenManually(String token);
  
  // CRUD de Playlists
  Future<List<PlaylistModel>> getUserPlaylists();
  Future<PlaylistModel> createPlaylist({required String name, ...});
  Future<void> updatePlaylist({required String playlistId, ...});
  Future<void> deletePlaylist(String playlistId);
}
```

**¿Por qué una interfaz?**
- Permite cambiar la implementación fácilmente
- Facilita testing (puedes crear mocks)
- Define el contrato que debe cumplir el servicio

### 5.2 Implementación del Servicio

```dart
class SpotifyService implements ISpotifyService {
  static const _apiBaseUrl = 'https://api.spotify.com/v1';
  String? _accessToken;
  String? _userId;

  // Método para obtener headers de autenticación
  Map<String, String> _getAuthHeaders() {
    if (_accessToken == null) {
      throw Exception('No hay token de acceso');
    }
    return {
      'Authorization': 'Bearer $_accessToken',
      'Content-Type': 'application/json',
    };
  }
}
```

### 5.3 Métodos Principales

#### **GET - Obtener Playlists**
```dart
Future<List<PlaylistModel>> getUserPlaylists() async {
  final headers = _getAuthHeaders();
  final response = await http.get(
    Uri.parse('$_apiBaseUrl/me/playlists?limit=50'),
    headers: headers,
  );
  
  if (response.statusCode != 200) {
    throw Exception('Error: ${response.body}');
  }
  
  final data = jsonDecode(response.body);
  final items = data['items'] as List;
  
  return items.map((item) => PlaylistModel(
    id: item['id'],
    name: item['name'],
  )).toList();
}
```

**Pasos:**
1. Obtener headers con token
2. Hacer petición GET
3. Verificar status code
4. Parsear JSON
5. Convertir a lista de modelos

#### **POST - Crear Playlist**
```dart
Future<PlaylistModel> createPlaylist({
  required String name,
  String? description,
  bool isPublic = false,
}) async {
  final headers = _getAuthHeaders();
  final userId = await _getUserId();
  
  final body = {
    'name': name,
    'public': isPublic,
  };
  
  final response = await http.post(
    Uri.parse('$_apiBaseUrl/users/$userId/playlists'),
    headers: headers,
    body: jsonEncode(body),
  );
  
  if (response.statusCode != 201) {
    throw Exception('Error: ${response.body}');
  }
  
  final data = jsonDecode(response.body);
  return PlaylistModel(
    id: data['id'],
    name: data['name'],
  );
}
```

**Pasos:**
1. Obtener userId
2. Preparar body con datos
3. Hacer petición POST
4. Verificar status code (201 = creado)
5. Retornar playlist creada

#### **PUT - Actualizar Playlist**
```dart
Future<void> updatePlaylist({
  required String playlistId,
  String? name,
  String? description,
  bool? isPublic,
}) async {
  final headers = _getAuthHeaders();
  
  final body = <String, dynamic>{};
  if (name != null) body['name'] = name;
  if (description != null) body['description'] = description;
  if (isPublic != null) body['public'] = isPublic;
  
  final response = await http.put(
    Uri.parse('$_apiBaseUrl/playlists/$playlistId'),
    headers: headers,
    body: jsonEncode(body),
  );
  
  if (response.statusCode != 200) {
    throw Exception('Error: ${response.body}');
  }
}
```

#### **DELETE - Eliminar Playlist**
```dart
Future<void> deletePlaylist(String playlistId) async {
  final headers = _getAuthHeaders();
  
  // Spotify usa "unfollow" para eliminar
  final response = await http.delete(
    Uri.parse('$_apiBaseUrl/playlists/$playlistId/followers'),
    headers: headers,
  );
  
  if (response.statusCode != 200) {
    throw Exception('Error: ${response.body}');
  }
}
```

### 5.4 Manejo de Tokens

```dart
// Guardar token persistentemente
Future<void> _saveToken(String token, String? userId) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('spotify_access_token', token);
  if (userId != null) {
    await prefs.setString('spotify_user_id', userId);
  }
  _accessToken = token;
  _userId = userId;
}

// Cargar token al iniciar
Future<void> _loadSavedToken() async {
  final prefs = await SharedPreferences.getInstance();
  _accessToken = prefs.getString('spotify_access_token');
  _userId = prefs.getString('spotify_user_id');
}
```

---

## 6. ViewModel

### 6.1 Estructura del ViewModel

**Archivo: `lib/viewmodels/playlist_viewmodel.dart`**

```dart
class PlaylistViewModel extends ChangeNotifier {
  final ISpotifyService _spotifyService;
  
  // Estado privado
  List<PlaylistModel> _playlists = [];
  bool _isLoading = false;
  String? _error;
  
  // Getters públicos
  List<PlaylistModel> get playlists => _playlists;
  bool get isLoading => _isLoading;
  String? get error => _error;
  
  PlaylistViewModel(this._spotifyService);
}
```

### 6.2 ¿Por qué ChangeNotifier?
- Permite notificar cambios a los widgets
- Los widgets se actualizan automáticamente
- Parte del patrón Observer

### 6.3 Métodos del ViewModel

#### **Cargar Playlists**
```dart
Future<void> loadPlaylists() async {
  try {
    _isLoading = true;
    _error = null;
    notifyListeners(); // Notificar que está cargando
    
    _playlists = await _spotifyService.getUserPlaylists();
    
  } catch (e) {
    _error = e.toString();
    _playlists = [];
    rethrow;
  } finally {
    _isLoading = false;
    notifyListeners(); // Notificar que terminó
  }
}
```

**Flujo:**
1. Marcar como cargando
2. Limpiar error anterior
3. Notificar cambios
4. Llamar al servicio
5. Actualizar estado
6. Notificar cambios finales

#### **Crear Playlist**
```dart
Future<PlaylistModel> createPlaylist({
  required String name,
  String? description,
  bool isPublic = false,
}) async {
  try {
    _isLoading = true;
    _error = null;
    notifyListeners();
    
    // Llamar al servicio
    final newPlaylist = await _spotifyService.createPlaylist(
      name: name,
      description: description,
      isPublic: isPublic,
    );
    
    // Actualizar lista local (optimistic update)
    _playlists = [newPlaylist, ..._playlists];
    
    return newPlaylist;
  } catch (e) {
    _error = e.toString();
    rethrow;
  } finally {
    _isLoading = false;
    notifyListeners();
  }
}
```

**Optimistic Update:**
- Agregar inmediatamente a la lista local
- No esperar a recargar desde la API
- Mejor experiencia de usuario

#### **Actualizar Playlist**
```dart
Future<void> updatePlaylist({
  required String playlistId,
  String? name,
  String? description,
  bool? isPublic,
}) async {
  try {
    _isLoading = true;
    _error = null;
    notifyListeners();
    
    // Actualizar en la API
    await _spotifyService.updatePlaylist(
      playlistId: playlistId,
      name: name,
      description: description,
      isPublic: isPublic,
    );
    
    // Actualizar en la lista local
    final index = _playlists.indexWhere((p) => p.id == playlistId);
    if (index != -1 && name != null) {
      _playlists[index] = PlaylistModel(
        id: _playlists[index].id,
        name: name,
      );
    }
  } catch (e) {
    _error = e.toString();
    rethrow;
  } finally {
    _isLoading = false;
    notifyListeners();
  }
}
```

**Importante:** Actualizar localmente evita que desaparezca mientras la API sincroniza.

#### **Eliminar Playlist**
```dart
Future<void> deletePlaylist(String playlistId) async {
  try {
    _isLoading = true;
    _error = null;
    notifyListeners();
    
    await _spotifyService.deletePlaylist(playlistId);
    
    // Remover de la lista local
    _playlists.removeWhere((p) => p.id == playlistId);
  } catch (e) {
    _error = e.toString();
    rethrow;
  } finally {
    _isLoading = false;
    notifyListeners();
  }
}
```

---

## 7. Vistas (Views)

### 7.1 Configuración de Provider

**Archivo: `lib/main.dart`**

```dart
void main() {
  runApp(const PlaylistCreatorApp());
}

class PlaylistCreatorApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Proporcionar el servicio
        Provider<ISpotifyService>(
          create: (_) => SpotifyService(),
        ),
        // Proporcionar el ViewModel
        ChangeNotifierProvider(
          create: (context) => PlaylistViewModel(
            context.read<ISpotifyService>(),
          ),
        ),
      ],
      child: MaterialApp(
        home: const LibraryView(),
      ),
    );
  }
}
```

**¿Qué hace Provider?**
- Inyección de dependencias
- Comparte instancias entre widgets
- El ViewModel se crea una sola vez

### 7.2 Vista Principal (LibraryView)

```dart
class LibraryView extends StatefulWidget {
  @override
  State<LibraryView> createState() => _LibraryViewState();
}

class _LibraryViewState extends State<LibraryView> {
  @override
  void initState() {
    super.initState();
    // Cargar playlists al iniciar
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final viewModel = context.read<PlaylistViewModel>();
      viewModel.loadPlaylists();
    });
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer<PlaylistViewModel>(
        builder: (context, viewModel, child) {
          // Mostrar loading
          if (viewModel.isLoading && viewModel.playlists.isEmpty) {
            return CircularProgressIndicator();
          }
          
          // Mostrar error
          if (viewModel.error != null) {
            return Text('Error: ${viewModel.error}');
          }
          
          // Mostrar lista
          return ListView.builder(
            itemCount: viewModel.playlists.length,
            itemBuilder: (context, index) {
              final playlist = viewModel.playlists[index];
              return ListTile(
                title: Text(playlist.name),
                onTap: () {
                  // Navegar a detalle
                },
              );
            },
          );
        },
      ),
    );
  }
}
```

**Consumer:**
- Escucha cambios del ViewModel
- Reconstruye automáticamente cuando cambia el estado
- Solo reconstruye lo necesario

### 7.3 Crear Playlist

```dart
void _showCreatePlaylistDialog(BuildContext context) {
  final nameController = TextEditingController();
  final viewModel = context.read<PlaylistViewModel>();
  
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Crear playlist'),
      content: TextField(
        controller: nameController,
        decoration: InputDecoration(
          hintText: 'Nombre de la playlist',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () async {
            final name = nameController.text.trim();
            if (name.isEmpty) return;
            
            try {
              await viewModel.createPlaylist(name: name);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Playlist creada')),
              );
            } catch (e) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Error: $e')),
              );
            }
          },
          child: Text('Crear'),
        ),
      ],
    ),
  );
}
```

---

## 8. Flujo de Datos

### 8.1 Flujo Completo: Crear Playlist

```
Usuario presiona botón "+"
    ↓
Vista muestra diálogo
    ↓
Usuario ingresa nombre y presiona "Crear"
    ↓
Vista llama: viewModel.createPlaylist(name)
    ↓
ViewModel actualiza estado: _isLoading = true
    ↓
ViewModel llama: _spotifyService.createPlaylist(name)
    ↓
Servicio hace POST a API de Spotify
    ↓
API responde con playlist creada
    ↓
Servicio retorna PlaylistModel
    ↓
ViewModel actualiza lista local: _playlists = [nueva, ..._playlists]
    ↓
ViewModel notifica: notifyListeners()
    ↓
Consumer reconstruye la vista
    ↓
Vista muestra la nueva playlist
```

### 8.2 Flujo: Cargar Playlists

```
App inicia
    ↓
LibraryView.initState()
    ↓
viewModel.loadPlaylists()
    ↓
ViewModel: _isLoading = true, notifyListeners()
    ↓
Consumer muestra CircularProgressIndicator
    ↓
Servicio hace GET a /me/playlists
    ↓
API responde con lista de playlists
    ↓
Servicio parsea JSON a List<PlaylistModel>
    ↓
ViewModel: _playlists = lista, _isLoading = false, notifyListeners()
    ↓
Consumer reconstruye y muestra ListView
```

---

## 9. Gestión de Estado

### 9.1 Estados del ViewModel

```dart
// Estados posibles:
- _playlists: List<PlaylistModel>  // Datos
- _isLoading: bool                  // Cargando?
- _error: String?                   // Error?
```

### 9.2 Patrón Observer

```
ViewModel (Observable)
    ↓ notifica cambios
Consumer (Observer)
    ↓ reconstruye
Widget (UI actualizada)
```

### 9.3 Actualización Optimista

**Problema:** La API puede tener retraso en sincronización.

**Solución:** Actualizar localmente primero.

```dart
// Al crear
_playlists = [newPlaylist, ..._playlists]; // Inmediato

// Al actualizar
_playlists[index] = PlaylistModel(id: id, name: newName); // Inmediato

// Al eliminar
_playlists.removeWhere((p) => p.id == playlistId); // Inmediato
```

---

## 10. Autenticación y Tokens

### 10.1 OAuth 2.0 Flow

```
1. App redirige a Spotify login
2. Usuario autoriza
3. Spotify redirige con código
4. App intercambia código por token
5. App guarda token
```

### 10.2 Guardar Token

```dart
// Usando SharedPreferences
final prefs = await SharedPreferences.getInstance();
await prefs.setString('spotify_access_token', token);
```

### 10.3 Usar Token en Requests

```dart
headers: {
  'Authorization': 'Bearer $token',
  'Content-Type': 'application/json',
}
```

---

## 📝 Resumen de Conceptos Clave

### MVVM
- **Model**: Datos
- **View**: UI
- **ViewModel**: Lógica + Estado

### Flujo de Datos
1. Usuario interactúa con View
2. View llama a ViewModel
3. ViewModel llama a Service
4. Service llama a API
5. Datos fluyen de vuelta
6. ViewModel actualiza estado
7. View se actualiza automáticamente

### Principios Importantes
- ✅ Separación de responsabilidades
- ✅ Single Responsibility Principle
- ✅ Dependency Injection (Provider)
- ✅ Observer Pattern (ChangeNotifier)
- ✅ Optimistic Updates
- ✅ Error Handling

---

## 🎯 Ejercicios para Practicar

1. Agregar un campo `description` al modelo
2. Mostrar la descripción en la lista
3. Agregar funcionalidad de búsqueda
4. Implementar paginación
5. Agregar cache de playlists
6. Implementar refresh pull-to-refresh
7. Agregar validaciones en el ViewModel

---

## 📚 Recursos Adicionales

- [Flutter Provider](https://pub.dev/packages/provider)
- [Spotify Web API](https://developer.spotify.com/documentation/web-api)
- [MVVM Pattern](https://en.wikipedia.org/wiki/Model–view–viewmodel)
- [HTTP Package](https://pub.dev/packages/http)

---

---

## 📖 Glosario de Términos

### OAuth (Open Authorization)

**¿Qué es?**
OAuth es un protocolo estándar de autorización que permite a aplicaciones acceder a recursos de un usuario sin conocer su contraseña.

**Analogía del mundo real:**
Imagina que quieres darle a un amigo la llave de tu casa para que entre mientras tú no estás, pero NO quieres darle tu contraseña del banco. OAuth es como darle una "llave temporal" que solo funciona para entrar a tu casa (acceso limitado), sin darle acceso a todo.

**En tu app:**
- Tu app necesita acceder a las playlists de Spotify del usuario
- En lugar de pedirle su contraseña de Spotify (inseguro), usas OAuth
- Spotify le pregunta al usuario: "¿Quieres darle permiso a esta app?"
- Si dice sí, Spotify te da un "token" (como una llave temporal)
- Con ese token, puedes acceder a sus playlists sin saber su contraseña

**Flujo OAuth simplificado:**
```
1. Usuario: "Quiero usar esta app"
2. App: "Necesito permiso, voy a Spotify"
3. Spotify: "¿Autorizas a esta app? (Sí/No)"
4. Usuario: "Sí"
5. Spotify: "Aquí tienes un token temporal"
6. App: "Gracias, ahora puedo acceder a tus playlists"
```

**Ventajas:**
- ✅ No necesitas guardar contraseñas
- ✅ El usuario controla qué permisos da
- ✅ Puede revocar el acceso cuando quiera
- ✅ Más seguro que compartir contraseñas

---

### Redirect URI (URI de Redirección)

**¿Qué es?**
Es la URL a la que Spotify redirige al usuario después de que autoriza tu aplicación.

**Analogía:**
Imagina que vas a un restaurante:
1. Entras al restaurante (vas a Spotify)
2. Pides una mesa (autorizas la app)
3. El mesero te dice: "Te llevaré a tu mesa" (redirige)
4. Te lleva a la mesa que reservaste (tu Redirect URI)

**En tu app:**
```dart
static const String redirectUri = 'myspotifyapp://callback';
```

**¿Por qué es importante?**
- Spotify necesita saber dónde "devolver" al usuario después de autorizar
- Debe coincidir EXACTAMENTE con lo que registraste en el Dashboard de Spotify
- Es como una "dirección de retorno" después del login

**Tipos de Redirect URI:**

1. **Custom URL Scheme** (el que usas):
   ```
   myspotifyapp://callback
   ```
   - Funciona en apps móviles
   - Abre tu app directamente
   - Necesita configuración en AndroidManifest.xml e Info.plist

2. **HTTP/HTTPS**:
   ```
   https://miapp.com/callback
   ```
   - Funciona en apps web
   - Abre una página web

**Ejemplo del flujo:**
```
Usuario presiona "Login"
    ↓
App abre navegador → accounts.spotify.com/authorize
    ↓
Usuario autoriza en Spotify
    ↓
Spotify redirige a: myspotifyapp://callback?code=ABC123
    ↓
Tu app captura el código
    ↓
App intercambia código por token
```

**⚠️ Importante:**
- Debe ser único para tu app
- Debe estar registrado en Spotify Dashboard
- Debe coincidir EXACTAMENTE (mayúsculas, minúsculas, etc.)

---

### Scope (Alcance/Permisos)

**¿Qué es?**
Los scopes son permisos específicos que tu aplicación solicita al usuario. Definen qué puede hacer tu app con la cuenta del usuario.

**Analogía:**
Imagina que le das permisos a un asistente:
- "Puedes leer mi correo" → scope: `read-email`
- "Puedes enviar correos" → scope: `send-email`
- "Puedes eliminar correos" → scope: `delete-email`

Cada permiso es un "scope" diferente.

**En tu app:**
```dart
static final String scopes = const [
  'playlist-read-private',      // Puedo LEER tus playlists privadas
  'playlist-modify-private',    // Puedo MODIFICAR tus playlists privadas
  'playlist-modify-public',     // Puedo MODIFICAR tus playlists públicas
].join(' ');
```

**Explicación de cada scope:**

1. **`playlist-read-private`**
   - **Qué hace:** Te permite leer las playlists privadas del usuario
   - **Ejemplo:** Ver qué canciones tiene en "Mi Música Favorita"
   - **Sin este scope:** Solo podrías ver playlists públicas

2. **`playlist-modify-private`**
   - **Qué hace:** Te permite crear, editar y eliminar playlists privadas
   - **Ejemplo:** Crear una nueva playlist llamada "Gym Music"
   - **Sin este scope:** No podrías crear playlists privadas

3. **`playlist-modify-public`**
   - **Qué hace:** Te permite crear, editar y eliminar playlists públicas
   - **Ejemplo:** Crear una playlist que otros usuarios pueden ver
   - **Sin este scope:** No podrías crear playlists públicas

**Principio de Mínimo Privilegio:**
- Solo pide los scopes que realmente necesitas
- Si solo vas a leer playlists, no pidas `modify`
- El usuario verá qué permisos solicitas y puede negarlos

**Ejemplo visual:**
Cuando el usuario autoriza, Spotify muestra:
```
Esta app quiere:
✓ Leer tus playlists privadas
✓ Modificar tus playlists privadas
✓ Modificar tus playlists públicas

¿Autorizar? [Sí] [No]
```

---

### Entidad de Dominio (Domain Entity)

**¿Qué es?**
Una entidad de dominio es un objeto que representa un concepto importante del negocio/aplicación. Es parte del "lenguaje" de tu aplicación.

**Analogía:**
En un restaurante:
- **Entidades:** Mesa, Cliente, Pedido, Plato, Mesero
- Cada uno representa algo importante del negocio
- Tienen propiedades y relaciones entre sí

**En tu app:**
```dart
class PlaylistModel {
  final String id;
  final String name;
  
  const PlaylistModel({
    required this.id,
    required this.name,
  });
}
```

**¿Por qué "entidad de dominio"?**
- **Dominio:** El área de conocimiento de tu app (música, playlists)
- **Entidad:** Una "cosa" importante en ese dominio
- **Playlist** es una entidad porque es un concepto central de tu app

**Características de una entidad de dominio:**

1. **Representa algo del mundo real:**
   - Playlist = una lista de canciones
   - Song = una canción
   - User = un usuario

2. **Tiene identidad única:**
   - Cada playlist tiene un `id` único
   - No hay dos playlists con el mismo ID

3. **Tiene propiedades:**
   - Playlist tiene: `id`, `name`, `description`, etc.

4. **Es independiente de la UI:**
   - El modelo no sabe cómo se muestra en pantalla
   - Solo representa los datos

**Ejemplo de otras entidades posibles:**

```dart
// Entidad: Canción
class SongModel {
  final String id;
  final String name;
  final String artist;
  final int duration; // en segundos
}

// Entidad: Usuario
class UserModel {
  final String id;
  final String name;
  final String email;
}

// Entidad: Artista
class ArtistModel {
  final String id;
  final String name;
  final String imageUrl;
}
```

**Diferencia con otros conceptos:**

| Concepto | Ejemplo | Propósito |
|----------|---------|-----------|
| **Entidad de Dominio** | `PlaylistModel` | Representa un concepto del negocio |
| **DTO (Data Transfer Object)** | JSON de la API | Datos para transferir entre sistemas |
| **ViewModel** | `PlaylistViewModel` | Lógica y estado para la UI |

**En MVVM:**
- **Model** = Entidades de dominio
- Representan los datos puros
- No tienen lógica de negocio
- Son reutilizables en diferentes partes de la app

**Beneficios:**
- ✅ Código más claro y expresivo
- ✅ Fácil de entender qué representa
- ✅ Reutilizable
- ✅ Type-safe (seguro de tipos)

---

## 🔗 Relación entre los Términos

```
OAuth Flow:
1. Usuario autoriza → Spotify pide permisos (SCOPES)
2. Spotify redirige → Usa REDIRECT URI
3. App recibe token → Puede acceder a entidades (PLAYLISTS)
4. App usa token → Hace requests a API
5. API retorna datos → Se convierten a ENTIDADES DE DOMINIO
```

**Ejemplo completo:**
```
1. App solicita: scopes = ['playlist-read-private']
2. Usuario autoriza en Spotify
3. Spotify redirige a: redirectUri = 'myspotifyapp://callback'
4. App obtiene token
5. App hace GET /me/playlists
6. API retorna JSON
7. App convierte JSON → PlaylistModel (entidad de dominio)
8. ViewModel usa PlaylistModel
9. View muestra las playlists
```

---

**¡Feliz estudio! 🚀**

