import 'package:shared_preferences/shared_preferences.dart';
import '../models/config_model.dart';
import '../api.dart';

/// Config MANUAL saja — tidak fetch GitHub.
class ConfigService {
  static ConfigModel? lastConfig;

  /// Ganti server HANYA di sini (atau lewat Api.api di api.dart)
  static const String forcedServerUrl = 'http://38.17.125.133:2374';

  static Future<ConfigModel> bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('server_url', forcedServerUrl);
    Api.api = forcedServerUrl;

    final cfg = ConfigModel(
      serverUrl: forcedServerUrl,
      maintenance: prefs.getBool('maintenance') ?? false,
      forceUpdate: false,
      versionCode: prefs.getString('version_code') ?? Api.currentVersion,
      apkUrl: prefs.getString('apk_url') ?? '',
      updateMessage: prefs.getString('update_message') ?? '',
    );
    lastConfig = cfg;
    print('[CONFIG] Manual server only: $forcedServerUrl');
    return cfg;
  }

  static Future<ConfigModel?> fetchFromGithub() async {
    // GitHub dimatikan total
    return null;
  }

  static Future<ConfigModel> fetchConfig(String keyToken) async {
    return await getLocalConfig();
  }

  static Future<ConfigModel> getLocalConfig() async {
    final prefs = await SharedPreferences.getInstance();
    return ConfigModel(
      serverUrl: forcedServerUrl,
      maintenance: prefs.getBool('maintenance') ?? false,
      forceUpdate: false,
      versionCode: prefs.getString('version_code') ?? Api.currentVersion,
      apkUrl: prefs.getString('apk_url') ?? '',
      updateMessage: prefs.getString('update_message') ?? '',
    );
  }

  static Future<void> saveLocalConfig(ConfigModel config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('server_url', forcedServerUrl);
    await prefs.setBool('maintenance', config.maintenance);
    await prefs.setBool('force_update', false);
    await prefs.setString('version_code', config.versionCode);
    await prefs.setString('apk_url', config.apkUrl);
    await prefs.setString('update_message', config.updateMessage);
    Api.api = forcedServerUrl;
    lastConfig = config;
  }

  static Future<bool> updateConfigViaBot(
      String keyToken, Map<String, dynamic> newConfig) async {
    // GitHub / remote config update dimatikan
    return false;
  }

  static bool needsUpdate(ConfigModel cfg) => false;

  static int _compareVersion(String a, String b) => 0;
}
