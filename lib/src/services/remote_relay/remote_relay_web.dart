import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';

import 'remote_relay_base.dart';
import 'remote_relay_protocol.dart';

@JS('WebSocket')
external JSFunction get _webSocketConstructor;

/// Cliente WebSocket nativo (Browser JS Interop) para relay remoto (modo passivo ou inspector).
class PerformanceRemoteRelay extends PerformanceRemoteRelayBase {
  JSObject? _socket;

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
  bool get isConnected {
    final state = _socket?['readyState']?.dartify();
    return state is num && state.toInt() == 1;
  }

  @override
  bool get hasActiveTransport => _socket != null;

  @override
  void startConnect() {
    if (isDisposed) return;
    markConnecting();
    try {
      final uri = RemoteRelayProtocol.buildUri(
        relayUrl,
        requireTlsForRemote: kReleaseMode,
      );
      final ws = _webSocketConstructor.callAsConstructor<JSObject>(uri.toString().toJS);
      _socket = ws;

      ws['onopen'] = ((JSAny? _) {
        onTransportConnected(sendAppRelayKeyFrame: true);
      }).toJS;

      ws['onmessage'] = ((JSObject event) {
        if (isDisposed) return;
        final data = event['data']?.dartify();
        if (data is String) {
          handleIncomingRaw(data);
        }
      }).toJS;

      ws['onclose'] = ((JSAny? _) => _onDisconnected()).toJS;
      ws['onerror'] = ((JSAny? _) => _onDisconnected()).toJS;
    } on ArgumentError {
      setStatus(RelayConnectionStatus.disconnected);
    } catch (_) {
      scheduleReconnect();
    }
  }

  @override
  void sendRaw(String encoded) {
    _socket?.callMethod('send'.toJS, encoded.toJS);
  }

  void _onDisconnected() {
    _socket = null;
    scheduleReconnect();
  }

  @override
  void closeTransport() {
    try {
      _socket?.callMethod('close'.toJS);
    } catch (_) {}
    _socket = null;
  }
}
