class FirebaseOptionsConfig {
  static const appCheckWebSiteKey = String.fromEnvironment(
    'APP_CHECK_RECAPTCHA_SITE_KEY',
  );
  static const mapTileUrl = String.fromEnvironment('MAP_TILE_URL');
  static const exerciseTileAttribution = '© OpenStreetMap contributors';
}
