# shellcheck shell=bash

main() {
    local script="$1"
    shift

    # p6common: dotfiles root, or cloned inside the module folder (CI)
    local root
    root=$(cd "$(dirname "$script")/.." && pwd)
    local dfz="${P6_DFZ_SRC_P6M7G8_DOTFILES_DIR:-$root/..}"
    local common="$dfz/p6common"
    [ -d "$common/lib" ] || common="$root/p6common"

    . "$common/lib/_bootstrap.sh"
    p6_bootstrap "$common"
    . "$common/conf/prod/return.sh"

    . "$root/lib/cmd.sh"
    . "$root/lib/session.sh"

    local tmp
    tmp=$(mktemp -d "${TMPDIR:-/tmp}/p6t.XXXXXX") || exit 1
    [ -n "$tmp" ] && [ -d "$tmp" ] || { echo "no temp dir" >&2; exit 1; }

    p6_test_setup "7"

    p6_test_start "session::make"
    (
        local stub="$tmp/stub"
        mkdir -p "$stub" || exit 1

        # stub tmux: record args, fail on attach when STUB_FAIL_ATTACH=1
        printf '%s\n' '#!/bin/sh' \
            'echo "$*" >>"$STUB_LOG"' \
            'if [ "$1" = attach ] && [ "$STUB_FAIL_ATTACH" = 1 ]; then exit 1; fi' \
            'exit 0' >"$stub/tmux"
        chmod +x "$stub/tmux"

        export PATH="$stub:$PATH"
        export STUB_LOG="$tmp/log"

        : >"$STUB_LOG"
        STUB_FAIL_ATTACH=0 p6df::modules::tmux::session::make "irc" "irssi"
        p6_test_assert_eq "$(cat "$STUB_LOG")" "attach -d -t irc" "attach ok: no new session"

        : >"$STUB_LOG"
        STUB_FAIL_ATTACH=1 p6df::modules::tmux::session::attach "irc"
        p6_test_assert_eq "$?" "1" "attach: non zero when no such session"

        : >"$STUB_LOG"
        STUB_FAIL_ATTACH=1 p6df::modules::tmux::session::make "irc" "irssi"
        p6_test_assert_eq "$(cat "$STUB_LOG")" "attach -d -t irc
new -s irc irssi" "attach fails: new session created"

        : >"$STUB_LOG"
        STUB_FAIL_ATTACH=0 p6df::modules::tmux::session::new "x" "y"
        p6_test_assert_eq "$(cat "$STUB_LOG")" "new -s x y" "new: args"

        p6_test_assert_eq "$(type p6df::modules::tmux::session::attach >/dev/null 2>&1 && echo y)" "y" "attach defined"
        p6_test_assert_eq "$(type p6df::modules::tmux::session::new >/dev/null 2>&1 && echo y)" "y" "new defined"
        p6_test_assert_eq "$(type p6df::modules::tmux::attach >/dev/null 2>&1 && echo y)" "" "no stale ::tmux::attach"
    )
    p6_test_finish

    p6_test_teardown
    rm -rf "$tmp"
}

main "$0" "$@"
