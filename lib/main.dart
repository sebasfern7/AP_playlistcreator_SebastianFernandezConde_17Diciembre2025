import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'services/api/spotify_service.dart';
import 'viewmodels/playlist_viewmodel.dart';
import 'views/library/library_view.dart';

void main() {
  runApp(const PlaylistCreatorApp());
}

class PlaylistCreatorApp extends StatelessWidget {
  const PlaylistCreatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Proporcionamos el servicio
        Provider<ISpotifyService>(
          create: (_) => SpotifyService(),
        ),
        // Proporcionamos el ViewModel
        ChangeNotifierProvider(
          create: (context) => PlaylistViewModel(
            context.read<ISpotifyService>(),
      ),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Playlist Creator',
        theme: ThemeData.dark().copyWith(
          scaffoldBackgroundColor: Colors.black,
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFF1ED760),
            secondary: Color(0xFF1ED760),
            surface: Colors.black,
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
          ),
        ),
        home: const LibraryView(),
      ),
    );
  }
}