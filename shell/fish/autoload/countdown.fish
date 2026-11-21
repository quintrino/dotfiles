function countdown
    argparse h/help 's/size=' -- $argv; or return 1
    if set -q _flag_help; or test (count $argv) -eq 0
        echo "Usage: countdown [-s N] <seconds>"
        echo "  -s, --size N  scale the digits up N times (default 1, which is 4x5 characters)"
        echo "Runs \$COUNTDOWN_COMPLETION_ACTION, if it is set, when the countdown finishes."
        set -q _flag_help; and return 0; or return 1
    end

    if not string match -qr '^[1-9][0-9]*$' -- $argv[1]
        echo "countdown: seconds must be a whole number of 1 or more" >&2
        return 1
    end

    set -l scale 1
    if set -q _flag_size
        if not string match -qr '^[1-9][0-9]*$' -- $_flag_size
            echo "countdown: size must be a whole number of 1 or more" >&2
            return 1
        end
        set scale $_flag_size
    end

    # Numbers are padded with leading zeros to the width of the starting number, and to at
    # least two digits (10 09 08 ...)
    set -l places (string length -- $argv[1])
    test $places -lt 2; and set places 2

    # Each digit is 4 characters wide plus a 2 character gap, and 5 rows tall, all times the
    # scale. DONE! is 27 characters wide (D, O and E are 4, N is 5, the ! is 2, plus four 2 character gaps).
    set -l height (math "5 * $scale")
    set -l width (math "max($places * 6 - 2, 27) * $scale")
    if begin
            set -q COLUMNS; and test $width -gt $COLUMNS
        end
        echo "countdown: size $scale needs $width columns and the terminal has $COLUMNS" >&2
        return 1
    end
    if begin
            set -q LINES; and test $height -ge $LINES
        end
        echo "countdown: size $scale needs $height rows and the terminal has $LINES" >&2
        return 1
    end

    # Block font: 5 rows per digit, index = digit*5 + row (1-indexed)
    set font \
        "████" "█  █" "█  █" "█  █" "████" \
        " ██ " "  █ " "  █ " "  █ " "████" \
        "████" "   █" "████" "█   " "████" \
        "████" "   █" " ███" "   █" "████" \
        "█  █" "█  █" "████" "   █" "   █" \
        "████" "█   " "████" "   █" "████" \
        "████" "█   " "████" "█  █" "████" \
        "████" "   █" "   █" "   █" "   █" \
        "████" "█  █" "████" "█  █" "████" \
        "████" "█  █" "████" "   █" "████"

    # The same font for the letters of DONE!, 5 rows each
    set glyph_d "███ " "█  █" "█  █" "█  █" "███ "
    set glyph_o "████" "█  █" "█  █" "█  █" "████"
    set glyph_n "█   █" "██  █" "█ █ █" "█  ██" "█   █"
    set glyph_e "████" "█   " "███ " "█   " "████"
    set glyph_bang "██" "██" "██" "  " "██"

    set done_rows
    for row in 1 2 3 4 5
        set done_rows $done_rows $glyph_d[$row]"  "$glyph_o[$row]"  "$glyph_n[$row]"  "$glyph_e[$row]"  "$glyph_bang[$row]
    end

    set colors 196 202 208 214 220 190 82 46 49 51 39 33 21 93 129 201 205
    set n (count $colors)
    set first 1

    for i in (seq $argv[1] -1 1)
        set color $colors[(math "$i % $n + 1")]

        if test $first -eq 0
            printf "\e[%dA" $height
        end
        set first 0

        set digits (string split "" (string pad -w $places -c 0 -- $i))
        set rows
        for row in 1 2 3 4 5
            set line ""
            for d in $digits
                set idx (math "$d * 5 + $row")
                set line $line$font[$idx]"  "
            end
            set rows $rows $line
        end
        __countdown_draw $color $scale $rows

        sleep 1
    end

    # Replace the last number with DONE! in the same font, then run the completion action
    printf "\e[%dA\e[J" $height
    __countdown_draw 46 $scale $done_rows

    if test -n "$COUNTDOWN_COMPLETION_ACTION"
        eval $COUNTDOWN_COMPLETION_ACTION
    end
end
