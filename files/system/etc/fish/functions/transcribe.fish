function transcribe --description 'Save the English transcript of a video as a .txt in the current directory'
    # Usage: transcribe [--plain] [--interval SECONDS] <url>
    #   default: a [MM:SS] timestamp at the start of each ~30 second paragraph
    #   --plain / -p: no timestamps, one continuous text
    argparse p/plain 'i/interval=' -- $argv
    or return 1

    if test (count $argv) -ne 1
        echo "Usage: transcribe [--plain] [--interval SECONDS] <url>" >&2
        return 1
    end

    set -l interval 30
    set -q _flag_interval; and set interval $_flag_interval
    if not string match -qr '^[1-9][0-9]*$' -- $interval
        echo "--interval must be a whole number of seconds" >&2
        return 1
    end

    set -l ts 1
    set -q _flag_plain; and set ts 0

    # yt-dlp comes from Home Manager; fall back to the profile path if nix isn't on PATH.
    set -l ytdlp yt-dlp
    if not command -q yt-dlp
        set ytdlp ~/.nix-profile/bin/yt-dlp
    end

    # Turns a YouTube .vtt file into text. Auto-captions are "rolling": every
    # caption repeats the previous line, so a line is dropped only when it is
    # identical to the line just before it. (Lines that legitimately repeat
    # later in the video are kept.) With ts=1 a new paragraph starts every
    # `interval` seconds, headed by the time its first line appeared.
    set -l prog '
        !incue && /^(WEBVTT|Kind:|Language:|NOTE)/ { next }
        /-->/ {
            incue = 1
            split($1, t, ":")
            start = t[1] * 3600 + t[2] * 60 + t[3]
            next
        }
        {
            line = $0
            gsub(/<[^>]*>/, "", line)
            gsub(/^[[:space:]]+|[[:space:]]+$/, "", line)
            if (line == "" || line == prev) next
            prev = line
            if (ts && (!began || start - chunk >= interval)) {
                if (began) { print text; print "" }
                chunk = start
                h = int(start / 3600); m = int((start % 3600) / 60); s = int(start % 60)
                stamp = h > 0 ? sprintf("[%d:%02d:%02d]", h, m, s) : sprintf("[%02d:%02d]", m, s)
                text = stamp " " line
            } else if (began) {
                text = text " " line
            } else {
                text = line
            }
            began = 1
        }
        END { if (text != "") print text }
    '

    set -l tmp (mktemp -d)
    # en-orig is YouTube's original auto-captions; fall back to regular English subtitles.
    for lang in en-orig en
        $ytdlp --quiet --no-warnings --skip-download --write-subs --write-auto-subs \
            --sub-langs $lang --sub-format vtt -o "$tmp/%(title)s.%(ext)s" $argv[1]
        set -l vtt $tmp/*.vtt
        if test (count $vtt) -gt 0
            set -l out (path basename $vtt[1] | string replace -r '\.[^.]+\.vtt$' '.txt')
            awk -v ts=$ts -v interval=$interval $prog $vtt[1] | fmt -s -w 80 >$out
            rm -rf $tmp
            echo "Saved $out"
            return 0
        end
    end

    rm -rf $tmp
    echo "No English captions found for $argv[1]" >&2
    return 1
end