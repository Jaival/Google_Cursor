#!/bin/bash
# A script for preparing binaries for version release of Google Cursors, by Abdulkaiz Khatri

set -euo pipefail

if ! type -p ctgen >/dev/null; then
  echo "ctgen: command not found" >&2
  exit 127
fi

verify_x11() {
  local name="${1}"
  if [[ ! -f "themes/${name}/index.theme" ]] || [[ ! -d "themes/${name}/cursors" ]] || [[ -z "$(ls -A "themes/${name}/cursors")" ]]; then
    echo "Error: X11 cursor build failed for '${name}'." >&2
    exit 1
  fi
}

verify_win() {
  local name="${1}"
  if [[ ! -f "themes/${name}-Windows/install.inf" ]]; then
    echo "Error: Windows cursor build failed for '${name}'." >&2
    exit 1
  fi
}

declare -A names
names["GoogleDot-Blue"]="Blue cursor theme inspired on Google"
names["GoogleDot-Black"]="Black cursor theme inspired on Google"
names["GoogleDot-White"]="White cursor theme inspired on Google"
names["GoogleDot-Red"]="Red cursor theme inspired on Google"
names["GoogleDot-ThaiTea"]="Warm rose cursor theme inspired on Google"
names["GoogleDot-Blueberry"]="Periwinkle cursor theme inspired on Google"
names["GoogleDot-Yogurt"]="Sky blue cursor theme inspired on Google"
names["GoogleDot-Strawberry"]="Lilac pink cursor theme inspired on Google"
names["GoogleDot-Mint"]="Mint green cursor theme inspired on Google"
names["GoogleDot-Vanilla"]="Pastel yellow cursor theme inspired on Google"

# Cleanup old builds
rm -rf themes bin

# Building Google XCursor binaries
for key in "${!names[@]}"; do
  comment="${names[$key]}"
  ctgen build.toml -p x11 -d "bitmaps/$key" -n "$key" -c "$comment"
  verify_x11 "$key"
done

# Building Google Windows binaries
for key in "${!names[@]}"; do
  comment="${names[$key]}"
  pids=()
  ctgen build.toml -p windows -s 16 -d "bitmaps/$key" -n "$key-Small" -c "$comment" &
  pids+=($!)
  ctgen build.toml -p windows -s 24 -d "bitmaps/$key" -n "$key-Regular" -c "$comment" &
  pids+=($!)
  ctgen build.toml -p windows -s 32 -d "bitmaps/$key" -n "$key-Large" -c "$comment" &
  pids+=($!)
  ctgen build.toml -p windows -s 48 -d "bitmaps/$key" -n "$key-Extra-Large" -c "$comment" &
  pids+=($!)

  rc=0
  for pid in "${pids[@]}"; do
    wait "$pid" || rc=$?
  done
  (( rc == 0 )) || exit "$rc"

  verify_win "$key-Small"
  verify_win "$key-Regular"
  verify_win "$key-Large"
  verify_win "$key-Extra-Large"
done

# Compressing Binaries
mkdir -p bin
cd themes

for key in "${!names[@]}"; do
  tar -czvf "../bin/${key}.tar.gz" "${key}"
done

for key in "${!names[@]}"; do
  zip -rv "../bin/${key}-Windows.zip" "${key}-Small-Windows" "${key}-Regular-Windows" "${key}-Large-Windows" "${key}-Extra-Large-Windows"
done

cd ..
