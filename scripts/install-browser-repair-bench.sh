#!/usr/bin/env bash
# Install the browser repair beside the current bench bundle and restart the shell.
set -euo pipefail

test "$(id -u)" = 0
staging=/var/tmp/pc1-browser-fix-20260905
previous=/var/pc1/dev-shell/pc1-keyboard-20260905
target=/var/pc1/dev-shell/pc1-browser-fix-20260905
override=/var/pc1/dev-shell/pc1-shell
backup="$override.before-browser-fix-20260905"

test -f /var/pc1/devmode
test -d "$previous/browser-engine"
test ! -e "$target"
test ! -e "$backup"
grep -q "^exec $previous/pc1-shell.bin" "$override"

cd "$staging"
sha256sum -c SHA256SUMS
old_pid=$(pgrep -u player -f "^$previous/pc1-shell.bin$")
test "$(printf '%s\n' "$old_pid" | wc -l)" = 1

install -d -m 0755 "$target"
cp -a --reflink=auto "$previous/browser-engine" "$target/browser-engine"
install -m 0755 pc1-shell.bin "$target/pc1-shell.bin"
install -m 0755 libbrowser_engine.so "$target/libbrowser_engine.so"
install -m 0755 browser-engine-helper "$target/browser-engine/browser-engine-helper"

# The copied payload retains the root-owned Chromium sandbox and its SUID bit.
test "$(stat -c '%U:%G %a' "$target/browser-engine/chrome-sandbox")" = "root:root 4755"
export PC1_BROWSER_ENGINE_ROOT="$target/browser-engine"
export LD_LIBRARY_PATH="$PC1_BROWSER_ENGINE_ROOT"
ldd "$target/libbrowser_engine.so" > "$staging/dependencies.log"
! grep -q 'not found' "$staging/dependencies.log"

runuser -u player -- env \
    PC1_BROWSER_ENGINE_ROOT="$PC1_BROWSER_ENGINE_ROOT" \
    LD_LIBRARY_PATH="$LD_LIBRARY_PATH" \
    XDG_RUNTIME_DIR=/run/user/1000 \
    "$target/pc1-shell.bin" --headless --audio-driver Dummy --quit-after 4 \
    > "$staging/preflight.log" 2>&1
! grep -qE 'SCRIPT ERROR|Parse Error|Failed to load script|Failed loading resource|GDExtension dynamic library not found' "$staging/preflight.log"
grep -q 'home rail ready' "$staging/preflight.log"

cp -a "$override" "$backup"
printf '%s\n' \
    '#!/usr/bin/env bash' \
    "export PC1_BROWSER_ENGINE_ROOT=$target/browser-engine" \
    'export LD_LIBRARY_PATH="$PC1_BROWSER_ENGINE_ROOT${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"' \
    "exec $target/pc1-shell.bin \"\$@\"" \
    > "$override.new"
chmod 0755 "$override.new"
mv "$override.new" "$override"
kill -TERM "$old_pid"

for attempt in $(seq 1 30); do
    new_pid=$(pgrep -u player -f "^$target/pc1-shell.bin$" || true)
    if test -n "$new_pid"; then
        printf 'Browser repair activated; shell restarted as PID %s.\n' "$new_pid"
        exit 0
    fi
    sleep 0.5
done

printf 'The wrapper was installed, but the session did not start the repaired shell.\n' >&2
exit 1
