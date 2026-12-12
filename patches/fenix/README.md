# Fenix patches

These patches are applied **after** `fenix/apply.sh` has installed the new Matreshka files
(the overlay contains only files that do not exist upstream). The series is ordered and applied
by `scripts/apply-fenix-patches.sh`, which is called from `scripts/apply.sh`.

| Patch | Purpose |
| --- | --- |
| `0000-matreshka-fenix-integration.patch` | Apply Matreshka changes to existing Fenix files: app identity, removal of Mozilla's `sharedUserId`, strings, launcher icons, settings entry, trust bridge, warning shield and storage middleware. |
| `0001-remove-third-party-telemetry.patch` | Remove Sentry, Adjust and Firebase Messaging from the release APK and from startup paths. |
| `0002-disable-glean-telemetry.patch` | Disable Glean upload (collection stays local) and remove Glean metrics/crash services from startup. |

## Leanplum and Crashlytics

Fenix 162.0 no longer contains Leanplum or Crashlytics. There is no Gradle dependency,
Kotlin/Java class or startup hook for either SDK in this tree. Patch 0001 removes the actual
third-party SDKs that are still present:

- **Sentry** — third-party crash upload (`lib-crash-sentry`, `sentry-android-core`).
- **Adjust** — third-party marketing attribution (`adjust-android`).
- **Firebase Messaging** — Google push/initialization SDK (`lib-push-firebase`); push was
  already inert because no Firebase project is configured, but the provider and dependencies
  are now gone.

Mozilla Socorro (`lib-crash`) remains as the in-app crash-reporting path. Nimbus/Remote
Settings remains for experiments and Remote Settings.

## Glean

Patch 0002:

- initializes Glean with `uploadEnabled = false`;
- installs `MatreshkaGleanUploader`, a `PingUploader` that drops every ping before any network
  request, including deletion-request pings;
- stops registering Fenix custom pings;
- removes `GleanMetricsService`, `GleanUsageReportingMetricsService` and
  `GleanCrashReporterService` from Fenix startup;
- removes `InstallationMetricsService` from Fenix startup so the Glean `installation` ping is
  never enqueued (the class remains in the tree but is unused);
- removes the onboarding opt-out ping; and
- sets `BuildConfig.TELEMETRY=false` and the `isTelemetryEnabled` default to `false`.

This covers Fenix Kotlin Glean and the native crash-ping path. Firefox Telemetry/FOG on
Android is separate and is already off or has no uploader in this build.

## Maintenance

Generate patches against the tree **after** the new Matreshka files are installed. When
rebasing onto a new Firefox snapshot, run `scripts/apply.sh` on a pristine tree and rebase the
three patches in order, starting with `0000-matreshka-fenix-integration.patch`. Put changes to
existing Mozilla files in `0000`, not in `fenix/files/`: the overlay must stay limited to files
that do not exist upstream, so an upstream change can never be silently reverted.
