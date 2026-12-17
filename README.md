# Prune

[![Version](https://img.shields.io/gitlab/v/release/HttpAnimations/prune-nas?label=version)](https://gitlab.com/HttpAnimations/prune-nas/-/releases)
[![Pipeline](https://gitlab.com/HttpAnimations/prune-nas/badges/main/pipeline.svg)](https://gitlab.com/HttpAnimations/prune-nas/-/pipelines)
[![Coverage](https://img.shields.io/badge/coverage-100%25-brightgreen)](https://gitlab.com/HttpAnimations/prune-nas/-/pipelines)
[![License](https://img.shields.io/badge/license-AGPL--3.0-blue)](LICENSE)

Prune is a local-first command deck for TrueNAS Community Edition 25.10 and newer. TrueNAS stays in charge of storage, snapshots, replication, apps and virtualization. Prune makes those parts easier to understand and operate.

The project is open source, does not need a Prune account, does not check a licence and does not use a cloud control plane.

![Dashboard](test/goldens/dashboard.png)

## What it does

- Shows system, pool, disk, share, app, VM, snapshot and replication state on one dashboard.
- Creates and manages folders, local share users and SMB shares.
- Browses files, uploads and downloads data, imports files and downloads URLs directly to the server.
- Creates snapshots, schedules retention and guides rollback.
- Runs and explains replication jobs.
- Installs and manages TrueNAS catalog apps.
- Starts, stops and edits virtual machines.
- Collects alerts, jobs, disk health and UPS state in one activity view.
- Checks GitLab Releases for Prune updates.
- Keeps advanced TrueNAS details available without forcing them into the simple flow.

## Install on TrueNAS

Prune is designed to run as a custom app on the same TrueNAS server. Use the compose file from the newest release:

```yaml
services:
  prune:
    image: ghcr.io/justacalico/prune-nas:latest
    restart: unless-stopped
    ports:
      - "8484:8484"
    volumes:
      - prune-data:/data
    environment:
      PRUNE_HOST: 0.0.0.0
      PRUNE_PORT: 8484
      PRUNE_DATA_DIR: /data

volumes:
  prune-data:
```

Open port 8484 on the server in a browser. The setup wizard asks for the TrueNAS administrator credentials once, creates a dedicated API key and keeps only that key. Manual API key entry remains available for recovery.

## Releases

Releases are published on GitLab and mirrored from the GitHub build system:

- Linux x86_64 and aarch64 server binaries in tar.gz and zip form
- OCI images for x86_64 and aarch64
- Flutter Web builds in tar.gz and zip form
- TrueNAS custom app compose YAML
- Source archives
- SHA256 checksums

Release downloads: https://gitlab.com/HttpAnimations/prune-nas/-/releases

Landing page: https://httpanimations.gitlab.io/prune-nas/

GitHub mirror: https://github.com/justacalico/prune-nas

## Architecture

```text
Flutter Web interface
        |
        v
Rust API server
        |
        v
TrueNAS 25.10+ JSON-RPC WebSocket API
```

The Rust backend owns authentication, setup, TrueNAS connections, orchestration, file proxying, jobs and update checks. The Flutter client renders the interface and does not need direct access to TrueNAS credentials.

TrueNAS API reference: https://api.truenas.com/v25.10/

## Development

Flutter checks:

```bash
flutter pub get
flutter analyze --no-pub
flutter test --no-pub --coverage
```

Backend checks:

```bash
cargo fmt --manifest-path server/Cargo.toml -- --check
cargo clippy --manifest-path server/Cargo.toml --all-targets -- -D warnings
cargo test --manifest-path server/Cargo.toml
```

Landing page checks:

```bash
cd landing
flutter pub get
flutter analyze --no-pub
flutter test --no-pub
```

The Flutter coverage requirement is 100% line coverage. Golden images for every main screen live in `test/goldens` and are verified by `test/golden_test.dart`.

Commits use Conventional Commits with Chinese descriptions. Cocogitto manages versions and changelogs.

## Security

Prune stores its state in its configured data directory. The TrueNAS administrator password used during setup is discarded after the dedicated API key is created. Settings files are written with owner-only permissions on Unix systems.

Do not expose Prune directly to the internet. Use it on a trusted LAN or through a properly authenticated remote access setup.

## License

Prune is licensed under the GNU Affero General Public License version 3.0. See [LICENSE](LICENSE).
