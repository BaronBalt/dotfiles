# Greeting: fastfetch with the bar's running cat (Waycat A-E, 0.22 s a frame,
# fastfetch/cat-run.gif). kitty plays the GIF itself through unicode
# placeholders, so the cat keeps running after the greeting. Outside kitty
# it is plain fastfetch with the static logo from config.jsonc.
function fish_greeting
    set -l gif ~/.config/fastfetch/cat-run.gif
    if test "$TERM" != xterm-kitty; or not test -f $gif
        fastfetch
        return
    end
    set -l w 30 # cat width in cells
    set -l ws (string split x (kitten icat --print-window-size))
    set -l out (kitten icat --unicode-placeholder --stdin no --transfer-mode file \
        --use-window-size $COLUMNS,$LINES,$ws[1],$ws[2] --align left $gif | string collect)
    printf '%s' (string match -ra '\e_G[^\e]*\e\\\\' -- $out) # frames to kitty
    set -l fg (string match -r '\e\[38[:;][0-9:;]*m' -- $out) # image id
    set -l rows (string replace -ra '\e_G[^\e]*\e\\\\|\r|\e\[[0-9:;]*m' '' -- $out | string split \n)
    set -l info (fastfetch --pipe false --logo-type none)
    set -l shift (math $w + 6)
    for i in (seq (math max (count $info), (count $rows) + 1))
        set -l cat (string repeat -n $w ' ')
        set -l r (math $i - 1) # one row of padding above the cat
        if test $r -ge 1 -a $r -le (count $rows)
            set cat "$fg$rows[$r]"\e'[39m'
        end
        # fastfetch lines up values with absolute column jumps: move them past the cat
        set -l line $info[$i]
        for col in (string match -ra '\e\[(\d+)G' -- $line | string match -r '^\d+$')
            set line (string replace -- \e"[$col"G \e"["(math $col + $shift)G $line)
        end
        printf '  %s    %s\n' $cat $line
    end
end
