# Sistema Anti-Cheat — Nuestra Tierra Job Simulator

Carpeta `res://anticheat/` con protección multicapa integrada como autoload (`AntiCheat`).

## Módulos

- **`AntiCheatConfig.gd`**: Umbrales, intervalos de escaneo, prefijos de interfaces VPN y límites de recompensas.
- **`AntiCheatIntegrity.gd`**:
  - Bóveda XOR en memoria para `dinero`, `esmeraldas`, `experiencia` y `nivel` (detecta y revierte ediciones con Cheat Engine / GameGuardian).
  - Firma criptográfica `HMAC-SHA256` (`user://nt_integrity.sig`) para detectar manipulación manual de `user://datos_usuario.cfg`.
  - Detección de binarios root (`su`, `magisk`) y hooks en memoria (`frida`, `xposed`, `substrate`) en Android.
- **`AntiCheatNetworkAndAds.gd`**:
  - Detección de interfaces VPN/túnel activas (`tun`, `wg`, `utun`, `tailscale`, `warp`, etc.).
  - Detección de bloqueo DNS / sinkhole (`0.0.0.0` / `127.0.0.1`) y sondeo HTTPS comparativo (internet activo + servidores de Google Ads bloqueados).
  - Protección contra salto/replay de anuncios recompensados (duración mínima, cooldown y límite por hora).
- **`AntiCheatTimeAndPhysics.gd`**:
  - Detección de speedhack (`Engine.time_scale` y deriva entre reloj monótono y reloj del sistema).
  - Sincronización de hora UTC contra cabecera `Date` del servidor para evitar trucos de adelantar la fecha del teléfono en recompensas diarias.
  - Vigilancia de teletransporte/velocidad imposible en nodos registrados (`registrar_entidad_vigilada` / `autorizar_teletransporte`).
- **`AntiCheat.gd`**: Orquestador autoload con puntuación de sospecha y registro de eventos en `user://nt_anticheat.log`.
