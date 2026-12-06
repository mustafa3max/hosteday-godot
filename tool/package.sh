#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
version="${1:-1.0.0}"
release_dir="$root/release/$version"
staging_dir="$release_dir/staging"
archive_name="hosteday-godot-$version.zip"
archive_path="$release_dir/$archive_name"

rm -rf "$staging_dir"
mkdir -p "$staging_dir/addons"
cp -R "$root/addons/hosteday" "$staging_dir/addons/hosteday"
find "$staging_dir" -type f \( -name '*.uid' -o -name '*.import' -o -name '.DS_Store' -o -name '*.tmp' -o -name '*.log' \) -delete

if find "$staging_dir" -type f -print0 | xargs -0 rg -l 'BEGIN (RSA |EC )?PRIVATE KEY|X-Hosteday-Service-Token:\s*[^<{[:space:]]+' >/dev/null; then
  echo "Refusing to package possible credentials." >&2
  exit 1
fi

rm -f "$archive_path"
(
  cd "$staging_dir"
  zip -qr "$archive_path" addons/hosteday
)

(
  cd "$release_dir"
  sha256sum "$archive_name" > SHA256SUMS
)

python3 - "$release_dir" "$version" "$archive_name" <<'PY'
import json
import pathlib
import sys

release_dir = pathlib.Path(sys.argv[1])
version = sys.argv[2]
archive_name = sys.argv[3]
manifest = {
    "package": "hosteday_godot",
    "version": version,
    "archive": archive_name,
    "install_root": "addons/hosteday/",
    "godot_verified": ["4.7.1"],
    "external_runtime_dependencies": [],
}
(release_dir / "manifest.json").write_text(
    json.dumps(manifest, ensure_ascii=False, indent=2) + "\n",
    encoding="utf-8",
)
PY

rm -rf "$staging_dir"
echo "Created $archive_path"
