#!/usr/bin/env bash
set -euo pipefail

case "$1" in
  debian-x86_64)
    # An old copy of the program comes first: apt leaves /usr/local/bin and ~/.local/bin alone, so the menu must
    # start the new one anyway. The program is started the way a person does it: by the Exec line of the menu entry.
    mkdir -p "$HOME/.local/bin" /usr/local/bin
    for name in gorilla-unleashed firefox; do
      for old in "$HOME/.local/bin/$name" "/usr/local/bin/$name"; do
        printf '#!/bin/sh\necho old\n' > "$old"
        chmod +x "$old"
      done
    done
    export PATH="$HOME/.local/bin:/usr/local/bin:$PATH"
    apt-get install -y "$FIELDKIT_INSTALLER"
    # A desktop often has the missing library by chance; a clean computer does not (2026-12-24: libX11-xcb.so.1).
    folder=/usr/lib/gorilla-unleashed
    missing=$(find "$folder" -type f \( -name '*.so*' -o -perm -u+x \) -exec env LD_LIBRARY_PATH="$folder" ldd {} + 2>/dev/null |
      grep 'not found' | sort -u || true)
    if [[ -n "$missing" ]]; then
      printf 'The package does not name every library it needs:\n%s\n' "$missing" >&2
      exit 1
    fi
    entry=/usr/share/applications/gorilla-unleashed.desktop
    command=$(sed -n 's/^Exec=//p' "$entry" | head -n 1)
    binary=
    for word in $command; do
      case "$word" in env|*=*) ;; *) binary=$(command -v "$word"); break ;; esac
    done
    ;;
  macos-x86_64)
    shopt -s nullglob
    existing=(/Applications/Gorilla*.app)
    ((${#existing[@]} == 0))
    sudo -n installer -pkg "$FIELDKIT_INSTALLER" -target /
    apps=(/Applications/Gorilla*.app)
    ((${#apps[@]} == 1))
    name=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "${apps[0]}/Contents/Info.plist")
    binary="${apps[0]}/Contents/MacOS/$name"
    ;;
  *) exit 2 ;;
esac
test -x "$binary"
reported=$("$binary" --version)
[[ " ${reported} " == *" $FIELDKIT_VERSION "* ]]
