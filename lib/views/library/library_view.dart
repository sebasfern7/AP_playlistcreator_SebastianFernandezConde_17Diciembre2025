import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/playlist_viewmodel.dart';
import '../../widgets/common/primary_button.dart';
import '../playlist/playlist_detail_view.dart';
import '../playlist_create/playlist_type_bottom_sheet.dart';

class LibraryView extends StatefulWidget {
    const LibraryView({super.key});

    @override
    State<LibraryView> createState() => _LibraryViewState();
}

class _LibraryViewState extends State<LibraryView> {
    @override
    void initState() {
        super.initState();
        WidgetsBinding.instance.addPostFrameCallback((_) {
            final viewModel = context.read<PlaylistViewModel>();
            if (viewModel.isAuthenticated) {
                viewModel.loadPlaylists();
            }
        });
    }

    @override
    Widget build(BuildContext context) {
        return Scaffold(
            backgroundColor: Colors.black,
            appBar: AppBar(
                backgroundColor: Colors.black,
                elevation: 0,
                title: const Text(
                    'Tu biblioteca',
                    style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                    ),
                ),
                actions: [
                    IconButton(
                        icon: const Icon(Icons.add),
                        onPressed: () => _showCreatePlaylistFlow(context),
                    ),
                    IconButton(
                        icon: const Icon(Icons.info_outline),
                        onPressed: () => _showTokenDialog(context),
                    ),
                ],
            ),
            body: Consumer<PlaylistViewModel>(
                builder: (context, viewModel, child) {
                    // Si no está autenticado, mostrar botón de login
                    if (!viewModel.isAuthenticated) {
                        return Center(
                            child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                    const Text(
                                        'Inicia sesión con Spotify',
                                        style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                        ),
                                    ),
                                    const SizedBox(height: 24),
                                    PrimaryButton(
                                        label: 'Iniciar sesión',
                                        onPressed: viewModel.isLoading
                                            ? () {}
                                            : () {
                                                _handleAuthenticate(context, viewModel);
                                            },
                                    ),
                                    if (viewModel.isLoading)
                                        const Padding(
                                            padding: EdgeInsets.only(top: 16),
                                            child: CircularProgressIndicator(),
                                        ),
                                ],
                            ),
                        );
                    }

                    // Si está cargando, mostrar indicador
                    if (viewModel.isLoading && viewModel.playlists.isEmpty) {
                        return const Center(
                            child: CircularProgressIndicator(),
                        );
                    }

                    // Si hay error, mostrarlo
                    if (viewModel.error != null && viewModel.playlists.isEmpty) {
                        return Center(
                            child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                    Text(
                                        'Error: ${viewModel.error}',
                                        style: const TextStyle(color: Colors.red),
                                        textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 16),
                                    ElevatedButton(
                                        onPressed: () {
                                            viewModel.clearError();
                                            viewModel.loadPlaylists();
                                        },
                                        child: const Text('Reintentar'),
                                    ),
                                ],
                            ),
                        );
                    }

                    // Mostrar las playlists
                    return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                            const SizedBox(height: 8),
                            _CategoryChips(),
                            const SizedBox(height: 12),
                            Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                child: Row(
                                    children: [
                                        Icon(
                                            Icons.swap_vert,
                                            color: Colors.white.withOpacity(0.8),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                            'Recientes',
                                            style: TextStyle(
                                                color: Colors.white.withOpacity(0.8),
                                                fontSize: 14,
                                            ),
                                        ),
                                    ],
                                ),
                            ),
                            Expanded(
                                child: viewModel.playlists.isEmpty
                                    ? const Center(
                                        child: Text(
                                            'No tienes playlists',
                                            style: TextStyle(color: Colors.white70),
                                        ),
                                    )
                                    : ListView.builder(
                                        padding: const EdgeInsets.symmetric(horizontal: 16),
                                        itemCount: viewModel.playlists.length,
                                        itemBuilder: (context, index) {
                                            final playlist = viewModel.playlists[index];
                                            return _PlaylistTile(
                                                color: Colors.grey[800]!,
                                                icon: Icons.music_note,
                                                title: playlist.name,
                                                subtitle: 'Playlist',
                                                playlistId: playlist.id,
                                            );
                                        },
                                    ),
                            ),
                        ],
                    );
                },
            ),
        );
    }

    void _showCreatePlaylistFlow(BuildContext context) {
        showModalBottomSheet(
            context: context,
            backgroundColor: const Color(0xFF1A1A1A),
            shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            builder: (context) => const PlaylistTypeBottomSheet(),
        ).then((result) {
            if (result == PlaylistType.standard && context.mounted) {
                _showCreatePlaylistDialog(context);
            }
        });
    }

    void _showCreatePlaylistDialog(BuildContext context) {
        final nameController = TextEditingController();
        final viewModel = context.read<PlaylistViewModel>();

        showDialog(
            context: context,
            builder: (dialogContext) => AlertDialog(
                backgroundColor: const Color(0xFF1A1A1A),
                title: const Text(
                    'Crear nueva playlist',
                    style: TextStyle(color: Colors.white),
                ),
                content: TextField(
                    controller: nameController,
                    autofocus: true,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                        hintText: 'Nombre de la playlist',
                        hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
                        filled: true,
                        fillColor: Colors.grey[800],
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                        ),
                    ),
                ),
                actions: [
                    TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        child: const Text(
                            'Cancelar',
                            style: TextStyle(color: Colors.white70),
                        ),
                    ),
                    ElevatedButton(
                        onPressed: () async {
                            final name = nameController.text.trim();
                            if (name.isEmpty) {
                                if (dialogContext.mounted) {
                                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                                        const SnackBar(
                                            content: Text('Por favor ingresa un nombre'),
                                            backgroundColor: Colors.red,
                                        ),
                                    );
                                }
                                return;
                            }

                            try {
                                await viewModel.createPlaylist(name: name);
                                if (dialogContext.mounted) {
                                    Navigator.of(dialogContext).pop();
                                }
                                if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                            content: Text('Playlist creada exitosamente'),
                                            backgroundColor: Colors.green,
                                        ),
                                    );
                                }
                            } catch (e) {
                                if (dialogContext.mounted) {
                                    Navigator.of(dialogContext).pop();
                                }
                                if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                            content: Text(
                                                'Error al crear playlist: ${e.toString()}',
                                            ),
                                            backgroundColor: Colors.red,
                                        ),
                                    );
                                }
                            }
                        },
                        style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1ED760),
                            foregroundColor: Colors.black,
                        ),
                        child: const Text('Crear'),
                    ),
                ],
            ),
        );
    }

    Future<void> _handleAuthenticate(
        BuildContext context,
        PlaylistViewModel viewModel,
    ) async {
        try {
            await viewModel.authenticate();
            if (context.mounted) {
                await viewModel.loadPlaylists();
            }
        } catch (e) {
            if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text('Error: ${viewModel.error ?? e.toString()}'),
                        backgroundColor: Colors.red,
                    ),
                );
            }
        }
    }

    void _showTokenDialog(BuildContext context) {
        final viewModel = context.read<PlaylistViewModel>();
        final tokenController = TextEditingController();

        showDialog(
            context: context,
            builder: (context) => AlertDialog(
                backgroundColor: Colors.grey[900],
                title: const Text(
                    'Insertar Token',
                    style: TextStyle(color: Colors.white),
                ),
                content: SingleChildScrollView(
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                            const Text(
                                'Pega aquí el token de Postman:',
                                style: TextStyle(color: Colors.white70),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                                controller: tokenController,
                                style: const TextStyle(color: Colors.white, fontSize: 12),
                                decoration: InputDecoration(
                                    hintText: 'Token de acceso',
                                    hintStyle: const TextStyle(color: Colors.white38),
                                    filled: true,
                                    fillColor: Colors.grey[800],
                                    border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8),
                                        borderSide: BorderSide.none,
                                    ),
                                ),
                                maxLines: 3,
                            ),
                        ],
                    ),
                ),
                actions: [
                    TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Cancelar'),
                    ),
                    TextButton(
                        onPressed: () async {
                            final token = tokenController.text.trim();
                            if (token.isNotEmpty) {
                                try {
                                    await viewModel.setTokenManually(token);
                                    if (context.mounted) {
                                        Navigator.of(context).pop();
                                        ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(
                                                content: Text('Token guardado correctamente'),
                                                backgroundColor: Colors.green,
                                                duration: Duration(seconds: 2),
                                            ),
                                        );
                                    }
                                } catch (e) {
                                    if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                                content: Text('Error: ${e.toString()}'),
                                                backgroundColor: Colors.red,
                                            ),
                                        );
                                    }
                                }
                            }
                        },
                        child: const Text('Guardar'),
                    ),
                ],
            ),
        );
    }
}

class _CategoryChips extends StatelessWidget {
    @override
    Widget build(BuildContext context) {
        return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _CategoryChip(label: 'Playlists', isSelected: true),
        );
    }
}

class _CategoryChip extends StatelessWidget {
    final String label;
    final bool isSelected;

    const _CategoryChip({
        required this.label,
        this.isSelected = false,
    });

    @override
    Widget build(BuildContext context) {
        return FilterChip(
            label: Text(label),
            selected: isSelected,
            onSelected: (_) {},
            selectedColor: Colors.white.withOpacity(0.2),
            labelStyle: TextStyle(
                color: isSelected ? Colors.white : Colors.white70,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            ),
        );
    }
}

class _PlaylistTile extends StatelessWidget {
    final Color color;
    final IconData icon;
    final String title;
    final String subtitle;
    final bool pinned;
    final String playlistId;

    const _PlaylistTile({
        required this.color,
        required this.icon,
        required this.title,
        required this.subtitle,
        required this.playlistId,
        this.pinned = false,
    });

    @override
    Widget build(BuildContext context) {
        final theme = Theme.of(context);

        return ListTile(
            contentPadding: const EdgeInsets.symmetric(vertical: 6),
            leading: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                    icon,
                    color: Colors.white,
                    size: 30,
                ),
            ),
            title: Row(
                children: [
                    Expanded(
                        child: Text(
                            title,
                            style: theme.textTheme.bodyLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                            ),
                        ),
                    ),
                    if (pinned)
                        const Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: Icon(
                                Icons.push_pin,
                                size: 16,
                                color: Color(0xFF1ED760),
                            ),
                        ),
                ],
            ),
            subtitle: Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white70,
                ),
            ),
            onTap: () async {
                final result = await Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => PlaylistDetailView(
                            playlistId: playlistId,
                            playlistName: title,
                            isNewPlaylist: false,
                        ),
                    ),
                );
                // Si se eliminó la playlist, recargar la lista
                // Si se actualizó, NO recargar porque ya se actualizó localmente
                // y la API puede tener retraso en la sincronización
                if (result == 'deleted') {
                    final viewModel = context.read<PlaylistViewModel>();
                    if (!viewModel.isLoading) {
                        await viewModel.loadPlaylists();
                    }
                }
                // Si result == 'updated', no recargamos porque ya se actualizó localmente
            },
        );
    }
}

