#!/usr/bin/env bash
set -euo pipefail

VERSION="${1:?version required}"
python3 - "$VERSION" <<'PY'
import pathlib
import re
import sys

version = sys.argv[1]
cargo = pathlib.Path('server/Cargo.toml')
text = cargo.read_text()
text = re.sub(r'(?m)^version = "[^"]+"', f'version = "{version}"', text, count=1)
cargo.write_text(text)

for name in ['pubspec.yaml', 'landing/pubspec.yaml']:
    pubspec = pathlib.Path(name)
    text = pubspec.read_text()
    text = re.sub(r'(?m)^version: [^\s+]+(?:\+\d+)?', f'version: {version}+1', text, count=1)
    pubspec.write_text(text)
PY
