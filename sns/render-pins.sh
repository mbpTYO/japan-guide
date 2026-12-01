#!/bin/bash
# sns/*.svg を Chrome headless で PNG にする（Pinterest 用）。
# サイズは各 SVG の viewBox から取る。qlmanage は縦長が切れるので使わない。
set -uo pipefail

C="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
dir="$(cd "$(dirname "$0")" && pwd)"

if [ ! -x "$C" ]; then
  echo "エラー: Chrome がありません: $C" >&2
  exit 1
fi

shopt -s nullglob
svgs=("$dir"/*.svg)
if [ "${#svgs[@]}" -eq 0 ]; then
  echo "SVG がありません: $dir"
  exit 0
fi

profile="$(mktemp -d)"
trap 'rm -rf "$profile"' EXIT

rc=0
for svg in "${svgs[@]}"; do
  name="$(basename "$svg" .svg)"
  out="$dir/$name.png"
  vb="$(grep -o 'viewBox="[^"]*"' "$svg" | head -1 | sed 's/.*viewBox="//; s/"//')"
  # viewBox="minx miny width height"
  read -r _minx _miny w h <<< "$vb"
  if ! [[ $w =~ ^[0-9]+$ && $h =~ ^[0-9]+$ ]]; then
    echo "警告: ${name}.svg の viewBox を読めないので飛ばします（viewBox=\"${vb}\"）" >&2
    rc=1
    continue
  fi
  echo "描画: ${name}.svg -> ${name}.png (${w}x${h})"
  if "$C" --headless --disable-gpu --hide-scrollbars \
      --force-device-scale-factor=1 --window-size="${w},${h}" \
      --virtual-time-budget=2000 \
      --user-data-dir="$profile" \
      --screenshot="$out" "file://$svg" >/dev/null 2>&1; then
    if [ -s "$out" ]; then
      echo "  -> $out"
    else
      echo "警告: PNG が空です: $out" >&2
      rc=1
    fi
  else
    echo "警告: Chrome で描画できませんでした: $name.svg" >&2
    rc=1
  fi
done

exit "$rc"
