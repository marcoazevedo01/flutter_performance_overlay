import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Configuração visual e funcional do overlay de desempenho.
class PerformanceOverlayConfig {
  /// Se o overlay e a coleta de métricas estão ativos.
  final bool enabled;

  /// Exibir indicador de FPS instantâneo e médio.
  final bool showFps;

  /// Exibir tempos de execução da UI Thread e GPU/Raster Thread.
  final bool showUiRasterTiming;

  /// Exibir taxa de quadros perdidos (Jank %).
  final bool showJankRate;

  /// Exibir consumo de memória RAM RSS.
  final bool showMemory;

  /// Exibir taxa de variação de memória RAM (Delta RAM).
  final bool showDeltaMemory;

  /// Exibir variação de memória RAM acumulada na rota ativa.
  final bool showRouteDeltaMemory;

  /// Exibir pico máximo de memória atingido na sessão.
  final bool showPeakMemory;

  /// Exibir indicador de atraso no Event Loop do Dart / UI Freeze.
  final bool showEventLoopLag;

  /// Exibir a rota/tela atual ativa na navegação.
  final bool showCurrentRoute;

  /// Exibir a contagem total de rebuilds rastreados.
  final bool showRebuildCount;

  /// Restringir o posicionamento do overlay para respeitar a SafeArea (evita entalhes/status bar).
  final bool keepWithinSafeArea;

  /// Habilita o mini-servidor HTTP local (DevBridge) para integração com agentes de IA (MCP) e inspeção.
  final bool enableDevBridge;

  /// Porta do servidor local DevBridge (padrão: 8765).
  final int devBridgePort;

  /// Posição inicial do overlay na tela.
  final Offset initialPosition;

  /// Se o overlay deve iniciar no modo expandido ou compacto.
  final bool startExpanded;

  /// Limite de FPS considerado excelente (verde). Padrão: 55.0.
  final double goodFpsThreshold;

  /// Limite de FPS considerado aceitável antes de alertar (laranja). Padrão: 30.0.
  final double warningFpsThreshold;

  /// Cor para FPS acima de [goodFpsThreshold].
  final Color goodFpsColor;

  /// Cor para FPS entre [warningFpsThreshold] e [goodFpsThreshold].
  final Color warningFpsColor;

  /// Cor para FPS abaixo de [warningFpsThreshold].
  final Color badFpsColor;

  /// Cor de fundo do painel do overlay.
  final Color backgroundColor;

  /// Tamanho da fonte dos textos de métricas.
  final double fontSize;

  /// Nome da aplicação hospedeira para identificação no monitoramento remoto.
  final String? appName;

  /// Identificador único opcional da instância para o monitoramento remoto.
  final String? instanceId;

  /// Nome opcional do usuário ativo.
  final String? userName;

  /// Nome opcional do dispositivo.
  final String? deviceName;

  /// Versão opcional do aplicativo hospedeiro.
  final String? appVersion;

  /// URL WebSocket opcional do relay remoto privado.
  final String? remoteRelayUrl;

  /// Chave de autenticação opcional para o relay remoto privado.
  final String? remoteRelayKey;

  /// Se deve redigir tokens, chaves e senhas em logs e erros capturados.
  final bool sanitizeLogs;

  const PerformanceOverlayConfig({
    this.enabled = true,
    this.showFps = true,
    this.showUiRasterTiming = true,
    this.showJankRate = true,
    this.showMemory = true,
    this.showDeltaMemory = true,
    this.showRouteDeltaMemory = true,
    this.showPeakMemory = true,
    this.showEventLoopLag = true,
    this.showCurrentRoute = true,
    this.showRebuildCount = true,
    this.keepWithinSafeArea = true,
    this.enableDevBridge = kDebugMode,
    this.devBridgePort = 8765,
    this.initialPosition = const Offset(16, 50),
    this.startExpanded = false,
    this.goodFpsThreshold = 55.0,
    this.warningFpsThreshold = 30.0,
    this.goodFpsColor = const Color(0xFF4CAF50),
    this.warningFpsColor = const Color(0xFFFF9800),
    this.badFpsColor = const Color(0xFFF44336),
    this.backgroundColor = const Color(0xDD1E1E1E),
    this.fontSize = 11.0,
    this.appName,
    this.instanceId,
    this.userName,
    this.deviceName,
    this.appVersion,
    this.remoteRelayUrl,
    this.remoteRelayKey,
    this.sanitizeLogs = true,
  });

  /// Preset opinionado para monitoramento remoto seguro (overlay visual apenas em
  /// debug/profile, modo headless em release, sanitização ativa e conexão opcional pós-login).
  factory PerformanceOverlayConfig.remote({
    required String appName,
    String? instanceId,
    String? userName,
    String? deviceName,
    String? appVersion,
    required String? relayUrl,
    required String? relayKey,
    bool connectRelay = true,
    bool enabled = kDebugMode || kProfileMode,
    bool enableDevBridge = kDebugMode,
    bool sanitizeLogs = true,
    bool startExpanded = false,
  }) {
    final canConnect = connectRelay &&
        relayUrl != null &&
        relayUrl.isNotEmpty &&
        relayKey != null &&
        relayKey.isNotEmpty;
    return PerformanceOverlayConfig(
      enabled: enabled,
      enableDevBridge: enableDevBridge,
      startExpanded: startExpanded,
      appName: appName,
      instanceId: instanceId,
      userName: userName,
      deviceName: deviceName,
      appVersion: appVersion,
      remoteRelayUrl: canConnect ? relayUrl : null,
      remoteRelayKey: canConnect ? relayKey : null,
      sanitizeLogs: sanitizeLogs,
    );
  }

  PerformanceOverlayConfig copyWith({
    bool? enabled,
    bool? showFps,
    bool? showUiRasterTiming,
    bool? showJankRate,
    bool? showMemory,
    bool? showDeltaMemory,
    bool? showRouteDeltaMemory,
    bool? showPeakMemory,
    bool? showEventLoopLag,
    bool? showCurrentRoute,
    bool? showRebuildCount,
    bool? keepWithinSafeArea,
    bool? enableDevBridge,
    int? devBridgePort,
    Offset? initialPosition,
    bool? startExpanded,
    double? goodFpsThreshold,
    double? warningFpsThreshold,
    Color? goodFpsColor,
    Color? warningFpsColor,
    Color? badFpsColor,
    Color? backgroundColor,
    double? fontSize,
    String? appName,
    String? instanceId,
    String? userName,
    String? deviceName,
    String? appVersion,
    String? remoteRelayUrl,
    String? remoteRelayKey,
    bool? sanitizeLogs,
  }) {
    return PerformanceOverlayConfig(
      enabled: enabled ?? this.enabled,
      showFps: showFps ?? this.showFps,
      showUiRasterTiming: showUiRasterTiming ?? this.showUiRasterTiming,
      showJankRate: showJankRate ?? this.showJankRate,
      showMemory: showMemory ?? this.showMemory,
      showDeltaMemory: showDeltaMemory ?? this.showDeltaMemory,
      showRouteDeltaMemory: showRouteDeltaMemory ?? this.showRouteDeltaMemory,
      showPeakMemory: showPeakMemory ?? this.showPeakMemory,
      showEventLoopLag: showEventLoopLag ?? this.showEventLoopLag,
      showCurrentRoute: showCurrentRoute ?? this.showCurrentRoute,
      showRebuildCount: showRebuildCount ?? this.showRebuildCount,
      keepWithinSafeArea: keepWithinSafeArea ?? this.keepWithinSafeArea,
      enableDevBridge: enableDevBridge ?? this.enableDevBridge,
      devBridgePort: devBridgePort ?? this.devBridgePort,
      initialPosition: initialPosition ?? this.initialPosition,
      startExpanded: startExpanded ?? this.startExpanded,
      goodFpsThreshold: goodFpsThreshold ?? this.goodFpsThreshold,
      warningFpsThreshold: warningFpsThreshold ?? this.warningFpsThreshold,
      goodFpsColor: goodFpsColor ?? this.goodFpsColor,
      warningFpsColor: warningFpsColor ?? this.warningFpsColor,
      badFpsColor: badFpsColor ?? this.badFpsColor,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      fontSize: fontSize ?? this.fontSize,
      appName: appName ?? this.appName,
      instanceId: instanceId ?? this.instanceId,
      userName: userName ?? this.userName,
      deviceName: deviceName ?? this.deviceName,
      appVersion: appVersion ?? this.appVersion,
      remoteRelayUrl: remoteRelayUrl ?? this.remoteRelayUrl,
      remoteRelayKey: remoteRelayKey ?? this.remoteRelayKey,
      sanitizeLogs: sanitizeLogs ?? this.sanitizeLogs,
    );
  }
}
