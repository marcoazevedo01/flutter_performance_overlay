import 'dart:convert';

import 'package:flutter/services.dart';

/// Faz o parse de `version.json` (Flutter Web/Desktop) retornando `(appName, appVersion)`.
(String?, String?) parseVersionJsonMetadata(String body) {
  String? appName;
  String? appVersion;
  try {
    final json = jsonDecode(body);
    if (json is Map) {
      final name = json['app_name']?.toString().trim();
      final ver = json['version']?.toString().trim();
      final build = json['build_number']?.toString().trim();
      if (name != null && name.isNotEmpty) appName = name;
      if (ver != null && ver.isNotEmpty) {
        appVersion = (build != null && build.isNotEmpty) ? '$ver+$build' : ver;
      }
    }
  } catch (_) {}
  return (appName, appVersion);
}

/// Lê metadados via MethodChannel padrão do `package_info_plus` quando disponível no app.
Future<(String?, String?)> readPackageInfoChannelMetadata() async {
  String? appName;
  String? appVersion;
  try {
    const channel = MethodChannel('dev.fluttercommunity.plus/package_info');
    final info = await channel.invokeMapMethod<String, dynamic>('getAll');
    if (info != null) {
      final name = info['appName']?.toString().trim();
      final ver = info['version']?.toString().trim();
      final build = info['buildNumber']?.toString().trim();
      if (name != null && name.isNotEmpty) appName = name;
      if (ver != null && ver.isNotEmpty) {
        appVersion = (build != null && build.isNotEmpty) ? '$ver+$build' : ver;
      }
    }
  } catch (_) {}
  return (appName, appVersion);
}
