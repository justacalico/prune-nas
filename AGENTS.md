This is Prune, a local-first command deck for TrueNAS.

- Keep the codebase simple, reusable and production quality.
- Refactor shared patterns instead of duplicating code.
- Keep modules small and focused.
- Keep Flutter test coverage at 100%.
- Add tests for every new feature and bug fix.
- Run flutter analyze, flutter test, cargo test and cargo clippy before finishing changes.
- Keep all user-facing strings in the localization system.
- Use the TrueNAS JSON-RPC WebSocket API instead of scraping or shell access wherever possible.
- Keep Prune local-first. Do not add a required cloud service, account system or license check.
- Do not commit Android signing material, secrets or local server data.
- Commit messages use Conventional Commits. The type is English and the description is Simplified Chinese.

Verification commands:

```bash
flutter analyze --no-pub
flutter test --no-pub --coverage
cargo fmt --manifest-path server/Cargo.toml -- --check
cargo clippy --manifest-path server/Cargo.toml --all-targets -- -D warnings
cargo test --manifest-path server/Cargo.toml
```

Landing page verification:

```bash
cd landing
flutter analyze --no-pub
flutter test --no-pub
```
