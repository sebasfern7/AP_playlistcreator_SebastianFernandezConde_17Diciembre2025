import 'dart:convert';

import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:http/http.dart' as http;

import '../../core/spotify_config.dart';
import '../../models/playlist_model.dart';

abstract class ISpotifyService {
    Future<void> authenticate();
    Future<void> setTokenManually(String token);

    Future<List<PlaylistModel>> getUserPlaylists();

    Future<PlaylistModel> createPlaylist({
        required String name,
        String? description,
        bool isPublic = false,
    });

    Future<void> updatePlaylist({
        required String playlistId,
        String? name,
        String? description,
        bool? isPublic,
    });

    Future<void> deletePlaylist(String playlistId);
}

class SpotifyService implements ISpotifyService {
    static const _authBaseUrl = 'https://accounts.spotify.com';
    static const _apiBaseUrl = 'https://api.spotify.com/v1';

    String? _accessToken;
    String? _userId;

    // Método helper para obtener el user ID
    Future<String> _getUserId() async {
        if (_userId != null) return _userId!;
        
        final headers = _getAuthHeaders();
        final response = await http.get(
            Uri.parse('$_apiBaseUrl/me'),
            headers: headers,
        );

        if (response.statusCode != 200) {
            throw Exception('Error al obtener información del usuario: ${response.body}');
        }

        final data = jsonDecode(response.body) as Map<String, dynamic>;
        _userId = data['id'] as String;
        return _userId!;
    }

    @override
    Future<void> authenticate() async {
        final uri = Uri.parse('$_authBaseUrl/authorize').replace(
            queryParameters: {
                'client_id': SpotifyConfig.clientId,
                'response_type': 'code',
                'redirect_uri': SpotifyConfig.redirectUri,
                'scope': SpotifyConfig.scopes,
            },
        );

        final result = await FlutterWebAuth2.authenticate(
            url: uri.toString(),
            callbackUrlScheme: 'miappdemo', //debe coincidir con el redirectUri

        );

        final callbackUri = Uri.parse(result);
        final code = callbackUri.queryParameters['code'];
        if (code == null) {
            throw Exception('No se recibio el codigo de autorizacion de Spotify');
        }

        final tokenResponse = await http.post(
            Uri.parse('$_authBaseUrl/api/token'),
            headers: {
                'Content-Type': 'application/x-www-form-urlencoded',
            },
            body: {
                'grant_type': 'authorization_code',
                'code': code,
                'redirect_uri': SpotifyConfig.redirectUri,
                'client_id': SpotifyConfig.clientId,
                // Si necesitas client_secret, añádelo aquí o usa PKCE (más seguro)
            }
        );

        if (tokenResponse.statusCode != 200) {
            throw Exception('Error al obtener el token de Spotify: ${tokenResponse.body}'
            );
        }

        final data = jsonDecode(tokenResponse.body) as Map<String, dynamic>;
        _accessToken = data['access_token'] as String?;
    }

    @override
    Future<void> setTokenManually(String token) async {
        _accessToken = token;
        // Limpiar user ID para que se obtenga de nuevo con el nuevo token
        _userId = null;
        // Opcionalmente intentar obtener el user ID
        try {
            await _getUserId();
        } catch (e) {
            // Si falla, no es crítico, el token ya está establecido
        }
    }

    @override
    Future<List<PlaylistModel>> getUserPlaylists() async {
        final headers = _getAuthHeaders();
        final allPlaylists = <PlaylistModel>[];
        String? nextUrl = '$_apiBaseUrl/me/playlists?limit=100';

        // Manejar paginación para obtener todas las playlists
        while (nextUrl != null) {
            final response = await http.get(
                Uri.parse(nextUrl),
                headers: headers,
            );

            if (response.statusCode != 200) {
                throw Exception('Error al obtener playlists: ${response.body}');
            }

            final data = jsonDecode(response.body) as Map<String, dynamic>;
            final items = data['items'] as List<dynamic>? ?? [];

            allPlaylists.addAll(items.map((item) {
                return PlaylistModel(
                    id: item['id'] as String,
                    name: item['name'] as String,
                );
            }));

            // Obtener la URL de la siguiente página
            nextUrl = data['next'] as String?;
        }

        return allPlaylists;
    }

    @override
    Future<PlaylistModel> createPlaylist({
        required String name,
        String? description,
        bool isPublic = false,
    }) async {
        final headers = _getAuthHeaders();
        final userId = await _getUserId();

        final body = <String, dynamic>{
            'name': name,
            'public': isPublic,
        };

        if (description != null && description.isNotEmpty) {
            body['description'] = description;
        }

        final response = await http.post(
            Uri.parse('$_apiBaseUrl/users/$userId/playlists'),
            headers: headers,
            body: jsonEncode(body),
        );

        if (response.statusCode != 201) {
            throw Exception('Error al crear playlist: ${response.body}');
        }

        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return PlaylistModel(
            id: data['id'] as String,
            name: data['name'] as String,
        );
    }

    @override
    Future<void> updatePlaylist({
        required String playlistId,
        String? name,
        String? description,
        bool? isPublic,
    }) async {
        final headers = _getAuthHeaders();

        final body = <String, dynamic>{};

        if (name != null) {
            body['name'] = name;
        }

        if (description != null) {
            body['description'] = description;
        }

        if (isPublic != null) {
            body['public'] = isPublic;
        }

        // Si no hay nada que actualizar, retornar sin hacer nada
        if (body.isEmpty) {
            return;
        }

        final response = await http.put(
            Uri.parse('$_apiBaseUrl/playlists/$playlistId'),
            headers: headers,
            body: jsonEncode(body),
        );

        if (response.statusCode != 200) {
            throw Exception('Error al actualizar playlist: ${response.body}');
        }
    }

    @override
    Future<void> deletePlaylist(String playlistId) async {
        if (playlistId.isEmpty) {
            throw Exception('El ID de la playlist no puede estar vacío');
        }

        if (_accessToken == null || _accessToken!.isEmpty) {
            throw Exception('No hay token de acceso. Por favor, autentícate primero.');
        }

        final headers = _getAuthHeaders();

        // Spotify no tiene un endpoint directo para eliminar playlists,
        // pero puedes "unfollow" una playlist que hayas creado
        // Esto efectivamente la elimina de tu biblioteca
        final uri = Uri.parse('$_apiBaseUrl/playlists/$playlistId/followers');
        
        try {
            final response = await http.delete(
                uri,
                headers: headers,
            );

            // Spotify devuelve 200 cuando se hace unfollow exitosamente
            if (response.statusCode != 200) {
                final errorBody = response.body.isNotEmpty 
                    ? response.body 
                    : 'Error desconocido (status: ${response.statusCode})';
                throw Exception('Error al eliminar playlist: $errorBody');
            }
        } catch (e) {
            if (e is Exception) {
                rethrow;
            }
            throw Exception('Error de conexión al eliminar playlist: ${e.toString()}');
        }
    }

    Map<String, String> _getAuthHeaders() {
        if (_accessToken == null || _accessToken!.isEmpty) {
            throw Exception('No hay token de acceso. Llama primero a authenticate().');
        }
        return {
            'Authorization': 'Bearer ${_accessToken!}',
            'Content-Type': 'application/json',
        };
    }
}