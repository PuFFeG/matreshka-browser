Matreshka Browser 0.4.0 для ARM64.

**Коротко:** база обновлена до Firefox 162.0. Включены security-исправления 161.0, 161.0.1 и 162.0 — 225 CVE (121 high, 63 moderate, 41 low). Glean-телеметрия Mozilla отключена, сторонние Sentry и Adjust удалены. Браузер не отправляет статистику просмотра; crash-отчёт Mozilla — только по кнопке.

## Идентификация APK

- Package: `ru.matreshka.browser`
- Application label: `matreshka-browser`
- versionName: `0.4.0`
- versionCode: `2016201450`
- ABI: `arm64-v8a`
- Android: 8.0+ (`minSdk 26`)
- База: Firefox/Fenix `162.0` (BuildID `20261211152544`)

## Что изменилось

- База обновлена с `160.0.1` до `162.0`: пропущены 161.0 (24.11) и 161.0.1 (02.12), чтобы сразу встать на актуальную ветку.
- Security-фиксы: 110 CVE в 161.0, 1 в 161.0.1 (information disclosure в Toolkit) и 114 в 162.0 (MFSA 2026-131, 2026-139, 2026-136). Среди них privilege escalation и site isolation в CanvasWebGL, sandbox escape в XPCOM/Places/IPC/Storage, UAF в Layout, SVG, DOM и JavaScript-движке.
- Патчи телеметрии и trust-слоя ребейзнуты на новую базу.
- Удалены Sentry, Adjust и Firebase Messaging; загрузка Glean принудительно отключена, телеметрия по умолчанию выключена.
- Отключён запуск нового для 162.0 `InstallationMetricsService`, который отправлял Glean-пинг `installation` через WorkManager.
- `BuildConfig.TELEMETRY=false`; Glean-метрики, usage-reporting и crash-telemetry сервисы не запускаются.
- Trust-конфигурация обновлена: Sub CA 2022 заменён на Sub CA 2024 (действует до 19.07.2029), корневой сертификат прежний. 70 записей хостов, `updatedAt 2026-12-11`.
- Убрано предупреждение «Список Минцифры устарел» по возрасту списка: он обновляется только вместе с APK, поэтому таймер создавал шум. Остаётся контроль срока действия встроенного CA.

## Проверка

```sh
./scripts/verify-apk.sh matreshka-browser-0.4.0-arm64-v8a-release.apk
apksigner verify --print-certs matreshka-browser-0.4.0-arm64-v8a-release.apk
sha256sum -c SHA256SUMS
```

Сертификат: `CN=Matreshka, O=Matreshka, C=RU`
SHA-256 отпечаток сертификата подписи: `D697BD505F67DA0B36B46F15583CCD851FB0153BB1C15986F529B7B7209C655C`

Socorro crash reporting и Nimbus/Remote Settings Mozilla остаются.

Технические детали bundle и порядок его обновления: [docs/trust-bundle.md](https://github.com/PuFFeG/matreshka-browser/blob/main/docs/trust-bundle.md).
