pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// System stats, polled every 2 s. Stops while windows cover the desktop
// (the skins are hidden then anyway, and it keeps the iGPU idle).
Singleton {
    id: s

    readonly property int historyLen: 40
    readonly property bool covered: !!Hyprland.focusedWorkspace && !!Hyprland.focusedWorkspace.toplevels
        && Hyprland.focusedWorkspace.toplevels.values.length > 0
    property bool forceRun: false

    property real cpu: 0
    property real mem: 0
    property real memUsedGb: 0
    property real memTotalGb: 0
    property real gpu: 0
    property real cpuTemp: 0
    property real gpuTemp: 0
    property real disk: 0
    property real diskUsedGb: 0
    property real diskTotalGb: 0
    property real down: 0     // bytes/s
    property real up: 0
    property int ping: -1     // ms, -1 = unreachable / unknown
    property var pingHist: []
    property var cpuHist: []
    property var memHist: []
    property var gpuHist: []
    property var downHist: []
    property var upHist: []

    property string gpuPath: ""
    property string igpuRc6Path: ""
    property string nvStatusPath: ""
    property string cpuTempPath: ""
    property string gpuTempPath: ""
    property bool _sensorsReady: false

    property var _cpuPrev: null
    property var _igpuPrev: null
    property var _netPrev: null
    property real _netPrevT: 0

    function push(arr, v) {
        let a = arr.slice(arr.length >= s.historyLen ? 1 : 0);
        a.push(v);
        return a;
    }

    function fmtRate(b) {
        if (b >= 1048576) return (b / 1048576).toFixed(1) + " MB/s";
        if (b >= 1024) return Math.round(b / 1024) + " KB/s";
        return Math.round(b) + " B/s";
    }

    function parseSample(text) {
        let memTotal = 0, memAvail = 0;
        let rx = 0, tx = 0, hasNet = false;
        let amdGpu = -1, igpuBusy = -1, nvUtil = -1, nvTemp = -1;
        let cpuT = -1, hwGpuT = -1;

        for (let line of text.split("\n")) {
            if (line.startsWith("stat:")) {
                let f = line.slice(5).trim().split(/\s+/).slice(1).map(Number);
                if (f.length >= 4) {
                    let idle = f[3] + (f[4] || 0), total = f.reduce((a, b) => a + b, 0);
                    if (s._cpuPrev) {
                        let dt = total - s._cpuPrev.t, di = idle - s._cpuPrev.i;
                        s.cpu = dt > 0 ? Math.max(0, Math.min(1, 1 - di / dt)) : 0;
                    }
                    s._cpuPrev = { t: total, i: idle };
                }
            } else if (line.startsWith("mem:")) {
                let p = line.slice(4).trim().split(/\s+/);
                if (p[0] === "MemTotal:") memTotal = Number(p[1]);
                else if (p[0] === "MemAvailable:") memAvail = Number(p[1]);
            } else if (line.startsWith("net:")) {
                let p = line.slice(4).trim().split(/[:\s]+/);
                if (p.length >= 10 && p[0] !== "lo" && !p[0].startsWith("tailscale")) {
                    rx += Number(p[1]); tx += Number(p[9]); hasNet = true;
                }
            } else if (line.startsWith("gpu:")) {
                let v = parseFloat(line.slice(4));
                if (!isNaN(v)) amdGpu = Math.max(0, Math.min(1, v / 100));
            } else if (line.startsWith("rc6:")) {
                let p = line.slice(4).trim().split(/\s+/).map(Number);
                if (p.length === 2 && !isNaN(p[0]) && !isNaN(p[1])) {
                    if (s._igpuPrev) {
                        let dt = p[0] - s._igpuPrev.t, dr = p[1] - s._igpuPrev.r;
                        if (dt > 0) igpuBusy = Math.max(0, Math.min(1, 1 - dr / dt));
                    }
                    s._igpuPrev = { t: p[0], r: p[1] };
                }
            } else if (line.startsWith("nv:")) {
                let p = line.slice(3).split(",").map(x => parseFloat(x.trim()));
                if (p.length >= 2) {
                    if (!isNaN(p[0])) nvUtil = Math.max(0, Math.min(1, p[0] / 100));
                    if (!isNaN(p[1])) nvTemp = p[1];
                }
            } else if (line.startsWith("cputemp:")) {
                let v = parseFloat(line.slice(8));
                if (!isNaN(v)) cpuT = v / 1000;
            } else if (line.startsWith("gputemp:")) {
                let v = parseFloat(line.slice(8));
                if (!isNaN(v)) hwGpuT = v / 1000;
            }
        }

        if (memTotal > 0) {
            s.memTotalGb = memTotal / 1048576;
            s.memUsedGb = (memTotal - memAvail) / 1048576;
            s.mem = (memTotal - memAvail) / memTotal;
        }

        if (hasNet) {
            let now = Date.now();
            if (s._netPrev) {
                let dt = (now - s._netPrevT) / 1000;
                if (dt > 0) {
                    s.down = Math.max(0, (rx - s._netPrev.rx) / dt);
                    s.up = Math.max(0, (tx - s._netPrev.tx) / dt);
                }
            }
            s._netPrev = { rx: rx, tx: tx };
            s._netPrevT = now;
        }

        if (amdGpu >= 0) s.gpu = amdGpu;
        else if (nvUtil >= 0 || igpuBusy >= 0) s.gpu = Math.max(nvUtil >= 0 ? nvUtil : 0, igpuBusy >= 0 ? igpuBusy : 0);

        if (cpuT >= 0) s.cpuTemp = cpuT;
        if (nvTemp >= 0) s.gpuTemp = nvTemp;
        else if (hwGpuT >= 0) s.gpuTemp = hwGpuT;

        s.cpuHist = s.push(s.cpuHist, s.cpu);
        s.memHist = s.push(s.memHist, s.mem);
        s.gpuHist = s.push(s.gpuHist, s.gpu);
        s.downHist = s.push(s.downHist, s.down);
        s.upHist = s.push(s.upHist, s.up);
    }

    function tick() {
        if (!s._sensorsReady || pollProc.running) return;
        pollProc.command = [
            "sh", "-c",
            'echo "stat:$(head -n1 /proc/stat)"; ' +
            'awk \'/^(MemTotal|MemAvailable):/ {print "mem:"$1" "$2}\' /proc/meminfo; ' +
            'awk \'NR>2 {print "net:"$0}\' /proc/net/dev; ' +
            '[ -n "$1" ] && [ -r "$1" ] && echo "gpu:$(cat "$1")"; ' +
            '[ -n "$2" ] && [ -r "$2" ] && echo "rc6:$(date +%s%3N) $(cat "$2")"; ' +
            'if [ -n "$3" ] && [ "$(cat "$3" 2>/dev/null)" = "active" ] && command -v nvidia-smi >/dev/null 2>&1; then ' +
            'nv=$(nvidia-smi --query-gpu=utilization.gpu,temperature.gpu --format=csv,noheader,nounits 2>/dev/null | head -n1); ' +
            '[ -n "$nv" ] && echo "nv:$nv"; fi; ' +
            '[ -n "$4" ] && [ -r "$4" ] && echo "cputemp:$(cat "$4")"; ' +
            '[ -n "$5" ] && [ -r "$5" ] && echo "gputemp:$(cat "$5")"',
            "sh", s.gpuPath, s.igpuRc6Path, s.nvStatusPath, s.cpuTempPath, s.gpuTempPath
        ];
        pollProc.running = true;
    }

    Process {
        id: pollProc
        stdout: StdioCollector {
            onStreamFinished: s.parseSample(text)
        }
    }

    // When returning to an uncovered desktop, take a fresh baseline and sample 350 ms later so CPU/GPU load are immediate
    onCoveredChanged: {
        if (covered) {
            s._cpuPrev = null;
            s._igpuPrev = null;
            s._netPrev = null;
            quickSample.stop();
        } else {
            s.tick();
            quickSample.restart();
        }
    }
    Timer { id: quickSample; interval: 350; onTriggered: if (!s.covered || s.forceRun) s.tick() }

    Timer {
        interval: 2000
        repeat: true
        triggeredOnStart: true
        running: (!s.covered || s.forceRun) && s._sensorsReady
        onTriggered: s.tick()
    }

    // Discover DRM GPU and hwmon sensor paths once
    Process {
        running: true
        command: ["sh", "-c",
            "for f in /sys/class/drm/card*/device/gpu_busy_percent; do [ -r \"$f\" ] && echo gpu=$f && break; done;" +
            "for f in /sys/class/drm/card*/device/drm/card*/gt/gt0/rc6_residency_ms; do [ -r \"$f\" ] && echo rc6=$f && break; done;" +
            "for c in /sys/class/drm/card[0-9]; do [ \"$(cat $c/device/vendor 2>/dev/null)\" = \"0x10de\" ] && [ -r \"$c/device/power/runtime_status\" ] && echo nv=$c/device/power/runtime_status && break; done;" +
            "for h in /sys/class/hwmon/hwmon*; do n=$(cat $h/name 2>/dev/null); " +
            "case $n in " +
            "k10temp|coretemp|zenpower) [ -r \"$h/temp1_input\" ] && echo cpu=$h/temp1_input;; " +
            "amdgpu) [ -r \"$h/temp1_input\" ] && echo gputemp=$h/temp1_input;; " +
            "alienware_wmi) for t in $h/temp*_input; do [ \"$(cat ${t%_input}_label 2>/dev/null)\" = \"GPU\" ] && echo gputemp_fb=$t; done;; " +
            "dell_ddv) for t in $h/temp*_input; do [ \"$(cat ${t%_input}_label 2>/dev/null)\" = \"Video\" ] && echo gputemp_fb2=$t; done;; " +
            "esac; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                let fb1 = "", fb2 = "";
                for (let line of text.trim().split("\n")) {
                    let i = line.indexOf("=");
                    if (i < 0) continue;
                    let k = line.slice(0, i), v = line.slice(i + 1);
                    if (k === "gpu" && s.gpuPath === "") s.gpuPath = v;
                    else if (k === "rc6" && s.igpuRc6Path === "") s.igpuRc6Path = v;
                    else if (k === "nv" && s.nvStatusPath === "") s.nvStatusPath = v;
                    else if (k === "cpu" && s.cpuTempPath === "") s.cpuTempPath = v;
                    else if (k === "gputemp" && s.gpuTempPath === "") s.gpuTempPath = v;
                    else if (k === "gputemp_fb" && fb1 === "") fb1 = v;
                    else if (k === "gputemp_fb2" && fb2 === "") fb2 = v;
                }
                if (s.gpuTempPath === "") s.gpuTempPath = fb1 || fb2;
                s._sensorsReady = true;
                s.tick();
                if (!s.covered || s.forceRun) quickSample.restart();
            }
        }
    }
    Timer {
        interval: 5000
        repeat: true
        running: s._sensorsReady && s.covered && !s.forceRun
        onTriggered: s.tick()
    }

    // latency to 1.1.1.1 every 5 s (same helper as Serpantinum's ping tile)
    Process {
        id: pingProc
        command: ["sh", "-c", "$HOME/.local/bin/ping-ms"]
        stdout: StdioCollector {
            onStreamFinished: {
                let v = parseInt(text.trim());
                s.ping = isNaN(v) ? -1 : v;
                s.pingHist = s.push(s.pingHist, Math.max(0, s.ping));
            }
        }
    }
    Timer {
        interval: 5000
        repeat: true
        triggeredOnStart: true
        running: !s.covered || s.forceRun
        onTriggered: if (!pingProc.running) pingProc.running = true
    }

    // disk usage of / every minute (binary GiB to match df -h and RAM units)
    Process {
        id: dfProc
        command: ["df", "-B1", "--output=size,used", "/"]
        stdout: StdioCollector {
            onStreamFinished: {
                let p = text.trim().split("\n").pop().trim().split(/\s+/).map(Number);
                if (p.length === 2 && p[0] > 0) {
                    s.diskTotalGb = p[0] / 1073741824;
                    s.diskUsedGb = p[1] / 1073741824;
                    s.disk = p[1] / p[0];
                }
            }
        }
    }
    Timer { interval: 60000; repeat: true; running: true; triggeredOnStart: true; onTriggered: dfProc.running = true }
}
