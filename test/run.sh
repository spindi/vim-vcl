#!/bin/sh
# Test the plugin in Vim, or in another editor: VIM_BIN=nvim test/run.sh
set -u
root=$(cd "$(dirname "$0")/.." && pwd)
VCL_TEST_OUT=$(mktemp) || exit 2
export VCL_TEST_OUT
trap 'rm -f "$VCL_TEST_OUT"' EXIT

# Only the plugin and the editor's own runtime files are loaded.
VCL_TEST_ROOT=$root "${VIM_BIN:-vim}" -N -u NONE -i NONE -n -es \
  --cmd 'let &runtimepath = $VCL_TEST_ROOT . "," . $VIMRUNTIME' \
  -c 'filetype plugin indent on' -c 'syntax on' \
  -c 'source $VCL_TEST_ROOT/test/check.vim' </dev/null
status=$?

if [ -n "${VERBOSE:-}" ]; then
  cat "$VCL_TEST_OUT"
else
  grep -v '^ok' "$VCL_TEST_OUT"
fi
echo "$(grep -c '^ok' "$VCL_TEST_OUT") passed, $(grep -c '^FAIL' "$VCL_TEST_OUT") failed (${VIM_BIN:-vim}, exit $status)"
exit "$status"
