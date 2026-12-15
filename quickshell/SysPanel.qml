import QtQuick
import Quickshell
import Quickshell.Io

// Dropdown under the cpucat: CPU, GPU, memory and disk stats, refreshed every
// 2 s while open. Click outside or press Esc to close.
Dropdown {
    id: panel
    name: "sysinfo"

    // Only polls while open (the script calls nvidia-smi); graphs cover the last 2 min open.
    property var cpuHist: []
    property var gpuHist: []
    property var prevCpu: null
    property var s: null          // last snapshot
    property real cpuNow: 0
    property var threads: []

    Process {
        id: poll
        command: [Quickshell.shellDir + "/scripts/sysinfo.sh"]
        stdout: StdioCollector {
            onStreamFinished: panel.ingest(this.text)
        }
    }

    Timer {
        interval: 2000
        running: panel.open
        repeat: true
        triggeredOnStart: true
        onTriggered: poll.running = true
    }
    onOpenChanged: if (open) poll.running = true

    function push(arr, v) {
        const a = arr.concat([v]);
        return a.length > 60 ? a.slice(a.length - 60) : a;
    }

    function ingest(text) {
        let d;
        try { d = JSON.parse(text); } catch (e) { return; }
        if (prevCpu && prevCpu.length === d.cpu.length) {
            const use = d.cpu.map((c, i) => {
                const db = c[0] - prevCpu[i][0], dt = c[1] - prevCpu[i][1];
                return dt > 0 ? Math.max(0, Math.min(1, db / dt)) : 0;
            });
            cpuNow = use[0];
            threads = use.slice(1);
            cpuHist = push(cpuHist, use[0]);
        }
        prevCpu = d.cpu;
        gpuHist = push(gpuHist, d.gpu.util / 100);
        s = d;
    }

    function gib(b) { return (b / 1073741824).toFixed(1); }
    function uptime(sec) {
        const d = Math.floor(sec / 86400), h = Math.floor(sec % 86400 / 3600), m = Math.floor(sec % 3600 / 60);
        return (d ? d + "d " : "") + (d || h ? h + "h " : "") + m + "m";
    }
    function shortCpu(m) {
        const x = m.match(/(i\d-\w+|Ryzen \d \w+)/);
        return x ? x[1] : m;
    }

    Column {
        width: parent.width
        spacing: 12
        visible: panel.s !== null

        // ── header ──
        Row {
            spacing: 12
            BarText {
                text: "A"
                font.family: "Waycat"
                font.pixelSize: 34
                color: Theme.mauve
                anchors.verticalCenter: parent.verticalCenter
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                BarText { text: panel.s ? panel.s.host : ""; font.weight: Font.Bold }
                BarText {
                    text: panel.s ? panel.s.kernel + "  ·  up " + panel.uptime(panel.s.up) : ""
                    color: Theme.subtext0; font.pixelSize: 12; font.weight: Font.Medium
                }
            }
        }

        Rectangle { width: parent.width; height: 1; color: Theme.surface0 }

        // ── CPU ──
        Column {
            width: parent.width
            spacing: 8

            Item {
                width: parent.width; height: cpuTitle.implicitHeight
                BarText { id: cpuTitle; text: "  CPU  " ; color: Theme.mauve; font.weight: Font.Bold }
                BarText {
                    anchors.left: cpuTitle.right
                    text: panel.s ? panel.shortCpu(panel.s.model) : ""
                    color: Theme.subtext0
                }
                BarText {
                    anchors.right: parent.right
                    text: panel.s ? " " + panel.s.ctemp + "°C" : ""
                    color: panel.s ? Theme.tempColor(panel.s.ctemp) : Theme.text
                }
            }

            Item {
                width: parent.width; height: 56
                Sparkline {
                    anchors.fill: parent
                    values: panel.cpuHist
                    lineColor: Theme.mauve
                }
                BarText {
                    anchors.right: parent.right; anchors.top: parent.top; anchors.rightMargin: 4
                    text: Math.round(panel.cpuNow * 100) + "%"
                    font.pixelSize: 18; font.weight: Font.Bold
                }
            }

            // per-thread bars
            Row {
                id: threadRow
                width: parent.width
                height: 22
                spacing: 3
                Repeater {
                    model: panel.threads
                    Rectangle {
                        required property real modelData
                        width: (threadRow.width - threadRow.spacing * (panel.threads.length - 1)) / panel.threads.length
                        height: threadRow.height
                        color: Theme.surface0
                        Rectangle {
                            anchors.bottom: parent.bottom
                            width: parent.width
                            height: Math.max(1, parent.height * modelData)
                            color: modelData > 0.85 ? Theme.red : modelData > 0.5 ? Theme.peach : Theme.mauve
                            Behavior on height { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                        }
                    }
                }
            }

            Item {
                width: parent.width; height: loadText.implicitHeight
                BarText {
                    id: loadText
                    text: panel.s ? "load  " + panel.s.load.map(v => v.toFixed(2)).join("  ") : ""
                    color: Theme.subtext0; font.pixelSize: 12
                }
                BarText {
                    anchors.right: parent.right
                    text: panel.s ? (panel.s.mhz / 1000).toFixed(2) + " GHz" : ""
                    color: Theme.subtext0; font.pixelSize: 12
                }
            }
        }

        Rectangle { width: parent.width; height: 1; color: Theme.surface0 }

        // ── GPU ──
        Column {
            width: parent.width
            spacing: 8

            Item {
                width: parent.width; height: gpuTitle.implicitHeight
                BarText { id: gpuTitle; text: "\u{f08ae}  GPU  "; color: Theme.green; font.weight: Font.Bold }
                BarText {
                    anchors.left: gpuTitle.right
                    text: panel.s ? panel.s.gpu.name.replace(/^NVIDIA (GeForce )?/, "") : ""
                    color: Theme.subtext0
                }
                BarText {
                    anchors.right: parent.right
                    text: panel.s ? " " + panel.s.gpu.temp + "°C" : ""
                    color: panel.s ? Theme.tempColor(panel.s.gpu.temp) : Theme.text
                }
            }

            Item {
                width: parent.width; height: 40
                Sparkline {
                    anchors.fill: parent
                    values: panel.gpuHist
                    lineColor: Theme.green
                }
                BarText {
                    anchors.right: parent.right; anchors.top: parent.top; anchors.rightMargin: 4
                    text: panel.s ? panel.s.gpu.util + "%" : ""
                    font.pixelSize: 18; font.weight: Font.Bold
                }
            }

            StatBar {
                width: parent.width
                label: "VRAM"
                value: panel.s ? (panel.s.gpu.memUsed / 1024).toFixed(1) + " / " + (panel.s.gpu.memTotal / 1024).toFixed(1) + " GiB" : ""
                fraction: panel.s && panel.s.gpu.memTotal ? panel.s.gpu.memUsed / panel.s.gpu.memTotal : 0
                barColor: Theme.green
            }

            Item {
                width: parent.width; height: pw.implicitHeight
                BarText {
                    id: pw
                    text: panel.s ? " " + Math.round(panel.s.gpu.power) + " W" : ""
                    color: Theme.subtext0; font.pixelSize: 12
                }
                BarText {
                    anchors.right: parent.right
                    text: panel.s ? "\u{f0210} fan " + panel.s.gpu.fan + "%" : ""
                    color: Theme.subtext0; font.pixelSize: 12
                }
            }
        }

        Rectangle { width: parent.width; height: 1; color: Theme.surface0 }

        // ── memory & disk ──
        StatBar {
            width: parent.width
            readonly property var m: panel.s ? panel.s.mem : [1, 1, 0, 0]
            label: "\u{f035b}  Memory"
            value: panel.gib(m[0] - m[1]) + " / " + panel.gib(m[0]) + " GiB"
            fraction: (m[0] - m[1]) / m[0]
            barColor: Theme.blue
        }
        StatBar {
            width: parent.width
            readonly property var m: panel.s ? panel.s.mem : [1, 1, 0, 0]
            visible: m[2] > 0
            label: "\u{f04cd}  Swap"
            value: panel.gib(m[2] - m[3]) + " / " + panel.gib(m[2]) + " GiB"
            fraction: m[2] > 0 ? (m[2] - m[3]) / m[2] : 0
            barColor: Theme.teal
        }
        StatBar {
            width: parent.width
            readonly property var d: panel.s ? panel.s.disk : [0, 1]
            label: "\u{f02ca}  Disk /" + (panel.s ? "  ·  " + panel.s.nvme + "°C" : "")
            value: Math.round(d[0] / 1e9) + " / " + Math.round(d[1] / 1e9) + " GB"
            fraction: d[0] / d[1]
            barColor: Theme.peach
        }
    }
}
