function karabiner_history --description 'Karabiner shortcut counts, most used first (25 rows; --full for all). Optional regex filters the id'
    argparse f/full -- $argv; or return
    set -q XDG_DATA_HOME; or set -l XDG_DATA_HOME $HOME/.local/share
    set -l pattern ''
    set -q argv[1]; and set pattern $argv[1]
    set -l show head -n 25
    set -q _flag_full; and set show cat
    jq -Rr --arg p "$pattern" '
        fromjson?
        | select(type == "object" and (.id | test($p)))
        | "\(.id)\t\(.desc)"
    ' $XDG_DATA_HOME/karabiner/history.jsonl | sort | uniq -c | sort -rn | $show
end
