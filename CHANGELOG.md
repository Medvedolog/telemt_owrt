# Changelog / История изменений

Формат версии пакета / package version: `X.Y.Z-rN`, где `X.Y.Z` — версия upstream Telemt, `rN` — ревизия упаковки.
`X.Y.Z-rN`: `X.Y.Z` is the upstream Telemt version, `rN` is the packaging revision.

## 3.5.18-r2 — TEST BUILD

- HAProxy на общем TCP/443 для FakeTLS и WEB с разными SNI. Перед включением сохраните UCI и haproxy.cfg. Используйте Core и LuCI r2 вместе.
- Optional shared TCP/443 with PROXY v1/v2, local HTTPS routes, preview and diagnostics. External stays the default. Keep backups before enabling management.

## 3.5.18-r1 — TEST BUILD

- Upstream 3.5.18, обновлён генератор TOML. Некорректный префикс MSS останавливает применение настроек и сохраняет действующий TOML.
- Optional server.client_mss_prefix. Existing configurations retain their defaults. Check HAProxy, Direct ↔ SOCKS5, WEB and user quotas on the router.

## 3.5.17-r1 — TEST BUILD

- Telemt [3.5.17 Mauerfall](https://github.com/telemt/telemt/releases/tag/3.5.17). Control API reports saved and published settings via GET /v1/config/state.
- Сохранены исправления r2–r5 для WAN, слушателей, перезагрузки конфигурации и каскадов. UCI остаётся источником настроек. При выключенном Enable All Cascades используется Direct.
- Перед обновлением сохраните /etc/config/telemt и проверьте переключатель каскадов. Для теста на роутере проверьте Direct ↔ SOCKS5, квоты и работу WEB. Control API оставьте на loopback.
- OpenWrt 24.10 IPK / 25.12 APK. Test build, not stable.

## 3.5.16-r5 — TEST BUILD

- Исправлено [#54](https://github.com/Medvedolog/luci-app-telemt/issues/54). При изменении исходящих прокси, их веса, переходе Direct ↔ SOCKS5 и смене публичного порта Telemt перезапускается. Спасибо geser2008 за диагностику и проверку на AX6000.
- **Перед обновлением проверьте Enable All Cascades.** Если переключатель выключен, трафик теперь идёт напрямую. Список прокси сохраняется. При отсутствии опции сохраняется поведение r4.
- Пользователи и квоты применяются без перезапуска. Для проверки используйте [LuCI 3.5.16-r5](https://github.com/Medvedolog/luci-app-telemt/releases/tag/telemt-3.5.16-r5) и Control API. Изменений в Diagnostics нет.
- Test build. Changes to effective upstreams and the public endpoint require a restart. Disabling the master switch selects Direct. Check this setting before upgrading. User quotas remain hot-reloadable.

## 3.5.16-r4 — TEST BUILD (Medvedolog/luci-app-telemt#46)

- Core для LuCI 3.5.16-r3. Генератор сохраняет рабочий TOML до сравнения, в том числе при /var → /tmp. Спасибо Диме за воспроизведение и проверку на AX6000.
- Повторное применение настроек и добавление пользователя не требуют перезапуска. Изменение управляемого правила WAN по-прежнему вызывает restart Telemt.
- Тест с настоящим генератором проверяет обе позиции WAN, добавление и удаление пользователя и отказ генерации. Бинарник, UCI, LuCI и правила firewall не менялись.

## 3.5.16-r3 — TEST BUILD (#42, #43, #44, #45)

- Совместная стендовая сборка Core и LuCI. Бинарник Telemt 3.5.16 не менялся.
- Диагностика TCP с общим пределом ожидания, системным маршрутом и выбором WAN. TCP не подтверждает прямой доступ или MTProto.
- Адреса IPv4/IPv6 и входящий PROXY Protocol задаются по семействам. Доверенные источники обязательны. WEB и исходящий mask_proxy_protocol независимы.
- При переходе с отсутствующим auto_fw автоматическое правило WAN исчезнет. Явные значения сохраняются. При прослушивании только loopback правило не создаётся.

## 3.5.16-r2 — TEST BUILD / стенд (#44)

- Установите вместе telemt и luci-app-telemt r2. Ядро Telemt 3.5.16 без изменений.
- Если в UCI отсутствовал telemt.general.auto_fw, при обновлении исчезнет автоматическое разрешение WAN. Явные 0 и 1 сохраняются. Для открытия включите Auto-open Port (Magic) и примените настройки.
- При изменении правила возможен краткий перезапуск Telemt. Пользовательские правила остаются в силе и могут по-прежнему разрешать доступ.
- Missing auto_fw now disables the managed WAN rule on upgrade. Explicit 0/1 values are preserved. Applying a change may restart Telemt. Independent firewall rules remain effective.

## 3.5.8-r2 — 2026-09-29

**RU**
- Нейтральное техническое описание пакета (требование приёма в сообщественный feed). Содержимое пакета не менялось относительно 3.5.8-r1.

**EN**
- Neutral, technical package description (required for community-feed intake). Payload unchanged from 3.5.8-r1.

## 3.5.8-r1 — 2026-09-29

**RU**
- Telemt **3.5.8** (Rust MSRV 1.88 проверяется по `Cargo.toml` upstream).
- **WEB Proxy** (`transport = "web"`, carrier `https` / `https-lanes` / `websocket` / `websocket-lanes`, режим `auto`, vhosts и профили с общими пользователями, managed HAProxy/NGINX). По умолчанию выключен (`web.enabled=0`): поведение Classic/DD/FakeTLS не меняется.
- `init.d`: проверка версии бинарника — WEB не генерируется для известного бинарника старше 3.5.6.
- **`[web.debug]`**: `sideband` и `capture_lifecycle` (диагностика WEB Bridge через аутентифицированный same-origin HTTPS sideband), всё выключено по умолчанию; секция пишется только для бинарника ≥ 3.5.8. UCI: `web.debug_enabled`, `web.debug_sideband`, `web.debug_capture_lifecycle`.
- `direct_relay_buffer_budget_max_mib` (лимит буфера direct-relay, 0 = Auto).
- Пакеты собираются через **owfeed**: IPK (OpenWrt 24.10) и APKv3 (25.12) для `aarch64_generic`, `aarch64_cortex-a53`, `x86_64`; проверка установки на реальном OpenWrt (`owlab`); подписанный релиз с `manifest.txt`. nFPM больше не используется. См. [RELEASING.md](RELEASING.md).
- Реальные maintainer-скрипты: `postinst` (миграция портов и UCI-секций WEB без перезаписи значений оператора, включение и перезапуск сервиса), `prerm`, `postrm`.
- Лицензии: обвязка — MIT; бинарник — TELEMT License 3.3. Текст лицензии upstream и `NOTICE` ставятся в `/usr/share/licenses/telemt/`.
- В релизы больше не публикуются сырые бинарники и копия release notes upstream: только подписанные пакеты, `manifest.txt` и подписи.

**Перед обновлением**
- Старые конфиги без `base_path` продолжают работать. Поддержка `base_path` для WEB vhost в этой версии обвязки ещё не добавлена.
- Изменения `server.max_connections`, `server.conntrack_control`, `general.direct_relay_buffer_budget_max_bytes` в самом Telemt применяются только после рестарта процесса.
- Не удаляйте `*.lock` рядом с управляемыми Telemt файлами, конфиги и includes на Unix должны быть обычными файлами (без symlink/hard-link).

**EN**
- Telemt **3.5.8** (Rust MSRV 1.88 is checked against the upstream `Cargo.toml`).
- **WEB Proxy** (`transport = "web"`, carriers `https` / `https-lanes` / `websocket` / `websocket-lanes`, `auto` policy, vhosts and profiles with shared users, managed HAProxy/NGINX). Off by default (`web.enabled=0`): Classic/DD/FakeTLS behaviour is unchanged.
- `init.d` checks the binary version: WEB is not generated for a known binary older than 3.5.6.
- **`[web.debug]`**: `sideband` and `capture_lifecycle` (WEB Bridge diagnostics over an authenticated same-origin HTTPS sideband), all off by default; the section is written only for binaries >= 3.5.8. UCI: `web.debug_enabled`, `web.debug_sideband`, `web.debug_capture_lifecycle`.
- `direct_relay_buffer_budget_max_mib` (direct-relay buffer ceiling, 0 = Auto).
- Packages are built with **owfeed**: IPK (OpenWrt 24.10) and APKv3 (25.12) for `aarch64_generic`, `aarch64_cortex-a53`, `x86_64`; install verified on real OpenWrt (`owlab`); signed release with `manifest.txt`. nFPM is no longer used. See [RELEASING.md](RELEASING.md).
- Real maintainer scripts: `postinst` (port and WEB UCI migration that never overwrites operator values, service enable and restart), `prerm`, `postrm`.
- Licences: the integration is MIT; the binary is under the TELEMT License 3.3. The upstream licence text and a `NOTICE` are installed in `/usr/share/licenses/telemt/`.
- Releases no longer carry raw binaries or a copy of the upstream release notes: only signed packages, `manifest.txt` and signatures.

**Before upgrading**
- Older configs without `base_path` keep working. `base_path` support for WEB vhosts is not part of this packaging release yet.
- Changes to Telemt's own `server.max_connections`, `server.conntrack_control` and `general.direct_relay_buffer_budget_max_bytes` apply only after a process restart.
- Do not delete `*.lock` files next to Telemt-managed files; on Unix, configs and includes must be regular files (no symlinks or hard links).
