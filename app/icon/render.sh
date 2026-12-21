#!/usr/bin/env bash
# Renders Bougette's icon (icon.svg, foreground.svg) to the PNGs Android
# and F-Droid use. Run from anywhere: nix provides the renderer.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
res="$here/../android/app/src/main/res"
render() { # svg size output
  nix run nixpkgs#librsvg -- --width "$2" --height "$2" "$here/$1" -o "$3"
}
# Each density: the classic icon (48 dp) and the adaptive foreground (108 dp).
for pair in mdpi:1 hdpi:1.5 xhdpi:2 xxhdpi:3 xxxhdpi:4; do
  density=${pair%%:*} scale=${pair##*:}
  icon=$(awk "BEGIN { print int(48 * $scale) }")
  foreground=$(awk "BEGIN { print int(108 * $scale) }")
  render icon.svg "$icon" "$res/mipmap-$density/ic_launcher.png"
  render foreground.svg "$foreground" "$res/mipmap-$density/ic_launcher_foreground.png"
done
# The store icon, for F-Droid.
mkdir -p "$here/../../fastlane/metadata/android/en-US/images"
render icon.svg 512 "$here/../../fastlane/metadata/android/en-US/images/icon.png"
