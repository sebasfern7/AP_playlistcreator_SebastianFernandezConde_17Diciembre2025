import 'package:flutter/material.dart';

enum PlaylistType {
    standard,
    collaborative,
    blend,
}

class PlaylistTypeBottomSheet extends StatelessWidget {
    const PlaylistTypeBottomSheet({super.key});

    @override
    Widget build(BuildContext context) {
        return Container(
            padding: const EdgeInsets.all(24),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                    // Handle bar
                    Center(
                        child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                                color: Colors.grey[700],
                                borderRadius: BorderRadius.circular(2),
                            ),
                        ),
                    ),
                    const SizedBox(height: 24),
                    // Opción de playlist
                    _PlaylistTypeOption(
                        type: PlaylistType.standard,
                        icon: Icons.queue_music,
                        title: 'Playlist',
                        description: 'Crea una playlist con canciones o episodios',
                        onTap: () {
                            Navigator.of(context).pop(PlaylistType.standard);
                            // TODO: Navegar a pantalla de creación
                        },
                    ),
                    const SizedBox(height: 16),
                ],
            ),
        );
    }
}

class _PlaylistTypeOption extends StatelessWidget {
    final PlaylistType type;
    final IconData icon;
    final String title;
    final String description;
    final VoidCallback onTap;

    const _PlaylistTypeOption({
        required this.type,
        required this.icon,
        required this.title,
        required this.description,
        required this.onTap,
    });

    @override
    Widget build(BuildContext context) {
        return InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                    children: [
                        Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                                color: Colors.grey[800],
                                shape: BoxShape.circle,
                            ),
                            child: Icon(
                                icon,
                                color: Colors.white70,
                                size: 28,
                            ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                    Text(
                                        title,
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                        ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                        description,
                                        style: TextStyle(
                                            color: Colors.white.withOpacity(0.7),
                                            fontSize: 14,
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
}

