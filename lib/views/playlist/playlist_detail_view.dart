import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/playlist_viewmodel.dart';

class PlaylistDetailView extends StatelessWidget {
    final String playlistId;
    final String playlistName;
    final bool isNewPlaylist;

    const PlaylistDetailView({
        super.key,
        required this.playlistId,
        required this.playlistName,
        required this.isNewPlaylist,
    });

    @override
    Widget build(BuildContext context) {
        final theme = Theme.of(context);

        return Scaffold(
            backgroundColor: Colors.black,
            appBar: AppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                leading: IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.of(context).pop(),
                ),
                actions: [
                    PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert),
                        color: const Color(0xFF1A1A1A),
                        onSelected: (value) {
                            if (value == 'edit') {
                                _showEditPlaylistDialog(context);
                            } else if (value == 'delete') {
                                _showDeleteConfirmation(context);
                            }
                        },
                        itemBuilder: (context) => [
                            const PopupMenuItem(
                                value: 'edit',
                                child: Row(
                                    children: [
                                        Icon(Icons.edit, color: Colors.white),
                                        SizedBox(width: 8),
                                        Text(
                                            'Editar',
                                            style: TextStyle(color: Colors.white),
                                        ),
                                    ],
                                ),
                            ),
                            const PopupMenuItem(
                                value: 'delete',
                                child: Row(
                                    children: [
                                        Icon(Icons.delete, color: Colors.red),
                                        SizedBox(width: 8),
                                        Text(
                                            'Eliminar',
                                            style: TextStyle(color: Colors.red),
                                        ),
                                    ],
                                ),
                            ),
                        ],
                    ),
                ],
            ),
            body: SingleChildScrollView(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                        Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Row(
                                children: [
                                    Container(
                                        width: 200,
                                        height: 200,
                                        decoration: BoxDecoration(
                                            color: Colors.grey[800],
                                            borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: const Icon(
                                            Icons.music_note,
                                            size: 80,
                                            color: Colors.white70,
                                        ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                        child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                                Text(
                                                    playlistName,
                                                    style: theme.textTheme.headlineMedium?.copyWith(
                                                        color: Colors.white,
                                                        fontWeight: FontWeight.bold,
                                                    ),
                                                ),
                                                const SizedBox(height: 8),
                                                Row(
                                                    children: [
                                                        const CircleAvatar(
                                                            radius: 12,
                                                            backgroundColor: Colors.grey,
                                                        ),
                                                        const SizedBox(width: 8),
                                                        Text(
                                                            'Sebastian (SEB)',
                                                            style: theme.textTheme.bodySmall?.copyWith(
                                                                color: Colors.white70,
                                                            ),
                                                        ),
                                                    ],
                                                ),
                                                const SizedBox(height: 8),
                                                Text(
                                                    '0 min',
                                                    style: theme.textTheme.bodySmall?.copyWith(
                                                        color: Colors.white70,
                                                    ),
                                                ),
                                            ],
                                        ),
                                    ),
                                ],
                            ),
                        ),
                    ],
                ),
            ),
        );
    }

    void _showEditPlaylistDialog(BuildContext context) {
        final nameController = TextEditingController(text: playlistName);
        final viewModel = context.read<PlaylistViewModel>();

        showDialog(
            context: context,
            builder: (dialogContext) => AlertDialog(
                backgroundColor: const Color(0xFF1A1A1A),
                title: const Text(
                    'Editar playlist',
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
                                await viewModel.updatePlaylist(
                                    playlistId: playlistId,
                                    name: name,
                                );
                                if (dialogContext.mounted) {
                                    Navigator.of(dialogContext).pop();
                                    Navigator.of(dialogContext).pop('updated'); // Volver a la vista anterior
                                }
                                if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                            content: Text('Playlist actualizada exitosamente'),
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
                                                'Error al actualizar playlist: ${e.toString()}',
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
                        child: const Text('Guardar'),
                    ),
                ],
            ),
        );
    }

    void _showDeleteConfirmation(BuildContext context) {
        final viewModel = context.read<PlaylistViewModel>();

        showDialog(
            context: context,
            builder: (dialogContext) => AlertDialog(
                backgroundColor: const Color(0xFF1A1A1A),
                title: const Text(
                    'Eliminar playlist',
                    style: TextStyle(color: Colors.white),
                ),
                content: Text(
                    '¿Estás seguro de que quieres eliminar "$playlistName"? Esta acción no se puede deshacer.',
                    style: const TextStyle(color: Colors.white70),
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
                            if (playlistId.isEmpty) {
                                if (dialogContext.mounted) {
                                    Navigator.of(dialogContext).pop();
                                }
                                if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                            content: Text('Error: ID de playlist inválido'),
                                            backgroundColor: Colors.red,
                                        ),
                                    );
                                }
                                return;
                            }

                            try {
                                await viewModel.deletePlaylist(playlistId);
                                if (dialogContext.mounted) {
                                    Navigator.of(dialogContext).pop();
                                    Navigator.of(dialogContext).pop('deleted'); // Volver a la vista anterior
                                }
                                if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                            content: Text('Playlist eliminada exitosamente'),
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
                                                'Error al eliminar playlist: ${e.toString()}',
                                            ),
                                            backgroundColor: Colors.red,
                                        ),
                                    );
                                }
                            }
                        },
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                        ),
                        child: const Text('Eliminar'),
                    ),
                ],
            ),
        );
    }
}

