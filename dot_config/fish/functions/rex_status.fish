function rex_status --description 'Report program state to Rex (OSC 7501): rex_status working|done|error|blocked|idle|clear [MESSAGE]'
    # Rex shows the state in the tab header and session picker, and plays the
    # Program Activity sound for done/error/blocked (Settings > Notifications).
    # Nothing is written outside Rex, so it is safe to call from any script.
    set -q REX_BLOCK; or return 0
    set -l state $argv[1]
    set -l body "state=$state:app=fish"
    if test (count $argv) -ge 2
        # msg is base64 of a single line; control characters are not allowed.
        set -l msg (string join ' ' -- $argv[2..] | string replace -ra '[\x00-\x1f\x7f]' ' ' | string sub -l 300)
        set body "$body:msg="(printf %s $msg | base64 | tr -d '\n')
    end
    printf '\e]7501;%s\e\\' $body
end
