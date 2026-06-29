#!/usr/bin/env bash
# Build machin-hook into a single native binary.
#   needs: machin (https://github.com/javimosch/machin) + a C compiler.
set -e
cd "$(dirname "$0")"

machin encode framework/machweb.src ui.src app.src > app.mfl
machin build app.mfl -o machin-hook

echo "built ./machin-hook  ($(stat -c%s machin-hook) bytes)"
echo "runtime libs: $(ldd machin-hook 2>/dev/null | awk 'NR>1 && $1!~"vdso"{printf "%s ",$1}')"
echo "run it:  PORT=8080 ./machin-hook   then open http://localhost:8080"
