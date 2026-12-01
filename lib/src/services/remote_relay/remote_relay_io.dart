import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'remote_relay_base.dart';
import 'remote_relay_protocol.dart';

/// Cliente WebSocket nativo (IO) para relay remoto (modo passivo ou painel inspector).
class PerformanceRemoteRelay extends PerformanceRemoteRelayBase {
  WebSocket? _socket;
  StreamSubscription<dynamic>? _subscription;
  bool _connecting = false;

  PerformanceRemoteRelay({
    required super.relayUrl,
    super.relayKey,
    super.authToken,
    super.excludeInstanceId,
    super.excludeMonitor,
    super.monitorService,
    super.isInspector,
    super.reconnectDelay,
    super.onInstancesUpdated,
    super.onTypedInstancesUpdated,
    super.onChunkReceived,
    super.onStatusChanged,
  });

  @override
  bool get isConnected => _socket != null && _socket!.readyState == WebSocket.open;

  @override
  bool get hasActiveTransport => _connecting || _socket != null;

  @override
  void startConnect() {
    unawaited(_tryConnect());
  }

  Future<void> _tryConnect() async {
    if (isDisposed || _connecting) return;
    _connecting = true;
    markConnecting();
    try {
      final uri = RemoteRelayProtocol.buildUri(
        relayUrl,
        requireTlsForRemote: kReleaseMode,
      );
      final headers = (!isInspector && relayKey != null && relayKey!.isNotEmpty)
          ? {'x-perf-key': relayKey!}
          : null;
      final ws = await WebSocket.connect(uri.toString(), headers: headers)
          .timeout(const Duration(seconds: 8));
      if (isDisposed) {
        await ws.close();
        return;
      }

      ws.pingInterval = const Duration(seconds: 15);
      _socket = ws;
      onTransportConnected(sendAppRelayKeyFrame: false);

      _subscription = ws.listen(
        handleIncomingRaw,
        onDone: _onDisconnected,
        onError: (_) => _onDisconnected(),
        cancelOnError: true,
      );
    } on ArgumentError {
      setStatus(RelayConnectionStatus.disconnected);
    } catch (_) {
      scheduleReconnect();
    } finally {
      _connecting = false;
    }
  }

  @override
  void sendRaw(String encoded) {
    _socket?.add(encoded);
  }

  void _onDisconnected() {
    _subscription?.cancel();
    _subscription = null;
    _socket = null;
    scheduleReconnect();
  }

  @override
  void closeTransport() {
    _subscription?.cancel();
    _subscription = null;
    try {
      _socket?.close();
    } catch (_) {}
    _socket = null;
  }
}
