class SpotifyConfig {
  static const String clientId = '24d032f919e841198c9cf62f5d7420c8';
  static const String redirectUri = 'https://miappdemo.com/callback';

  // Scopes necesarios para CRUD de playlists
  static final String scopes = const [
    'playlist-read-private',
    'playlist-modify-private',
    'playlist-modify-public',
  ].join(' ');
}