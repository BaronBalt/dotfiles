#!/usr/bin/env bash
# Speed test for the network panel, with curl against Tele2's public speed test
# server in Sweden (speedtest.tele2.net; plain HTTP, it's only test data).
# Prints one line per event for NetworkPanel.qml:
#   server <name>  ping <ms> <jitter ms>  phase download|upload
#   live download|upload <Mb/s>  download|upload <Mb/s>  error <text>
# and writes the finished result as JSON to $1 (the panel's state file).
set -u
out=${1:-}
host=speedtest.tele2.net
streams=4          # parallel connections, enough to fill a gigabit link
secs=6             # length of each of download and upload
blob=25000000      # bytes per upload request
tmp=$(mktemp -d "${XDG_RUNTIME_DIR:-/tmp}/speedtest.XXXXXX")
# Stop from the panel sends TERM: end the workers and their curls too
cleanup() { for j in $(jobs -p); do pkill -P "$j"; kill "$j"; done 2>/dev/null; rm -rf "$tmp"; }
trap cleanup EXIT
trap 'exit 143' TERM INT

iface=$(awk '$2 == "00000000" { print $1; exit }' /proc/net/route)
counter() { cat "/sys/class/net/$iface/statistics/$1" 2>/dev/null || echo 0; }
now() { date +%s.%N; }

# latency: TCP connect time of fresh connections; median, and jitter as the
# mean difference between consecutive samples
pings=()
for _ in $(seq 10); do
    t=$(curl -s -o /dev/null --max-time 3 -w '%{time_connect}' "http://$host/") && [ "$t" != 0.000000 ] && pings+=("$t")
done
[ ${#pings[@]} -gt 0 ] || { echo "error Can't reach $host"; exit 1; }
echo "server Tele2"
read -r ping jitter < <(printf '%s\n' "${pings[@]}" | awk '
    { v[NR] = $1 * 1000; if (NR > 1) { d = v[NR] - v[NR-1]; j += d < 0 ? -d : d } }
    END { n = asort(v, s); m = n % 2 ? s[(n+1)/2] : (s[n/2] + s[n/2+1]) / 2
          printf "%.1f %.1f\n", m, (n > 1 ? j / (n - 1) : 0) }')
echo "ping $ping $jitter"

# one phase: $streams workers move data until the time is up (a download is one
# long request cut off by --max-time; uploads repeat). The live figure comes
# from the interface counter, the result from what curl moved.
phase() {
    local kind=$1 stat=$2 start end c0 t0 c1 t1 total
    echo "phase $kind"
    start=$(now); end=$(awk -v s="$start" -v d="$secs" 'BEGIN { printf "%.3f\n", s + d }')
    for w in $(seq "$streams"); do
        if [ "$kind" = download ]; then
            curl -s -o /dev/null --max-time "$secs" -w '%{size_download}\n' "http://$host/10GB.zip" > "$tmp/$kind.$w" &
        else
            (
                while awk -v e="$end" -v n="$(now)" 'BEGIN { exit !(n < e) }'; do
                    left=$(awk -v e="$end" -v n="$(now)" 'BEGIN { printf "%.1f\n", e - n }')
                    curl -s -o /dev/null --max-time "$left" -w '%{size_upload}\n' \
                        --data-binary @"$tmp/blob" "http://$host/upload.php"
                done > "$tmp/$kind.$w"
            ) &
        fi
    done
    c0=$(counter "$stat"); t0=$start
    while [ -n "$(jobs -rp)" ]; do
        sleep 0.5
        c1=$(counter "$stat"); t1=$(now)
        awk -v b=$((c1 - c0)) -v t0="$t0" -v t1="$t1" -v k="$kind" 'BEGIN { printf "live %s %.1f\n", k, b * 8 / (t1 - t0) / 1e6 }'
        c0=$c1; t0=$t1
    done
    total=$(cat "$tmp/$kind".* | awk '{ s += $1 } END { print s + 0 }')
    if [ "$total" = 0 ]; then echo "error The $kind test failed"; exit 1; fi
    awk -v b="$total" -v s="$start" -v e="$(now)" 'BEGIN { printf "%.1f\n", b * 8 / (e - s) / 1e6 }' > "$tmp/$kind"
    echo "$kind $(cat "$tmp/$kind")"
}

head -c "$blob" /dev/urandom > "$tmp/blob"
phase download rx_bytes
phase upload tx_bytes

[ -n "$out" ] && printf '{"time":"%s","server":"Tele2","ping":%s,"jitter":%s,"down":%s,"up":%s}\n' \
    "$(date -Iseconds)" "$ping" "$jitter" "$(cat "$tmp/download")" "$(cat "$tmp/upload")" > "$out"
