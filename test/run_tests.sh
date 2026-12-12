#!/usr/bin/env bash
# Run two_char_unique_tail tests on Linux / WSL.
#   ./run_tests.sh
#   VIM_EXE=nvim ./run_tests.sh
#   TCUT_AIRLINE_DIR=~/.vim/plugged/vim-airline ./run_tests.sh
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
VIM_EXE="${VIM_EXE:-vim}"
export TCUT_RESULT="$HERE/result.txt"
rm -f "$TCUT_RESULT"
"$VIM_EXE" -u NONE -i NONE -N -es -S "$HERE/test_two_char_unique_tail.vim"
rc=$?
[ -f "$TCUT_RESULT" ] && cat "$TCUT_RESULT" || { echo "[ERROR] no result file"; rc=99; }
echo; echo "exit code: $rc"
exit $rc
