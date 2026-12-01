# Flutter Performance Overlay

Um monitor de desempenho leve, desacoplado, arrastável e expansível para aplicações Flutter com suporte nativo a **Agentes de IA via Model Context Protocol (MCP)**.

[![License](https://img.shields.io/badge/license-BSD_3--Clause-blue.svg)](LICENSE)
[![Flutter](https://img.shields.io/badge/Flutter-3.10+-02569B?logo=flutter)](https://flutter.dev)

---

## 🚀 Funcionalidades

- **FPS Instantâneo e Médio**: Monitoramento da taxa de quadros em tempo real com alertas visuais coloridos.
- **UI Build Time vs Raster / GPU Time**: Identificação rápida de gargalos na thread do Dart vs desenho na GPU.
- **Jank Rate & Worst Frame**: Contagem e percentual de frames perdidos (> 16.6ms) e duração do pior frame recente.
- **Memória RAM Multiplataforma (Nativo & Web)**: Uso de memória RSS no SO e heap JS na Web (Chromium via JS Interop com suavização EMA), taxa de alocação ($\Delta\text{RAM}$ em `MB/s`), zona morta anti-ruído de GC e pico da sessão.
- **Delta de Memória da Sessão ($\Delta\text{Sessão}$ / `sessionDeltaMemoryMb`)**: Baseline persistente do processo (por `pid` em IO e `window.__fpoBaselineMemoryMb` na Web) que sobrevive ao *Hot Restart*, exibindo o badge `ΔSessão` no painel expandido e emitindo alerta automático em `PerformanceDiagnostics` quando o acúmulo ultrapassa `30MB` (`> 100MB` crítico).
- **Rastreamento de Memória por Rota ($\Delta\text{Rota}$)**: Medição de acúmulo contínuo de memória na tela ativa para detecção imediata de vazamentos (*memory leaks*).
- **Tempo de Montagem de Rota (Time-to-Mount)**: Medição em milissegundos (`routeMountDurationMs`) do tempo gasto entre a navegação e a montagem da nova tela.
- **Histórico Circular de Rotas (`routeHistory`)**: Retenção das últimas 10 telas com *Time-to-Mount*, variação de memória e pior frame ocorrido.
- **Event Loop Lag Detector**: Detecção de congelamentos síncronos da thread principal do Dart (UI Freeze).
- **Cliente HTTP e Latência de Rede**: Utilitário `PerformanceHttpClient` e helper `PerformanceNetworkTracker.track()` para auditar requisições automaticamente.
- **Rastreamento de Rota Ativa**: Integração com `PerformanceRouteObserver` para monitorar a tela ativa.
- **Contador de Rebuilds**: Auditoria de reconstruções de widgets com `<TrackRebuild id="..." />`.
- **Clamping de Tela**: O overlay é arrastável e nunca ultrapassa as margens visíveis da tela (`SafeArea`).
- **Ponte Web & Automação com Agentes**: Exportação para `window.__flutterPerformanceMetrics` e ativador de acessibilidade CanvasKit `window.__enableFlutterSemantics()`.
- **Dart VM Service Extensions (`ext.flutter_performance.*`)**: Registro nativo de métodos RPC na VM Dart para integração direta com Dart Tooling Daemon (DTD), Flutter DevTools e Dart MCP Server sem abrir portas de rede locais.
- **Streaming Remoto Contínuo (Headless)**: Ativação e desativação sob demanda (`startStreaming` / `stopStreaming`) para capturar métricas, diagnósticos, `debugPrint` e exceções não tratadas em tempo real sem exibir o overlay visual ao usuário.
- **Relay Remoto WebSocket (`PerformanceRemoteRelay`)**: Cliente nativo (IO e Web) com modo passivo *headless* e modo inspetor (`isInspector: true`), autenticação por header/frame, `instanceId` customizável, filtro `excludeInstanceId` para ocultar a própria instância, conexão dinâmica pós-login/logout (`configureRemoteRelay`) e sanitização automática de tokens e senhas (`sanitizeLogs: true`).
- **Integração com Agentes de IA (MCP)**: Expõe tanto extensões nativas da VM quanto mini-servidor local HTTP para que assistentes (Antigravity, Cursor, Claude) inspecionem e diagnostiquem o app em tempo real.

---

## 📦 Instalação

Adicione ao `pubspec.yaml` do seu app:

```yaml
dependencies:
  flutter_performance_overlay:
    git:
      url: https://github.com/marcoazevedo01/flutter_performance_overlay.git
      ref: main
```

Execute no terminal:
```bash
flutter pub get
```

---

## 💡 Como Usar no Flutter

### 1. Injetando o Overlay no `MaterialApp`

```dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_performance_overlay/flutter_performance_overlay.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Meu App',
      navigatorObservers: [
        PerformanceRouteObserver(), // Captura a rota atual automaticamente
      ],
      builder: (context, child) {
        // Ativa apenas em modo Debug ou Profile
        if (kDebugMode || kProfileMode) {
          return PerformanceOverlayWidget(
            config: const PerformanceOverlayConfig(
              startExpanded: false,
            ),
            child: child!,
          );
        }
        return child!;
      },
      home: const MyHomePage(),
    );
  }
}
```

### 2. Rastreando Rebuilds de Componentes Críticos

Envolva qualquer widget que você queira auditar com `TrackRebuild`:

```dart
TrackRebuild(
  id: 'MeuCardDePedido',
  child: MeuWidgetPesado(),
)
```

### 3. Streaming Remoto Contínuo (Headless + Logs/Erros)

Para capturar métricas, diagnósticos, `debugPrint` e exceções de um usuário em produção sob demanda (acionado por Push, WebSocket ou Feature Flag) sem exibir o overlay na tela:

```dart
final monitorService = PerformanceMonitorService(enableDevBridge: false);

// 1. Ativar remotamente em tempo real
monitorService.startStreaming(
  interval: const Duration(seconds: 5),
  captureLogs: true,
  captureErrors: true,
  onChunk: (Map<String, dynamic> chunk) {
    // Contém: timestamp, currentMetrics, samples, diagnostics, rebuilds, logs, errors
    minhaApi.enviarTelemetria(chunk);
  },
);

// 2. Desativar remotamente quando desejar (restaura debugPrint/handlers originais)
final finalChunk = monitorService.stopStreaming();
minhaApi.enviarTelemetria(finalChunk);
```

### 4. Relay Remoto Seguro, Conexão Pós-Login & Sanitização de Logs

Para conectar o app a um relay WebSocket privado (`/perf-ws`) sem expor chaves na URL, mantendo o overlay visual oculto em `--release` (modo *headless*) e redigindo automaticamente tokens/senhas nos logs (`sanitizeLogs: true` por padrão):

```dart
const perfRelayKey = String.fromEnvironment('PERF_RELAY_KEY');
final isLoggedIn = usuarioAtual != null;

PerformanceOverlayWidget(
  config: PerformanceOverlayConfig(
    enabled: kDebugMode || kProfileMode, // Oculta badge visual em release, mantendo relay ativo
    enableDevBridge: kDebugMode, // Restrito a localhost/127.0.0.1
    sanitizeLogs: true, // Redige Bearer, Authorization, tokens, senhas, secret, apiKey e x-perf-key
    appName: 'MeuApp',
    instanceId: meuInstanceIdSessao,
    userName: usuarioAtual?.nome,
    // Conecta somente após o login e desconecta automaticamente ao voltar para null no logout
    remoteRelayUrl: (isLoggedIn && perfRelayKey.isNotEmpty)
        ? 'wss://socket.exemplo.com/perf-ws'
        : null,
    remoteRelayKey: (isLoggedIn && perfRelayKey.isNotEmpty) ? perfRelayKey : null,
  ),
  child: child!,
);
```

No painel inspetor (ex.: dashboard de suporte), use `isInspector: true` e `excludeInstanceId` para listar e capturar outras sessões sem exibir a própria instância do painel:

```dart
final relay = PerformanceRemoteRelay(
  relayUrl: 'wss://socket.exemplo.com/perf-ws',
  isInspector: true,
  authToken: jwtSuporte,
  excludeInstanceId: meuInstanceIdSessao,
  onInstancesUpdated: (instances) => atualizarLista(instances),
  onChunkReceived: (chunk) => processarTelemetria(chunk),
)..connect();
```

> Na Web ou em modo inspetor, a autenticação é enviada no primeiro frame (`{"type": "auth", ...}`), nunca em query string (`?key=`). Em `PerformanceMonitorService`, também é possível reconfigurar ou encerrar a conexão programaticamente via `configureRemoteRelay(relayUrl: ..., relayKey: ...)`.

---

## 🤖 Conectando com Agentes de IA via MCP (Model Context Protocol)

A biblioteca oferece duas formas complementares de integração com ferramentas de desenvolvimento e Agentes de IA:

### 1. Conexão Nativa via Dart VM Service (Recomendada)

Ao iniciar o app com a biblioteca em modo debug/profile, ela registra automaticamente métodos RPC nativos no **Dart VM Service**:

| Método RPC | Descrição |
| :--- | :--- |
| `ext.flutter_performance.getMetrics` | Snapshot em tempo real com FPS, tempos de UI/Raster, RAM RSS/Heap, rota e rebuilds. |
| `ext.flutter_performance.getHistory` | Histórico sequencial de medições para análise de tendências de desempenho. |
| `ext.flutter_performance.getRebuilds` | Contagem total e distribuição detalhada de rebuilds por widget. |
| `ext.flutter_performance.diagnose` | Auditoria em tempo real pelo algoritmo de diagnóstico com anomalias classificadas. |
| `ext.flutter_performance.reset` | Zera acumuladores de histórico e contadores de rebuilds. |

Esses métodos podem ser invocados diretamente pelo **Dart Tooling Daemon (DTD)**, extensões do Flutter DevTools ou por agentes conectados ao **`dart mcp-server`** sem necessidade de abrir portas TCP locais nem de configurar túneis `adb forward`.

---

### 2. Servidor MCP Standalone via Stdio (`perf_mcp_server.dart`)

Para clientes MCP de desktop (Claude Desktop, Cursor, Antigravity) que utilizam servidores stdio dedicados comunicando via HTTP local (porta 8765):

#### Passo A: Baixe o Servidor MCP na sua máquina:

* **Windows (PowerShell):**
  ```powershell
  New-Item -ItemType Directory -Force -Path "$env:LOCALAPPDATA\mcp"
  Invoke-WebRequest -Uri "https://raw.githubusercontent.com/marcoazevedo01/flutter_performance_overlay/main/bin/perf_mcp_server.dart" -OutFile "$env:LOCALAPPDATA\mcp\perf_mcp_server.dart"
  ```

* **Linux / macOS:**
  ```bash
  mkdir -p ~/.local/share/mcp
  curl -sSL https://raw.githubusercontent.com/marcoazevedo01/flutter_performance_overlay/main/bin/perf_mcp_server.dart -o ~/.local/share/mcp/perf_mcp_server.dart
  ```

#### Passo B: Adicione ao seu arquivo `mcp_config.json`:

```json
{
  "flutter-performance": {
    "command": "dart",
    "args": [
      "%LOCALAPPDATA%/mcp/perf_mcp_server.dart"
    ]
  }
}
```

#### 🧰 Ferramentas MCP Disponíveis no Servidor Standalone:

| Ferramenta MCP | O que ela faz |
| :--- | :--- |
| `get_live_metrics` | Retorna snapshot ao vivo (FPS, UI, GPU, RAM, Taxa ΔRAM, ΔRota, Rota e Rebuilds). |
| `audit_performance_issues` | Executa auditoria automática (FPS baixo, Jank, gargalos de UI/GPU, vazamento de memória por rota). |
| `get_rebuild_hotspots` | Retorna ranking dos widgets que mais sofreram rebuilds no app. |
| `analyze_performance_log_file` | Lê e analisa arquivos JSON de log exportados pelo app. |
| `reset_performance_metrics` | Zera os contadores para iniciar uma nova medição pontual. |

---

## 🌐 Telemetria Web e Automação com Agentes (Puppeteer / MCP)

No Flutter Web, restrições de sandbox do navegador impedem abertura de sockets TCP (`HttpServer.bind`). A biblioteca resolve isso automaticamente exportando o estado de telemetria para o objeto `window` via JS Interop:

### 1. Leitura Direta de Métricas no Browser
Qualquer script, agente de IA ou automação com Puppeteer/Playwright pode inspecionar o snapshot ativo:
```javascript
const metrics = JSON.parse(window.__flutterPerformanceMetrics);
console.log(`FPS: ${metrics.fps}, RAM: ${metrics.memoryMb}MB, Rota: ${metrics.currentRoute}`);
console.log(`Tempo de carga da rota: ${metrics.routeMountDurationMs}ms`);
console.log(`Histórico das últimas rotas:`, metrics.routeHistory);
console.log(`Diagnósticos e gargalos:`, metrics.issues);
```

### 2. Ativação de Semântica Web (CanvasKit / Skwasm)
No Flutter Web com CanvasKit, inputs e botões não existem no DOM HTML até que a árvore de acessibilidade seja ativada. A lib registra um helper global para desbloquear o DOM semântico instantaneamente:
```javascript
window.__enableFlutterSemantics();
```

### 3. Rastreamento Automático de Latência de Rede (HTTP)
Use o `PerformanceHttpClient` (wrapper de `http.BaseClient`) ou o helper estático `PerformanceNetworkTracker.track`:
```dart
// 1. Usando o cliente HTTP transparente:
final client = PerformanceHttpClient();
final response = await client.get(Uri.parse('https://api.meusite.com/dados'));

// 2. Ou medindo qualquer bloco assíncrono isolado:
final dados = await PerformanceNetworkTracker.track(() async {
  return await meuServico.buscarDados();
});
```

---

## 📄 Licença

Distribuído sob a licença [BSD 3-Clause](LICENSE).
