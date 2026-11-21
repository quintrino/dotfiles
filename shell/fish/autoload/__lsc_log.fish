function __lsc_log
    set -q __lsc_debug; or return
    printf '[+%ss] %s\n' (math (date +%s) - $__lsc_t0) "$argv" >&2
end
