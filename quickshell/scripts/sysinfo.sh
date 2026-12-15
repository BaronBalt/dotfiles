#!/usr/bin/env bash
# One JSON snapshot of system stats for the cpucat dropdown (SysPanel.qml).
# hwmon numbers can change between boots, so sensors are looked up by name.

hwmon() { # hwmon name, file
    for h in /sys/class/hwmon/hwmon*; do
        [[ $(<"$h/name") == "$1" ]] && { cat "$h/$2" 2>/dev/null || echo 0; return; }
    done
    echo 0
}

# [busy, total] per line: aggregate first, then each thread
cpu=$(awk '/^cpu/ { b=$2+$3+$4+$7+$8+$9; printf "%s[%d,%d]", (NR>1?",":""), b, b+$5+$6 }' /proc/stat)
read -r l1 l5 l15 _ < /proc/loadavg
mhz=$(awk -F: '/cpu MHz/ { s+=$2; n++ } END { printf "%d", s/n }' /proc/cpuinfo)
mem=$(awk '/^(MemTotal|MemAvailable|SwapTotal|SwapFree):/ { printf "%s%d", (n++?",":""), $2*1024 }' /proc/meminfo)
read -r dused dsize < <(df -B1 --output=used,size / | tail -1)
read -r up _ < /proc/uptime
model=$(awk -F': ' '/model name/ { print $2; exit }' /proc/cpuinfo)
gpu=$(nvidia-smi --query-gpu=name,temperature.gpu,utilization.gpu,memory.used,memory.total,power.draw,fan.speed \
      --format=csv,noheader,nounits 2>/dev/null | head -1)
IFS=',' read -r gname gtemp gutil gmused gmtotal gpower gfan <<< "$gpu"
n() { local v="${1// /}"; [[ $v =~ ^[0-9.]+$ ]] && echo "$v" || echo 0; }

printf '{"host":"%s","kernel":"%s","up":%d,"model":"%s","cpu":[%s],"load":[%s,%s,%s],"mhz":%d,"ctemp":%d,' \
    "$(</proc/sys/kernel/hostname)" "$(uname -r)" "${up%.*}" "$model" "$cpu" "$l1" "$l5" "$l15" "$mhz" \
    "$(( $(hwmon coretemp temp1_input) / 1000 ))"
printf '"mem":[%s],"disk":[%d,%d],"nvme":%d,' "$mem" "$dused" "$dsize" "$(( $(hwmon nvme temp1_input) / 1000 ))"
printf '"gpu":{"name":"%s","temp":%s,"util":%s,"memUsed":%s,"memTotal":%s,"power":%s,"fan":%s}}\n' \
    "$(echo $gname)" "$(n "$gtemp")" "$(n "$gutil")" "$(n "$gmused")" "$(n "$gmtotal")" "$(n "$gpower")" "$(n "$gfan")"
