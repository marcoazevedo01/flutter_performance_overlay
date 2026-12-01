import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_performance_overlay/flutter_performance_overlay.dart';
import 'package:flutter_performance_overlay/src/services/remote_relay/remote_relay_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Contrato Público da Lib (0.3.0)', () {
    test('generateInstanceId gera ID seguro com prefixo sanitizado e sem colisoes', () {
      final id1 = PerformanceMonitorService.generateInstanceId(prefix: 'Supra Help!');
      final id2 = PerformanceMonitorService.generateInstanceId(prefix: 'Supra Help!');

      expect(id1, startsWith('Supra_Help__'));
      expect(id1.length, greaterThan('Supra_Help__'.length + 16));
      expect(id1, isNot(equals(id2)));
    });

    test('PerformanceOverlayConfig.remote aplica defaults seguros e respeita connectRelay', () {
      final disconnected = PerformanceOverlayConfig.remote(
        appName: 'SupraHelp',
        instanceId: 'id-1',
        userName: 'Marco',
        relayUrl: 'wss://socket.example.com/perf-ws',
        relayKey: 'secret-key',
        connectRelay: false,
      );

      expect(disconnected.enabled, kDebugMode || kProfileMode);
      expect(disconnected.enableDevBridge, kDebugMode);
      expect(disconnected.sanitizeLogs, isTrue);
      expect(disconnected.startExpanded, isFalse);
      expect(disconnected.remoteRelayUrl, isNull);
      expect(disconnected.remoteRelayKey, isNull);
      expect(disconnected.instanceId, 'id-1');
      expect(disconnected.userName, 'Marco');

      final missingKey = PerformanceOverlayConfig.remote(
        appName: 'SupraHelp',
        relayUrl: 'wss://socket.example.com/perf-ws',
        relayKey: '',
        connectRelay: true,
      );
      expect(missingKey.remoteRelayUrl, isNull);
      expect(missingKey.remoteRelayKey, isNull);

      final connected = PerformanceOverlayConfig.remote(
        appName: 'SupraHelp',
        instanceId: 'id-1',
        userName: 'Marco',
        relayUrl: 'wss://socket.example.com/perf-ws',
        relayKey: 'secret-key',
        connectRelay: true,
      );
      expect(connected.remoteRelayUrl, 'wss://socket.example.com/perf-ws');
      expect(connected.remoteRelayKey, 'secret-key');
    });

    test('RemoteInstanceInfo faz parse/serializacao tipada e equality', () {
      final info = RemoteInstanceInfo.fromJson({
        'instanceId': 'inst-1',
        'appName': 'SupraVendas',
        'userName': 'Ana',
        'device': 'Web Browser',
        'version': '2.1.0',
      });

      expect(info.instanceId, 'inst-1');
      expect(info.appName, 'SupraVendas');
      expect(info.userName, 'Ana');
      expect(info.device, 'Web Browser');
      expect(info.version, '2.1.0');
      expect(
        info,
        equals(const RemoteInstanceInfo(
          instanceId: 'inst-1',
          appName: 'SupraVendas',
          userName: 'Ana',
          device: 'Web Browser',
          version: '2.1.0',
        )),
      );
      expect(info.toJson()['instanceId'], 'inst-1');
    });

    test('handleMessage entrega lista tipada em onTypedInstancesUpdated e respeita excludeInstanceId', () {
      List<RemoteInstanceInfo>? typedList;
      List<Map<String, dynamic>>? rawList;

      RemoteRelayProtocol.handleMessage(
        raw: jsonEncode({
          'type': 'instances',
          'list': [
            {
              'instanceId': 'self-id',
              'appName': 'SupraHelp',
              'userName': 'Marco',
              'device': 'Web Browser',
              'version': '1.0.0',
            },
            {
              'instanceId': 'colab-1',
              'appName': 'SupraHelp',
              'userName': 'Joao',
              'device': 'Web Browser',
              'version': '1.0.0',
            },
          ],
        }),
        isInspector: true,
        excludeInstanceId: 'self-id',
        sendJson: (_) {},
        onInstancesUpdated: (list) => rawList = list,
        onTypedInstancesUpdated: (list) => typedList = list,
      );

      expect(rawList?.length, 1);
      expect(typedList?.length, 1);
      expect(typedList!.first.instanceId, 'colab-1');
      expect(typedList!.first.userName, 'Joao');
    });

    test('PerformanceRemoteRelay aceita excludeMonitor e onTypedInstancesUpdated', () {
      final selfMonitor = PerformanceMonitorService(
        enableDevBridge: false,
        enableServiceExtensions: false,
        instanceId: 'panel-monitor-99',
      );
      addTearDown(selfMonitor.dispose);

      final relay = PerformanceRemoteRelay(
        relayUrl: 'wss://socket.example.com/perf-ws',
        isInspector: true,
        excludeMonitor: selfMonitor,
        onTypedInstancesUpdated: (_) {},
      );
      addTearDown(relay.dispose);

      expect(relay.effectiveExcludeInstanceId, 'panel-monitor-99');
    });
  });
}
