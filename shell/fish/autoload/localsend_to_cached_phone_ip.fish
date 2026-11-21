function localsend_to_cached_phone_ip --description 'Send files to my phone over LocalSend'
    # --debug / -d prints timestamped progress; everything else goes to localsend-cli
    argparse --ignore-unknown d/debug -- $argv
    or return
    set -e __lsc_debug
    set -q _flag_debug; and set -g __lsc_debug 1
    set -g __lsc_t0 (date +%s)
    __lsc_log "start, args: $argv"

    set -l iface (route -n get default | awk '/interface:/ {print $2}')
    __lsc_log "interface: '$iface'"
    set -l gw (route -n get default | awk '/gateway:/ {print $2}')
    __lsc_log "gateway: '$gw'"
    set -l gwmac (arp -n $gw | string match -r -g ' at ([0-9a-f:]+) ' | string replace -a ':' '-')
    # No ARP entry for the gateway (e.g. tethering): key the cache on the gateway IP instead
    test -z "$gwmac"; and set gwmac gw-$gw
    __lsc_log "network key: '$gwmac'"
    set -l cache ~/.cache/sendphone/$gwmac
    __lsc_log "cache file: $cache"
    set -l ip

    # Fast path: saved IP is open AND its certificate still matches the saved fingerprint
    if test -f $cache
        set -l saved (string split ' ' (cat $cache))
        __lsc_log "cache contents: '$saved'"
        if test (count $saved) -ne 2
            __lsc_log "cache malformed, ignoring"
        else if nc -z -G 1 -w 1 $saved[1] 53317 2>/dev/null
            __lsc_log "port 53317 open on $saved[1], reading certificate"
            set -l fp (__lsc_fingerprint $saved[1])
            __lsc_log "certificate fingerprint: '$fp' (saved: '$saved[2]')"
            if test "$fp" = "$saved[2]"
                set ip $saved[1]
                __lsc_log "fast path hit: $ip"
            else
                __lsc_log "fingerprint mismatch, falling back to scan"
            end
        else
            __lsc_log "port 53317 closed on $saved[1], falling back to scan"
        end
    else
        __lsc_log "no cache file, going to scan"
    end

    if test -z "$ip"
        set -l me (ipconfig getifaddr $iface)
        __lsc_log "my ip: '$me'"
        set -l prefix (string replace -r '\.\d+$' '' $me)
        __lsc_log "scan target: $prefix.1-254"
        __lsc_log "probing port 53317 (128 at a time, 1s timeout each)"
        # 254 addresses / 128 at a time, so at most two rounds of one second
        set -l ips (seq 1 254 | xargs -P 128 -I{} sh -c "nc -z -G 1 -w 1 $prefix.{} 53317 2>/dev/null && echo $prefix.{}" | string match -v -- $me)
        __lsc_log "probe finished, ips: '$ips' (count "(count $ips)")"

        # Optional pin: only accept the device whose certificate matches
        if set -q LOCALSEND_PHONE_FINGERPRINT
            set -l matched
            for candidate in $ips
                set -l cfp (__lsc_fingerprint $candidate)
                __lsc_log "candidate $candidate fingerprint: '$cfp'"
                test "$cfp" = "$LOCALSEND_PHONE_FINGERPRINT"; and set -a matched $candidate
            end
            set ips $matched
            __lsc_log "after fingerprint filter: '$ips' (count "(count $ips)")"
        end

        switch (count $ips)
            case 0
                echo "No LocalSend device found. Is it open and receiving on the phone?" >&2
                return 1
            case 1
                set ip $ips[1]
                __lsc_log "reading certificate from $ip"
                set -l fp (__lsc_fingerprint $ip)
                __lsc_log "certificate fingerprint: '$fp'"
                if test -n "$fp"
                    mkdir -p (dirname $cache)
                    echo $ip $fp >$cache
                    __lsc_log "wrote cache"
                else
                    __lsc_log "no fingerprint, cache not written"
                end
            case '*'
                echo "Found several LocalSend devices: $ips" >&2
                echo "Run: localsend-cli send --to <ip> $argv" >&2
                return 1
        end
    end

    __lsc_log "running: localsend-cli send --to $ip $argv"
    localsend-cli send --to $ip $argv
    set -l send_status $status
    __lsc_log "localsend-cli exited with status $send_status"
    return $send_status
end
