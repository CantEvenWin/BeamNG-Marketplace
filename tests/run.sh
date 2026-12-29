#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
lua5.1 tests/ui_restore_test.lua
lua5.1 tests/ui_router_041_test.lua
node tests/ui_restore_test.mjs
echo "all tests passed"
