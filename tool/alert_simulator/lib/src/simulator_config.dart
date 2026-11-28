import 'dart:convert';

/// Where the simulator raises alerts: the Supabase project and its service key.
///
/// Both come from environment variables read when the tool starts, never from
/// `--dart-define` or `env.json`: the service key must not be compiled into a binary or
/// end up in a file that the app reads (see README.md).
class SimulatorConfig {
  const SimulatorConfig({required this.url, required this.serviceKey});

  static const urlVariable = 'SUPABASE_URL';
  static const keyVariable = 'SUPABASE_SERVICE_ROLE_KEY';

  /// The project URL, e.g. `https://<ref>.supabase.co`.
  final Uri url;

  /// The service key: legacy `service_role` (a JWT, `eyJ…`) or new `sb_secret_…`.
  final String serviceKey;

  /// The config from [environment], or the names of the variables that are missing.
  static ({SimulatorConfig? config, List<String> missing}) fromEnvironment(
    Map<String, String> environment,
  ) {
    final url = environment[urlVariable]?.trim() ?? '';
    final key = environment[keyVariable]?.trim() ?? '';
    // The guide's examples (`https://<ref>.supabase.co`, `<clave …>`) count as missing.
    bool placeholder(String value) =>
        value.contains('<') || value.contains('>');
    final missing = [
      if (placeholder(url) || Uri.tryParse(url)?.hasAuthority != true)
        urlVariable,
      if (key.isEmpty || placeholder(key)) keyVariable,
    ];
    if (missing.isNotEmpty) return (config: null, missing: missing);
    return (
      config: SimulatorConfig(url: Uri.parse(url), serviceKey: key),
      missing: const [],
    );
  }

  /// The project host, shown so the analyst knows which database receives the alerts.
  String get host => url.host;

  /// A publishable or anon key cannot run the function: the database refuses it.
  bool get looksPublishable =>
      serviceKey.startsWith('sb_publishable_') ||
      _jwtRole(serviceKey) == 'anon';

  /// Legacy keys are JWTs: they also go in `Authorization`. New secret keys do not.
  bool get isJwt => serviceKey.startsWith('eyJ');
}

/// The `role` claim of a JWT, without verifying it: only to warn about the wrong key.
String? _jwtRole(String token) {
  final parts = token.split('.');
  if (parts.length != 3) return null;
  try {
    final payload = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
    );
    return payload is Map<String, dynamic> ? payload['role'] as String? : null;
  } on FormatException {
    return null;
  }
}
