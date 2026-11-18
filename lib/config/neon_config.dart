class NeonConfig {
  static const String authUrl = String.fromEnvironment(
    'NEON_AUTH_URL',
    defaultValue:
        'https://ep-tiny-bread-b6v1prd6.neonauth.c-2.sa-east-1.aws.neon.tech/neondb/auth',
  );

  static const String dataApiUrl = String.fromEnvironment(
    'NEON_DATA_API_URL',
    defaultValue:
        'https://ep-tiny-bread-b6v1prd6.apirest.c-2.sa-east-1.aws.neon.tech/neondb/rest/v1',
  );

  static const String origin = String.fromEnvironment(
    'NEON_ORIGIN',
    defaultValue: 'http://localhost:3000',
  );

  static const String passwordResetRedirect = String.fromEnvironment(
    'NEON_RESET_REDIRECT',
    defaultValue: 'https://web-financeiro-ten.vercel.app/reset-password',
  );

  static bool get isConfigured =>
      authUrl.trim().isNotEmpty && dataApiUrl.trim().isNotEmpty;

  static String get authRoot {
    var url = authUrl.trim();
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    return url;
  }

  static String get restUrl {
    var url = dataApiUrl.trim();
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    if (url.endsWith('/rest/v1')) return url;
    return '$url/rest/v1';
  }
}
