#!/usr/bin/env bash
# Upgrade the approved bench override, retaining the previous working bundle.
set -euo pipefail
test "$(id -u)" = 0
staging=/var/tmp/pc1-keyboard-20260905
previous=/var/pc1/dev-shell/pc1-tools-20260905
target=/var/pc1/dev-shell/pc1-keyboard-20260905
override=/var/pc1/dev-shell/pc1-shell
test -f /var/pc1/devmode
test ! -e "$target"
test ! -e "$override.before-keyboard-20260905"
grep -q "^exec $previous/pc1-shell.bin" "$override"
cd "$staging"
sha256sum -c keyboard.sha256
old_pid=$(pgrep -u player -f "^$previous/pc1-shell.bin$")
test "$(printf '%s\n' "$old_pid" | wc -l)" = 1
install -d -m 0755 "$target"
# Separate inodes: replacing the helper never modifies the running engine.
# Preserve the already approved root-owned sandbox permissions.
cp -a --reflink=auto "$previous/browser-engine" "$target/browser-engine"
install -m 0755 pc1-tools-shell.x86_64 "$target/pc1-shell.bin"
install -m 0755 libbrowser_engine.so "$target/libbrowser_engine.so"
install -m 0755 browser-engine-helper "$target/browser-engine/browser-engine-helper"
export LD_LIBRARY_PATH="$target/browser-engine"
export PC1_BROWSER_ENGINE_ROOT="$target/browser-engine"
ldd "$target/libbrowser_engine.so" > "$staging/dependencies.log"
! grep -q 'not found' "$staging/dependencies.log"
runuser -u player -- env LD_LIBRARY_PATH="$LD_LIBRARY_PATH" PC1_BROWSER_ENGINE_ROOT="$PC1_BROWSER_ENGINE_ROOT" \
    XDG_RUNTIME_DIR=/run/user/1000 "$target/pc1-shell.bin" --headless --audio-driver Dummy --quit-after 4 \
    > "$staging/preflight.log" 2>&1
! grep -qE 'SCRIPT ERROR|Parse Error|Failed to load script|Failed loading resource|GDExtension dynamic library not found' "$staging/preflight.log"
grep -q 'home rail ready' "$staging/preflight.log"
cp -a "$override" "$override.before-keyboard-20260905"
cat > "$override.new" <<'WRAPPER'
#!/usr/bin/env bash
export PC1_BROWSER_ENGINE_ROOT=/var/pc1/dev-shell/pc1-keyboard-20260905/browser-engine
export LD_LIBRARY_PATH="$PC1_BROWSER_ENGINE_ROOT${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec /var/pc1/dev-shell/pc1-keyboard-20260905/pc1-shell.bin "$@"
WRAPPER
chmod 0755 "$override.new"
mv "$override.new" "$override"
kill -TERM "$old_pid"
echo 'Keyboard update activated; previous wrapper and bundle retained.'
