# Contrato Padrão de Integração (`flutter_performance_overlay`)

Guia objetivo para manter todas as aplicações clientes e painéis inspetores no mesmo padrão seguro e previsível.

---

## 1. App Cliente (Monitoramento Remoto + Overlay em Dev)

1. Gere o `instanceId` uma única vez por sessão usando `PerformanceMonitorService.generateInstanceId(prefix: 'meuapp')`.
2. Registre `PerformanceRouteObserver()` no `navigatorObservers` do `MaterialApp` / `Modular`.
3. No `builder` raiz do `MaterialApp`, **não** envolva o `PerformanceOverlayWidget` com `if (kDebugMode || kProfileMode)` — use o preset `PerformanceOverlayConfig.remote(...)`, que já oculta o badge visual em `--release` mantendo o relay *headless* ativo.
4. Use `connectRelay: isLoggedIn` para conectar somente após o login e desconectar automaticamente no logout (limpando `userName`).

```dart
final instanceId = PerformanceMonitorService.generateInstanceId(prefix: 'meuapp');

// No builder do MaterialApp / MaterialApp.router:
const perfRelayKey = String.fromEnvironment('PERF_RELAY_KEY');
const isProd = bool.fromEnvironment('PRODUCAO');
final user = sessionUser.value;

return PerformanceOverlayWidget(
  config: PerformanceOverlayConfig.remote(
    appName: 'MeuApp',
    instanceId: instanceId,
    userName: user?.nome ?? user?.email,
    relayUrl: isProd
        ? 'wss://socket.exemplo.com/perf-ws'
        : 'wss://hom.socket.exemplo.com/perf-ws',
    relayKey: perfRelayKey,
    connectRelay: user != null,
  ),
  child: child!,
);
```

### Garantias automáticas do preset `.remote`
* `enabled: kDebugMode || kProfileMode` (sem overlay visual para o usuário final em `--release`).
* `enableDevBridge: kDebugMode` (servidor HTTP local nunca sobe em produção).
* `sanitizeLogs: true` (redige `Bearer`, `Authorization`, `Cookie`, `Set-Cookie`, tokens, `jwt`, `session_id`, `signature`, senhas, chaves PEM e query strings sensíveis em rotas).
* Se `connectRelay == false` ou `relayUrl`/`relayKey` estiverem vazios, `remoteRelayUrl` e `remoteRelayKey` viram `null` automaticamente.
* Em `--release`, URLs `ws://` fora de loopback (`localhost` / `127.0.0.1` / `::1`) são rejeitadas automaticamente.

---

## 2. App Painel Inspetor (`isInspector: true`)

Use `onTypedInstancesUpdated` (`List<RemoteInstanceInfo>`) e `excludeInstanceId` (ou `excludeMonitor`) para nunca listar a própria instância do painel:

```dart
final relay = PerformanceRemoteRelay(
  relayUrl: 'wss://socket.exemplo.com/perf-ws',
  isInspector: true,
  authToken: jwtSuporte,
  excludeInstanceId: instanceId, // ou excludeMonitor: meuMonitorService
  onTypedInstancesUpdated: (List<RemoteInstanceInfo> instances) {
    atualizarLista(instances);
  },
  onChunkReceived: (Map<String, dynamic> chunk) {
    processarTelemetria(chunk);
  },
)..connect();
```

---

## 3. Checklist de CI / Deploy

* [ ] Injetar `--dart-define=PERF_RELAY_KEY=...` no build (via `svm env` com `monitor_remoto: true` ou variável no `build_spec.yaml`).
* [ ] Garantir `--dart-define=PRODUCAO=true` apenas em produção e `false` em homologação.
* [ ] Usar sempre `wss://` em ambientes publicados (navegadores bloqueiam `ws://` em páginas `https://` e a lib bloqueia `ws://` remoto em `--release`).
* [ ] Ao atualizar a lib no repositório Git, rodar `fvm flutter pub upgrade flutter_performance_overlay` e commitar o `pubspec.lock` atualizado antes do deploy.
