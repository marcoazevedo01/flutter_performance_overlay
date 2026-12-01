import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';

import '../../models/remote_instance_info.dart';
import '../performance_monitor_service.dart';
import 'remote_relay_protocol.dart';

/// Base compartilhada para clientes WebSocket (IO e Web) do relay remoto.
abstract class PerformanceRemoteRelayBase with WidgetsBindingObserver {
  final String relayUrl;
  final String? relayKey;
  final String? authToken;
  final String? excludeInstanceId;
  final PerformanceMonitorService? excludeMonitor;
  final PerformanceMonitorService? monitorService;
  final bool isInspector;
  final Duration reconnectDelay;
  final void Function(List<Map<String, dynamic>> instances)? onInstancesUpdated;
  final void Function(List<RemoteInstanceInfo> instances)? onTypedInstancesUpdated;
  final void Function(Map<String, dynamic> chunkEvent)? onChunkReceived;
  final void Function(RelayConnectionStatus status)? onStatusChanged;

  Timer? _reconnectTimer;
  final List<Map<String, dynamic>> _pendingChunks = [];
  bool _disposed = false;
  bool _hasConnectedBefore = false;
  bool _observerAttached = false;
  bool _hasPendingList = false;
  String? _pendingListAuthToken;
  RelayConnectionStatus _status = RelayConnectionStatus.disconnected;

  PerformanceRemoteRelayBase({
    required this.relayUrl,
    this.relayKey,
    this.authToken,
    this.excludeInstanceId,
    this.excludeMonitor,
    this.monitorService,
    this.isInspector = false,
    this.reconnectDelay = const Duration(seconds: 5),
    this.onInstancesUpdated,
    this.onTypedInstancesUpdated,
    this.onChunkReceived,
    this.onStatusChanged,
  });

  String? get effectiveExcludeInstanceId =>
      (excludeInstanceId != null && excludeInstanceId!.isNotEmpty)
          ? excludeInstanceId
          : excludeMonitor?.instanceId;

  bool get isDisposed => _disposed;
  bool get hasConnectedBefore => _hasConnectedBefore;
  String? get pendingListAuthToken => _pendingListAuthToken;
  RelayConnectionStatus get status => _status;

  bool get isConnected;
  bool get hasActiveTransport;

  void startConnect();
  void sendRaw(String encoded);
  void closeTransport();

  @protected
  void setStatus(RelayConnectionStatus next) {
    if (_status == next) return;
    _status = next;
    onStatusChanged?.call(next);
  }

  void connect() {
    if (_disposed) return;
    if (!_observerAttached) {
      try {
        WidgetsBinding.instance.addObserver(this);
        _observerAttached = true;
      } catch (_) {}
    }
    if (hasActiveTransport) return;
    startConnect();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_disposed && !isConnected) {
      _reconnectTimer?.cancel();
      startConnect();
    }
  }

  void refreshRegistration() {
    if (!isInspector && isConnected && monitorService != null) {
      sendJson(RemoteRelayProtocol.buildRegisterPayload(monitorService!));
    }
  }

  void requestInstances({String? authToken}) {
    if (!isInspector) return;
    if (!isConnected) {
      _hasPendingList = true;
      _pendingListAuthToken = authToken;
      connect();
      return;
    }
    sendJson({'type': 'list', 'authToken': authToken});
  }

  void startInstance(
    String targetInstanceId, {
    String? authToken,
    int intervalSec = 3,
  }) {
    if (!isInspector) return;
    sendJson({
      'type': 'start_target',
      'targetInstanceId': targetInstanceId,
      'intervalSec': intervalSec,
      'authToken': authToken,
    });
  }

  void stopInstance(String targetInstanceId, {String? authToken}) {
    if (!isInspector) return;
    sendJson({
      'type': 'stop_target',
      'targetInstanceId': targetInstanceId,
      'authToken': authToken,
    });
  }

  @protected
  void markConnecting() {
    setStatus(
      _hasConnectedBefore
          ? RelayConnectionStatus.reconnecting
          : RelayConnectionStatus.connecting,
    );
  }

  @protected
  void onTransportConnected({required bool sendAppRelayKeyFrame}) {
    if (_disposed) return;
    _hasConnectedBefore = true;
    setStatus(RelayConnectionStatus.connected);

    final authPayload = RemoteRelayProtocol.buildAuthPayload(
      relayKey: (!isInspector && sendAppRelayKeyFrame) ? relayKey : null,
      authToken: isInspector ? (authToken ?? _pendingListAuthToken) : null,
    );
    if (authPayload != null) {
      sendJson(authPayload);
    }

    if (!isInspector && monitorService != null) {
      sendJson(RemoteRelayProtocol.buildRegisterPayload(monitorService!));
      _flushPendingChunks();
    } else if (isInspector && _hasPendingList) {
      _hasPendingList = false;
      sendJson({'type': 'list', 'authToken': _pendingListAuthToken});
    }
  }

  @protected
  void handleIncomingRaw(dynamic raw) {
    if (_disposed) return;
    RemoteRelayProtocol.handleMessage(
      raw: raw,
      monitor: monitorService,
      isInspector: isInspector,
      excludeInstanceId: effectiveExcludeInstanceId,
      sendJson: sendJson,
      onInstancesUpdated: onInstancesUpdated,
      onTypedInstancesUpdated: onTypedInstancesUpdated,
      onChunkReceived: onChunkReceived,
    );
  }

  @protected
  void sendJson(Map<String, dynamic> payload) {
    if (!isConnected) {
      if (payload['type'] == 'chunk') {
        RemoteRelayProtocol.enqueueChunk(_pendingChunks, payload);
      }
      return;
    }
    try {
      sendRaw(jsonEncode(payload));
    } catch (_) {
      if (payload['type'] == 'chunk') {
        RemoteRelayProtocol.enqueueChunk(_pendingChunks, payload);
      }
    }
  }

  void _flushPendingChunks() {
    if (_pendingChunks.isEmpty) return;
    final items = List<Map<String, dynamic>>.from(_pendingChunks);
    _pendingChunks.clear();
    for (final item in items) {
      sendJson(item);
    }
  }

  @protected
  void scheduleReconnect() {
    if (_disposed) return;
    setStatus(
      _hasConnectedBefore
          ? RelayConnectionStatus.reconnecting
          : RelayConnectionStatus.disconnected,
    );
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(reconnectDelay, startConnect);
  }

  void dispose() {
    _disposed = true;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _pendingChunks.clear();
    if (_observerAttached) {
      try {
        WidgetsBinding.instance.removeObserver(this);
      } catch (_) {}
      _observerAttached = false;
    }
    closeTransport();
    setStatus(RelayConnectionStatus.disconnected);
  }
}
