class Api {
  /// GANTI SERVER MANUAL DI SINI SAJA
  static String _api = 'http://38.17.125.133:2374';

  static String get api => _api;
  static set api(String value) {
    final v = value.trim().replaceAll(RegExp(r'/+$'), '');
    if (v.isNotEmpty) _api = v;
  }

  /// GitHub config DIMATIKAN — biarkan string kosong
  static const String githubConfigUrl = '';

  static const String loginEndpoint = '/api/login';
  static const String myInfoEndpoint = '/myInfo';
  static const String bugEndpoint = '/sendBug';
  static const String senderEndpoint = '/mySender';
  static const String userEndpoint = '/api/user';

  static const String configEndpoint = '/api/config';
  static const String updateConfigEndpoint = '/api/updateConfig';

  static const String currentVersion = '2.0.2';
}
