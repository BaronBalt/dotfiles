#!/usr/bin/env bash
# One JSON snapshot of the connection details for the network dropdown
# (NetworkPanel.qml): the interface carrying the default route, its addresses,
# gateway and DNS, and Tailscale's state with the other devices in the tailnet.

dev=$(ip -j route show default 2>/dev/null | jq -r '.[0].dev // empty')
gw=$(ip -j route show default 2>/dev/null | jq -r '.[0].gateway // empty')

iface='null'
if [[ -n $dev ]]; then
    addr=$(ip -j addr show dev "$dev")
    dns=$(resolvectl dns "$dev" 2>/dev/null | sed 's/^[^:]*: *//')
    conn=$(nmcli -g GENERAL.CONNECTION device show "$dev" 2>/dev/null)
    iface=$(jq -n --argjson a "$addr" --arg dev "$dev" --arg gw "$gw" --arg dns "$dns" --arg conn "$conn" \
        --arg speed "$(cat /sys/class/net/$dev/speed 2>/dev/null)" \
        --arg duplex "$(cat /sys/class/net/$dev/duplex 2>/dev/null)" '{
        dev: $dev, connection: $conn, gateway: $gw, mac: $a[0].address,
        speed: ($speed | tonumber? // 0), duplex: $duplex,
        dns: ($dns | split(" ") | map(select(. != ""))),
        ipv4: [$a[0].addr_info[] | select(.family == "inet") | "\(.local)/\(.prefixlen)"],
        ipv6: [$a[0].addr_info[] | select(.family == "inet6" and .scope == "global") | .local]
    }')
fi

# tailscale prints a version-mismatch warning on stderr after upgrades; ignore it
ts=$(tailscale status --json 2>/dev/null | jq '{
    state: .BackendState,
    tailnet: (.CurrentTailnet.Name // ""),
    self: { name: (.Self.DNSName | split(".")[0]), ips: .Self.TailscaleIPs },
    exitNode: ([.Peer[]? | select(.ExitNode) | .DNSName | split(".")[0]][0] // ""),
    peers: [.Peer[]? | {
        name: (.DNSName | split(".")[0]), os: .OS, online: .Online, ip: .TailscaleIPs[0],
        active: .Active, direct: (.CurAddr != ""), relay: .Relay,
        lastSeen: .LastSeen, exitOption: .ExitNodeOption
    }] | sort_by((.online | not), .name)
}' 2>/dev/null)

jq -n --argjson iface "$iface" --argjson ts "${ts:-null}" '{iface: $iface, tailscale: $ts}'
