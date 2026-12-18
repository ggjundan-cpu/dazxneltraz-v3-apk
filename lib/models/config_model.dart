import '../api.dart';

class ConfigModel {
  final String serverUrl;
  final bool maintenance;
  final bool forceUpdate;
  final String versionCode; // versi minimal / versi terbaru dari GitHub
  final String apkUrl; // link download APK baru
  final String updateMessage;

  ConfigModel({
    required this.serverUrl,
    required this.maintenance,
    required this.forceUpdate,
    required this.versionCode,
    this.apkUrl = '',
    this.updateMessage = '',
  });

  factory ConfigModel.fromJson(Map<String, dynamic> json) {
    return ConfigModel(
      serverUrl: (json['serverUrl'] ?? Api.api).toString(),
      maintenance: json['maintenance'] == true || json['maintenance'] == 'true',
      forceUpdate: json['forceUpdate'] == true || json['forceUpdate'] == 'true',
      versionCode: (json['versionCode'] ?? '1.0.0').toString(),
      apkUrl: (json['apkUrl'] ?? '').toString(),
      updateMessage: (json['updateMessage'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'serverUrl': serverUrl,
        'maintenance': maintenance,
        'forceUpdate': forceUpdate,
        'versionCode': versionCode,
        'apkUrl': apkUrl,
        'updateMessage': updateMessage,
      };
}
