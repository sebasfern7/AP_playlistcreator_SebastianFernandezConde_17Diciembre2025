import 'package:flutter/foundation.dart';

import '../models/playlist_model.dart';
import '../services/api/spotify_service.dart';

class PlaylistViewModel extends ChangeNotifier {
    final ISpotifyService _spotifyService;

    PlaylistViewModel(this._spotifyService);

    List<PlaylistModel> _playlists = [];
    bool _isLoading = false;
    String? _error;
    bool _isAuthenticated = false;
    
    List<PlaylistModel>  get playlists => _playlists;
    bool get isLoading => _isLoading;
    String? get error => _error;
    bool get isAuthenticated => _isAuthenticated;

    Future<void> authenticate() async {
        try {
            _isLoading = true;
            _error = null;
            notifyListeners();

            await _spotifyService.authenticate();

            _isAuthenticated = true;
        } catch (e) {
            _error = e.toString();
            _isAuthenticated = false;
            rethrow;
        } finally {
            _isLoading = false;
            notifyListeners();
        }
    }

    Future<void> loadPlaylists() async {
        try {
            _isLoading = true;
            _error = null;
            notifyListeners();

            final apiPlaylists = await _spotifyService.getUserPlaylists();
            
            // Hacer merge inteligente:
            // 1. Crear un mapa de playlists de la API por ID
            final apiPlaylistsMap = {for (var p in apiPlaylists) p.id: p};
            
            // 2. Actualizar playlists existentes con datos de la API, pero mantener las locales si no están en la API
            final updatedPlaylists = <PlaylistModel>[];
            final processedIds = <String>{};
            
            // Primero, agregar/actualizar playlists de la API
            for (var apiPlaylist in apiPlaylists) {
                updatedPlaylists.add(apiPlaylist);
                processedIds.add(apiPlaylist.id);
            }
            
            // Luego, agregar playlists locales que no están en la API (por sincronización)
            for (var localPlaylist in _playlists) {
                if (!processedIds.contains(localPlaylist.id)) {
                    updatedPlaylists.add(localPlaylist);
                }
            }
            
            _playlists = updatedPlaylists;
        } catch (e) {
            _error = e.toString();
            // No limpiar la lista si hay error, mantener lo que tenemos
            rethrow;
        } finally {
            _isLoading = false;
            notifyListeners();
        }
    }

    Future<PlaylistModel> createPlaylist({
        required String name,
        String? description,
        bool isPublic = false,
    }) async {
        try {
            _isLoading = true;
            _error = null;
            notifyListeners();

            final newPlaylist = await _spotifyService.createPlaylist(
                name: name,
                description: description,
                isPublic: isPublic,
            );

            // Añadir nueva playlist al inicio de la lista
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

            await _spotifyService.updatePlaylist(
                playlistId: playlistId,
                name: name,
                description: description,
                isPublic: isPublic,
            );

            // Actualizar la playlist en la lista local INMEDIATAMENTE
            // No recargar desde la API porque puede tener retraso en la sincronización
            final index = _playlists.indexWhere((p) => p.id == playlistId);
            if (index != -1) {
                // Actualizar solo los campos que se proporcionaron
                final currentPlaylist = _playlists[index];
                _playlists[index] = PlaylistModel(
                    id: currentPlaylist.id,
                    name: name ?? currentPlaylist.name,
                );
            } else {
                // Si no está en la lista local, recargar desde la API
                await loadPlaylists();
            }
        } catch (e) {
            _error = e.toString();
            rethrow;
        } finally {
            _isLoading = false;
            notifyListeners();
        }
    }

    Future<void> deletePlaylist(String playlistId) async {
        try {
            _isLoading = true;
            _error = null;
            notifyListeners();

            await _spotifyService.deletePlaylist(playlistId);

            // Remover la playlist de la lista local
            _playlists.removeWhere((p) => p.id == playlistId);
        } catch (e) {
            _error = e.toString();
            rethrow;
        } finally {
            _isLoading = false;
            notifyListeners();
        }
    }

    void clearError() {
        _error = null;
        notifyListeners();
    }

    /// Establece el token manualmente (útil para tokens de Postman)
    Future<void> setTokenManually(String token) async {
        try {
            _isLoading = true;
            _error = null;
            notifyListeners();

            await _spotifyService.setTokenManually(token);
            _isAuthenticated = true;

            // Recargar playlists después de establecer el token
            await loadPlaylists();
        } catch (e) {
            _error = e.toString();
            _isAuthenticated = false;
            rethrow;
        } finally {
            _isLoading = false;
            notifyListeners();
        }
    }
}