function __countdown_draw --description 'Print block rows in a colour, scaled up'
    set -l color $argv[1]
    set -l scale $argv[2]
    for line in $argv[3..-1]
        # Widen every character by the scale, then print the row that many times
        if test $scale -gt 1
            set line (string replace -ra '(.)' (string repeat -n $scale '$1') -- $line)
        end
        for repeat in (seq $scale)
            printf "\e[38;5;%sm%s\e[0m\e[K\n" $color $line
        end
    end
end
