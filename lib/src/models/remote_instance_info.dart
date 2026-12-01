/// Metadados tipados de uma instância conectada ao servidor de relay remoto.
class RemoteInstanceInfo {
  final String instanceId;
  final String appName;
  final String? userName;
  final String device;
  final String version;

  const RemoteInstanceInfo({
    required this.instanceId,
    required this.appName,
    this.userName,
    required this.device,
    required this.version,
  });

  factory RemoteInstanceInfo.fromJson(Map<String, dynamic> json) {
    final rawUser = json['userName']?.toString().trim();
    return RemoteInstanceInfo(
      instanceId: json['instanceId']?.toString() ?? '',
      appName: json['appName']?.toString() ?? 'FlutterApp',
      userName: (rawUser != null && rawUser.isNotEmpty) ? rawUser : null,
      device: json['device']?.toString() ?? '-',
      version: json['version']?.toString() ?? '1.0.0',
    );
  }

  Map<String, dynamic> toJson() => {
        'instanceId': instanceId,
        'appName': appName,
        'userName': userName,
        'device': device,
        'version': version,
      };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RemoteInstanceInfo &&
          runtimeType == other.runtimeType &&
          instanceId == other.instanceId &&
          appName == other.appName &&
          userName == other.userName &&
          device == other.device &&
          version == other.version;

  @override
  int get hashCode => Object.hash(instanceId, appName, userName, device, version);

  @override
  String toString() =>
      'RemoteInstanceInfo(instanceId: $instanceId, appName: $appName, userName: $userName, device: $device, version: $version)';
}
