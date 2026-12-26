import QtQuick
import Quickshell.Io
import "Pix.js" as Pix

// Lock face overlay: keeps the Kirby bedroom theme when kirby-1-wallsflow-com is active,
// and switches to a sleek dark cyan/violet pixel HUD when a custom wallpaper (like the cyberpunk skyline) is set.
Item {
    id: l
    required property var screenRoot
    readonly property var input: pw.input
    readonly property var ui: screenRoot.lockUI
    readonly property bool typing: screenRoot.inputActive
    readonly property bool kirby: String(screenRoot.backgroundPath).indexOf("kirby-1-wallsflow-com") >= 0
    readonly property real u: kirby ? Math.max(width / 360, height / 225) : Math.min(width / 400, height / 225)
    readonly property int n: pw.input ? pw.input.text.length : 0
    readonly property date now: DateTime.now
    anchors.fill: parent

    // Adaptive palette: Rhodochrosite pink for Kirby, Cyber Night slate/cyan/violet for custom wallpapers
    readonly property color pBase:   kirby ? Cute.base    : Qt.alpha("#111526", 0.92)
    readonly property color pCrust:  kirby ? Cute.crust   : "#090c18"
    readonly property color pLine:   kirby ? Cute.pink    : "#4de6f0"
    readonly property color pAccent: kirby ? Cute.accent  : "#ff5e7e"
    readonly property color pAlt:    kirby ? Cute.mauve   : "#8b7cf6"
    readonly property color pOk:     "#5ef2c8"
    readonly property color pText:   kirby ? Cute.text    : "#e8f1ff"
    readonly property color pSub:    kirby ? Cute.subtext : "#8c9bc2"

    property bool caps: false
    FileView { id: capsFile; path: l.capsPath; printErrors: false; onLoaded: l.caps = text().trim() !== "0" }
    property string capsPath: ""
    Process { running: true; command: ["sh", "-c", "ls -d /sys/class/leds/*capslock/brightness | head -1"]; stdout: StdioCollector { onStreamFinished: l.capsPath = text.trim() } }
    Timer { interval: 400; repeat: true; running: l.typing && l.capsPath !== ""; triggeredOnStart: true; onTriggered: capsFile.reload() }

    // ---- pixel-grid clock (Kirby star window, or centered in open night sky for cyberpunk/custom wallpapers)
    Item {
        id: room
        width: 400; height: 225
        anchors.centerIn: parent
        scale: l.u

        component Art: Canvas {
            id: a
            property int aw: 10
            property int ah: 10
            property var draw: (g, p) => {}
            readonly property int k: Math.max(1, Math.round(l.u))
            width: aw * k; height: ah * k
            scale: 1 / k; transformOrigin: Item.TopLeft
            onKChanged: requestPaint()
            function box(g, x, y, w, h, c) { g.fillStyle = String(c); g.fillRect(x * k, y * k, w * k, h * k); }
            function word(g, x, y, s, c) { for (let ch of s) { let f = l.font[ch] || l.font[" "]; for (let j = 0; j < 5; j++) for (let i = 0; i < f[j].length; i++) if (f[j][i] === "#") box(g, x + i, y + j, 1, 1, c); x += f[0].length + 1; } }
            function wide(s) { let w = 0; for (let ch of s) w += (l.font[ch] || l.font[" "])[0].length + 1; return w - 1; }
            onPaint: { let g = getContext("2d"); if (!g) return; g.reset(); draw(g, a); }
        }

        Art {
            id: sky
            readonly property string t: Qt.formatTime(l.now, "HHmm")
            readonly property string d: l.now.toLocaleDateString(Qt.locale("en_US"), "ddd d MMM").toUpperCase()
            readonly property bool kMode: l.kirby
            onTChanged: requestPaint()
            onDChanged: requestPaint()
            onKModeChanged: requestPaint()
            x: l.kirby ? 126 - 28 : 171
            y: l.kirby ? 54 : 14
            aw: 57; ah: 28
            function digit(g, x, y, ch, c) {
                let X = [0, 3, 7, 10], Y = [0, 3, 7, 10, 14, 17], f = l.font[ch], on = (i, j) => j >= 0 && j < 5 && i >= 0 && i < 3 && f[j][i] === "#";
                for (let j = 0; j < 5; j++) for (let i = 0; i < 3; i++) {
                    if (!on(i, j)) continue;
                    for (let py = Y[j]; py < Y[j + 1]; py++) for (let px = X[i]; px < X[i + 1]; px++) {
                        let lft = px === X[i] && !on(i - 1, j), r = px === X[i + 1] - 1 && !on(i + 1, j), tp = py === Y[j] && !on(i, j - 1), b = py === Y[j + 1] - 1 && !on(i, j + 1);
                        if (!((lft || r) && (tp || b))) sky.box(g, x + px, y + py, 1, 1, c);
                    }
                }
            }
            draw: (g, p) => {
                let outC = l.kirby ? "#1f3f78" : "#090c18";
                let digC = l.kirby ? "#fff6c0" : "#e8f1ff";
                let datC = l.kirby ? "#fff6c0" : "#4de6f0";
                for (let [ox, oy, c] of [[0, 1, 1], [2, 1, 1], [1, 0, 1], [1, 2, 1], [2, 2, 1], [0, 0, 1], [2, 0, 1], [0, 2, 1], [1, 1, 0]]) {
                    let col = c ? outC : digC;
                    for (let i = 0; i < 4; i++) sky.digit(g, [1, 13, 32, 44][i] + ox - 1, oy, sky.t[i], col);
                    for (let y of [4, 10]) p.box(g, 26 + ox - 1, y + oy, 3, 3, col);
                    p.word(g, Math.round((56 - p.wide(sky.d)) / 2) + ox, 21 + oy, sky.d, c ? outC : datC);
                }
            }
        }
        Rectangle {
            id: tv
            property int page: 0
            visible: l.kirby && (page > 0 || l.typing)
            x: 293; y: 75; width: 30; height: 25; color: "#1c1440"
            Timer { interval: tv.page ? 2600 : 3400; repeat: true; running: l.visible && l.kirby && !l.typing && !l.screenRoot.isPlayingIntro; onTriggered: tv.page = (tv.page + 1) % 3 }
            onPageChanged: hint.requestPaint()
            Art {
                id: hint
                readonly property string bat: l.screenRoot.root.batPercent
                readonly property bool typing: l.typing
                onBatChanged: requestPaint()
                onTypingChanged: requestPaint()
                aw: 30; ah: 25
                draw: (g, p) => {
                    for (let y = 1; y < 25; y += 2) p.box(g, 0, y, 30, 1, "#241b4e");
                    let say = l.typing ? ["HI!"] : tv.page === 2 ? [hint.bat] : ["PRESS", "ANY", "KEY"], y = Math.floor((25 - say.length * 7 + 2) / 2);
                    if (say[0] === hint.bat && !l.typing) {
                        p.box(g, 6, 5, 17, 8, "#62d6a4"); p.box(g, 7, 6, 15, 6, "#1c1440"); p.box(g, 23, 7, 1, 4, "#62d6a4");
                        p.box(g, 8, 7, Math.max(1, Math.round(13 * l.screenRoot.root.batCap / 100)), 4, l.screenRoot.root.batCap > 20 ? "#62d6a4" : "#ff5f7e"); y = 16;
                    }
                    say.forEach((s, i) => p.word(g, Math.floor((30 - p.wide(s)) / 2), y + i * 7, s, i === 0 && say.length > 1 ? "#ff8fc0" : "#ffe9a8"));
                }
            }
        }
    }

    // ---- prompt text
    readonly property string speech: {
        let r = screenRoot.root;
        if (!kirby) {
            if (ui.lockedOut) return "LOCKED OUT · WAIT A MOMENT";
            if (screenRoot.isUnlocking || ui.fpState === "success") return "ACCESS GRANTED";
            if (ui.authenticating) return "VERIFYING...";
            if (caps) return "CAPS LOCK IS ON";
            if (!r.isCharging && r.batCap > 0 && r.batCap <= 15 && !ui.failed) return "BATTERY LOW (" + r.batPercent + ") · PLUG IN";
            if (ui.failed || ui.fpState === "failed") return "ACCESS DENIED · TRY AGAIN";
            return r.fingerprintAvailable ? "PASSWORD OR FINGERPRINT" : "ENTER PASSWORD";
        }
        if (ui.lockedOut) return "too many tries... let's wait a bit";
        if (screenRoot.isUnlocking || ui.fpState === "success") return "yay, it's you!";
        if (ui.authenticating) return "let me check...";
        if (caps) return "psst, caps lock is on!";
        if (!r.isCharging && r.batCap > 0 && r.batCap <= 15 && !ui.failed) return "my battery is low... plug me in soon?";
        if (ui.failed || ui.fpState === "failed") return "hmm, that's not it. try again?";
        return r.fingerprintAvailable ? "welcome back! password or finger?" : "welcome back! what's the password?";
    }
    property int said: 0
    onSpeechChanged: said = 0
    onTypingChanged: if (typing) said = 0
    Timer { interval: l.kirby ? 28 : 16; repeat: true; running: l.typing && l.said < l.speech.length; onTriggered: l.said++ }

    // ---- password dialog box
    Item {
        id: box
        readonly property real s: l.height / 900
        width: 760; height: 152
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: shake.x
        y: l.height - (height + 36) * s + (1 - l.screenRoot.centerReveal) * 60 * s
        scale: s; transformOrigin: Item.Top
        opacity: Math.min(1, l.screenRoot.centerReveal)
        visible: opacity > 0.01
        transform: Scale { origin.x: 380; origin.y: 76; yScale: l.screenRoot.isUnlocking ? l.screenRoot.foldScaleY : 1 }

        QtObject { id: shake; property real x: 0 }
        SequentialAnimation { id: shaking; loops: 3
            PropertyAction { target: shake; property: "x"; value: -12 } PauseAnimation { duration: 45 }
            PropertyAction { target: shake; property: "x"; value: 12 } PauseAnimation { duration: 45 }
            PropertyAction { target: shake; property: "x"; value: 0 } }

        // Kirby bunny mascot (Kirby wallpaper only)
        Item {
            id: bun
            visible: l.kirby
            property real hop: 0
            property int shakes: 0
            property int joy: 0
            property bool sweat: false
            readonly property bool glad: l.screenRoot.isUnlocking || l.ui.fpState === "success"
            x: 590 + (shakes > 0 ? (shakes % 2 ? -5 : 5) : 0); y: -44 + (l.n && !l.ui.failed ? 4 : 0) - Math.round(hop * (joy > 0 ? 34 : 14)); width: 80; height: 60
            PixSprite { x: 12; y: -36; art: "ear"; c: 4; body: Cute.pink; rotation: bun.hop > 0.5 ? -8 : 0; transformOrigin: Item.Bottom }
            PixSprite { x: 48; y: -36; art: "ear"; c: 4; body: Cute.pink; rotation: bun.hop > 0.5 ? 8 : 0; transformOrigin: Item.Bottom }
            PixSprite { art: "bunny"; c: 4; body: Cute.pink; alive: l.typing; mood: bun.glad ? "happy" : l.ui.failed || bun.sweat ? "sleepy" : l.n ? "sleepy" : "awake" }
            Item {
                visible: bun.sweat; x: 66; y: 2 + (dropT.on ? 4 : 0)
                Rectangle { x: 2; width: 4; height: 4; color: "#bfe6ff" } Rectangle { y: 4; width: 8; height: 8; color: "#bfe6ff" } Rectangle { x: 2; y: 6; width: 2; height: 2; color: "#ffffff" }
                Timer { id: dropT; property bool on: false; running: bun.sweat; repeat: true; interval: 260; onTriggered: on = !on }
            }
            Repeater {
                model: l.kirby && bun.glad ? 4 : 0
                PixSprite {
                    required property int index
                    property real t: 0
                    art: "heart"; c: 3; body: [Cute.accent, Cute.pink, Cute.mauve, Cute.butter][index]; accent: body
                    x: 4 + index * 20; y: -20 - t * 70 - (index % 2) * 10; opacity: 1 - t
                    NumberAnimation on t { from: 0; to: 1; duration: 1000 + index * 160; loops: Animation.Infinite }
                }
            }
            SequentialAnimation on hop {
                id: hopSeq; running: false
                NumberAnimation { to: 1; duration: bun.joy > 0 ? 200 : 70; easing.type: Easing.OutQuad }
                NumberAnimation { to: 0; duration: bun.joy > 0 ? 220 : 90; easing.type: Easing.InQuad }
                onFinished: if (bun.joy > 0 && --bun.joy > 0) hopSeq.restart()
            }
            Timer { running: bun.shakes > 0; interval: 90; repeat: true; onTriggered: bun.shakes-- }
            Timer { id: sweatT; interval: 1600; onTriggered: bun.sweat = false }
            property int lastN: 0
            Connections {
                target: l
                function onNChanged() { if (l.kirby && l.n > bun.lastN && bun.joy === 0) hopSeq.restart(); bun.lastN = l.n; }
            }
            onGladChanged: if (l.kirby && glad) { joy = 3; hopSeq.restart(); }
            function oops() { if (l.kirby) { shakes = 6; sweat = true; sweatT.restart(); } }
        }

        // Playing media badge
        Item {
            id: song
            readonly property var p: l.screenRoot.player
            visible: !!l.screenRoot.isMediaActive && !!p
            z: 3
            readonly property real space: (l.kirby ? 572 : 736) - (nameTag.x + nameTag.width + 12)
            x: (l.kirby ? 572 : 736) - width; y: -16; width: Math.max(0, Math.min(340, songText.implicitWidth + 74, song.space)); height: 32
            clip: true
            PixBox { anchors.fill: parent; radius: 8; color: l.pAlt }
            PixSprite { id: note; x: 10; y: 6 - (bounce.on && song.p && song.p.isPlaying ? 3 : 0); art: "note"; c: 2; body: l.pCrust; accent: l.pCrust }
            Timer { id: bounce; property bool on: false; running: song.visible && l.visible; repeat: true; interval: 420; onTriggered: on = !on }
            Text { id: songText; x: 34; width: song.width - 74; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; textFormat: Text.PlainText
                text: song.p ? song.p.trackTitle + (song.p.trackArtist ? "  ·  " + song.p.trackArtist : "") : ""; color: l.pCrust; font { family: Cute.font; pixelSize: 16 } }
            Item {
                anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } width: 26; height: 24
                PixBox { anchors.fill: parent; radius: 6; color: pm.containsMouse ? l.pCrust : Qt.alpha(l.pCrust, 0.75) }
                Row { anchors.centerIn: parent; spacing: 3; visible: !!song.p && song.p.isPlaying
                    Rectangle { width: 4; height: 12; color: l.pAlt } Rectangle { width: 4; height: 12; color: l.pAlt } }
                Canvas { anchors.centerIn: parent; width: 10; height: 12; visible: !song.p || !song.p.isPlaying
                    onPaint: { let g = getContext("2d"); g.fillStyle = String(l.pAlt); for (let y = 0; y < 6; y++) { g.fillRect(0, y * 2, Math.min(y, 5 - y) * 2 + 4, 2); } } }
                MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { if (song.p && song.p.canTogglePlaying) song.p.togglePlaying(); l.screenRoot.restoreFocus(); } }
            }
        }
        PixBox { x: 0; y: 8; width: 760; height: 152; radius: 20; color: Qt.alpha("#000000", 0.45) }
        PixBox {
            anchors.fill: parent; radius: 20; color: l.pBase
            line: l.ui.failed ? l.pAccent : (l.screenRoot.isUnlocking && !l.kirby ? l.pOk : l.pLine)
        }
        PixBox {
            x: 8; y: 8; width: 744; height: 136; radius: 12; color: "transparent"
            line: Qt.alpha(l.kirby ? l.pAccent : l.pAlt, 0.35)
        }

        // Avatar / cyber lock badge
        Rectangle {
            x: 24; y: 24; width: 104; height: 104
            color: l.ui.failed ? l.pAccent : (l.screenRoot.isUnlocking && !l.kirby ? l.pOk : (l.kirby ? l.pAccent : l.pLine))
            Rectangle { x: 4; y: 4; width: 96; height: 96; color: l.pCrust }
            Image {
                visible: l.screenRoot.faceIconPath !== ""
                x: 4; y: 4; width: 96; height: 96; source: l.screenRoot.faceIconPath
                sourceSize: Qt.size(48, 48); fillMode: Image.PreserveAspectCrop; smooth: false; mipmap: false
            }
            Canvas {
                visible: !l.kirby && l.screenRoot.faceIconPath === ""
                anchors.centerIn: parent
                width: 52; height: 52
                readonly property color glyphCol: l.ui.failed ? l.pAccent : (l.screenRoot.isUnlocking ? l.pOk : l.pLine)
                onGlyphColChanged: requestPaint()
                onPaint: {
                    let g = getContext("2d"); g.reset();
                    let rows = Pix.icons["󰌾"] || [];
                    g.fillStyle = String(glyphCol);
                    for (let y = 0; y < rows.length; y++)
                        for (let x = 0; x < rows[y].length; x++)
                            if (rows[y][x] === "#") g.fillRect(x * 4, y * 4, 4, 4);
                }
            }
        }
        Item {
            id: nameTag
            x: 148; y: -16; width: tag.implicitWidth + 32; height: 32
            PixBox { anchors.fill: parent; radius: 8; color: l.pLine }
            Text { id: tag; anchors.centerIn: parent; text: l.screenRoot.currentUser; color: l.pCrust; font { family: Cute.font; pixelSize: 20 } }
        }
        Text {
            x: 150; y: 30; text: l.speech.slice(0, l.said)
            color: l.ui.failed ? l.pAccent : (l.screenRoot.isUnlocking && !l.kirby ? l.pOk : l.pText)
            font { family: Cute.font; pixelSize: 24 }
        }

        PixBox {
            x: 148; y: 76; width: 588; height: 52; radius: 12; color: l.pCrust
            line: l.ui.failed ? l.pAccent : (l.screenRoot.isUnlocking && !l.kirby ? l.pOk : Qt.alpha(l.pLine, l.n ? 0.85 : 0.4))
        }
        Row {
            id: glyphs
            x: 166; y: 92; spacing: 8
            Repeater {
                model: Math.min(l.screenRoot.root.fingerprintAvailable ? 16 : 18, l.n)
                Item {
                    id: h
                    required property int index
                    width: 21; height: 21
                    property real dy: -8
                    Timer { interval: 70; running: true; onTriggered: h.dy = 0 }
                    SequentialAnimation on dy {
                        running: l.ui.authenticating; loops: Animation.Infinite
                        PauseAnimation { duration: 60 + h.index * 60 }
                        PropertyAction { value: -4 }
                        PauseAnimation { duration: 120 }
                        PropertyAction { value: 0 }
                        PauseAnimation { duration: 600 - h.index * 30 }
                    }
                    // Hearts in Kirby mode
                    PixSprite {
                        visible: l.kirby
                        y: h.dy
                        art: "heart"; c: 3; body: [Cute.accent, Cute.pink, Cute.mauve][h.index % 3]; accent: body
                    }
                    // Pixel cyber nodes (diamonds) in Cyberpunk / custom mode
                    Canvas {
                        visible: !l.kirby
                        y: h.dy + 3
                        width: 15; height: 15
                        readonly property color nodeCol: l.ui.failed ? l.pAccent : [l.pLine, l.pAlt, "#e8f1ff"][h.index % 3]
                        onNodeColChanged: requestPaint()
                        onPaint: {
                            let g = getContext("2d"); g.reset();
                            let d = ["..#..", ".###.", "#####", ".###.", "..#.."];
                            g.fillStyle = String(nodeCol);
                            for (let py = 0; py < 5; py++)
                                for (let px = 0; px < 5; px++)
                                    if (d[py][px] === "#") g.fillRect(px * 3, py * 3, 3, 3);
                            g.fillStyle = "#ffffff";
                            g.fillRect(6, 6, 3, 3);
                        }
                    }
                }
            }
        }
        Text { visible: l.n > 18; x: l.screenRoot.root.fingerprintAvailable ? 652 : 692; y: 88; text: "+" + (l.n - 18); color: l.pSub; font { family: Cute.font; pixelSize: 20 } }
        Item {
            id: fp
            readonly property string st: l.ui.fpState || ""
            visible: !!l.screenRoot.root.fingerprintAvailable || st === "success" || st === "failed"
            x: 694 + (fpShake.running ? fpShake.dx : 0); y: 82; width: 32; height: 40
            property real glow: 0.6
            SequentialAnimation on glow { running: fp.visible && fp.st === "ready" && l.visible; loops: Animation.Infinite
                NumberAnimation { to: 1; duration: 700 } NumberAnimation { to: 0.45; duration: 700 } }
            readonly property color ink: st === "success" ? l.pOk : st === "failed" ? l.pAccent : st === "blocked" ? l.pSub : l.pLine
            opacity: st === "ready" ? glow : 1
            Repeater {
                model: ["..####..", ".#....#.", "#..##..#", "#.#..#.#", "#.#..#.#", "#.#.##.#", "..#.#..#", ".#..#.#.", "..#.#..."].join("").split("")
                Rectangle { required property string modelData; required property int index; visible: modelData === "#"; x: (index % 8) * 4; y: Math.floor(index / 8) * 4 + 2; width: 4; height: 4; color: fp.ink }
            }
            SequentialAnimation { id: fpShake; property real dx: 0; loops: 2
                NumberAnimation { target: fpShake; property: "dx"; to: -4; duration: 50 } NumberAnimation { target: fpShake; property: "dx"; to: 4; duration: 80 } NumberAnimation { target: fpShake; property: "dx"; to: 0; duration: 50 } }
            onStChanged: if (st === "failed") { fpShake.restart(); bun.oops(); }
        }
        Rectangle {
            property bool on: true
            visible: on && !l.ui.authenticating && l.n <= 18
            x: 166 + glyphs.width + (l.n ? 8 : 0); y: 90; width: 12; height: 24; color: l.pLine
            Timer { interval: 500; repeat: true; running: l.typing; onTriggered: parent.on = !parent.on }
        }
    }

    // ---- idle screen before typing: Kirby bunny & song (Kirby) OR sleek Cyberpunk HUD prompt + battery + song
    Item {
        id: idle
        readonly property real s: l.height / 900
        visible: opacity > 0.01
        opacity: l.screenRoot.isPlayingIntro || l.screenRoot.isUnlocking ? 0 : 1 - Math.min(1, l.screenRoot.centerReveal * 1.5)
        width: l.kirby ? 520 : 680; height: 120
        anchors.horizontalCenter: parent.horizontalCenter
        y: l.height - (height + 30) * s
        scale: s; transformOrigin: Item.Top
        property real hop: 0
        property int look: 0
        SequentialAnimation on hop {
            id: idleHop; running: false
            NumberAnimation { to: 1; duration: 160; easing.type: Easing.OutQuad } NumberAnimation { to: 0; duration: 180; easing.type: Easing.InQuad }
            NumberAnimation { to: 0.6; duration: 120; easing.type: Easing.OutQuad } NumberAnimation { to: 0; duration: 140; easing.type: Easing.InQuad }
        }
        Timer {
            running: l.kirby && idle.visible && l.visible; repeat: true; interval: 2600 + Math.random() * 2400
            onTriggered: { if (Math.random() < 0.5) idleHop.restart(); idle.look = [0, -1, 1, 0][Math.floor(Math.random() * 4)]; }
        }
        Item {
            id: sit
            visible: l.kirby
            x: idle.songOn ? 24 : (idle.width - 80) / 2; y: 120 - 64 - Math.round(idle.hop * 26); width: 80; height: 64
            Behavior on x { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
            Rectangle { x: 8; y: 60 + Math.round(idle.hop * 26); width: 64 - Math.round(idle.hop * 16); height: 6; color: Qt.alpha("#000000", 0.25); anchors.horizontalCenter: parent.horizontalCenter }
            PixSprite { x: 12; y: -32; art: "ear"; c: 4; body: Cute.pink; rotation: idle.hop > 0.3 ? -10 : 0; transformOrigin: Item.Bottom }
            PixSprite { x: 48; y: -32; art: "ear"; c: 4; body: Cute.pink; rotation: idle.hop > 0.3 ? 10 : 0; transformOrigin: Item.Bottom }
            PixSprite { y: 4; art: "bunny"; c: 4; body: Cute.pink; alive: idle.visible; look: idle.look; mood: idle.hop > 0.3 ? "happy" : "awake" }
        }
        readonly property bool songOn: !!l.screenRoot.isMediaActive && !!l.screenRoot.player
        Item {
            id: idleSong
            readonly property var p: l.screenRoot.player
            visible: idle.songOn
            x: l.kirby ? 124 : (idle.width - width) / 2
            y: l.kirby ? (120 - 48) : 14
            width: Math.min(380, idleText.implicitWidth + 84); height: 40
            PixBox { anchors.fill: parent; radius: 10; color: l.kirby ? l.pAlt : Qt.alpha("#12162b", 0.9); line: l.kirby ? "transparent" : l.pAlt }
            Rectangle { visible: l.kirby; x: -6; y: 16; width: 6; height: 8; color: l.pAlt }
            Timer { id: idleBounce; property bool on: false; running: idle.visible && idle.songOn; repeat: true; interval: 420; onTriggered: on = !on }
            PixSprite { x: 12; y: 10 - (idleBounce.on && idleSong.p && idleSong.p.isPlaying ? 3 : 0); art: "note"; c: 2; body: l.kirby ? l.pCrust : l.pLine; accent: l.kirby ? l.pCrust : l.pLine }
            Text { id: idleText; x: 40; width: idleSong.width - 84; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; textFormat: Text.PlainText
                text: idleSong.p ? idleSong.p.trackTitle + (idleSong.p.trackArtist ? "  ·  " + idleSong.p.trackArtist : "") : ""; color: l.kirby ? l.pCrust : l.pText; font { family: Cute.font; pixelSize: 18 } }
            Item {
                anchors { right: parent.right; rightMargin: 7; verticalCenter: parent.verticalCenter } width: 30; height: 28
                PixBox { anchors.fill: parent; radius: 7; color: im.containsMouse ? (l.kirby ? l.pCrust : l.pAlt) : Qt.alpha(l.kirby ? l.pCrust : l.pAlt, 0.75) }
                Row { anchors.centerIn: parent; spacing: 4; visible: !!idleSong.p && idleSong.p.isPlaying
                    Rectangle { width: 4; height: 14; color: l.kirby ? l.pAlt : l.pCrust } Rectangle { width: 4; height: 14; color: l.kirby ? l.pAlt : l.pCrust } }
                Canvas { anchors.centerIn: parent; width: 10; height: 12; visible: !idleSong.p || !idleSong.p.isPlaying
                    onPaint: { let g = getContext("2d"); g.fillStyle = String(l.kirby ? l.pAlt : l.pCrust); for (let y = 0; y < 6; y++) { g.fillRect(0, y * 2, Math.min(y, 5 - y) * 2 + 4, 2); } } }
                MouseArea { id: im; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { if (idleSong.p && idleSong.p.canTogglePlaying) idleSong.p.togglePlaying(); l.screenRoot.restoreFocus(); } }
            }
        }

        // Sleek cyberpunk idle pill (prompt + battery)
        Item {
            visible: !l.kirby
            readonly property int bat: l.screenRoot.root.batCap
            readonly property bool chg: l.screenRoot.root.isCharging
            readonly property bool hasBat: bat > 0
            anchors.horizontalCenter: parent.horizontalCenter
            y: 68; width: promptRow.implicitWidth + 36; height: 40
            PixBox { anchors.fill: parent; radius: 10; color: Qt.alpha("#0b0f1e", 0.88); line: Qt.alpha(l.pLine, 0.65) }
            Row {
                id: promptRow
                anchors.centerIn: parent; spacing: 12
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "PRESS ANY KEY TO UNLOCK"
                    color: l.pText; font { family: Cute.font; pixelSize: 18 }
                }
                Rectangle {
                    property bool blinkOn: true
                    anchors.verticalCenter: parent.verticalCenter
                    width: 10; height: 18; color: l.pLine; opacity: blinkOn ? 1 : 0.15
                    Timer { interval: 550; repeat: true; running: !l.kirby && idle.visible && l.visible; onTriggered: parent.blinkOn = !parent.blinkOn }
                }
                Rectangle {
                    visible: parent.parent.hasBat
                    anchors.verticalCenter: parent.verticalCenter
                    width: 2; height: 16; color: Qt.alpha(l.pSub, 0.4)
                }
                Text {
                    visible: parent.parent.hasBat
                    anchors.verticalCenter: parent.verticalCenter
                    text: (parent.parent.chg ? "CHG " : "BAT ") + parent.parent.bat + "%"
                    color: parent.parent.bat <= 20 && !parent.parent.chg ? l.pAccent : (parent.parent.chg ? l.pOk : l.pLine)
                    font { family: Cute.font; pixelSize: 16 }
                }
            }
        }
    }

    // ---- the real password field (never drawn)
    Item { id: pw; readonly property var input: l.screenRoot.field }
    Connections {
        target: l.ui
        function onFailedChanged() { if (l.ui.failed && l.input) { shaking.restart(); bun.oops(); l.input.clear(); l.screenRoot.restoreFocus(); } }
    }

    readonly property var font: ({
        " ": ["..", "..", "..", "..", ".."], ".": [".", ".", ".", ".", "#"], "%": ["#.#", "..#", ".#.", "#..", "#.#"], "°": ["##", "##", "..", "..", ".."], "-": ["...", "...", "###", "...", "..."],
        "↓": [".#.", ".#.", ".#.", "###", ".#."], "↑": [".#.", "###", ".#.", ".#.", ".#."],
        ":": [".", "#", ".", "#", "."], "!": ["#", "#", "#", ".", "#"],
        "0": ["###", "#.#", "#.#", "#.#", "###"], "1": ["##.", ".#.", ".#.", ".#.", "###"], "2": ["###", "..#", "###", "#..", "###"], "3": ["###", "..#", ".##", "..#", "###"], "4": ["#.#", "#.#", "###", "..#", "..#"],
        "5": ["###", "#..", "###", "..#", "###"], "6": ["###", "#..", "###", "#.#", "###"], "7": ["###", "..#", "..#", ".#.", ".#."], "8": ["###", "#.#", "###", "#.#", "###"], "9": ["###", "#.#", "###", "..#", "###"],
        A: [".#.", "#.#", "###", "#.#", "#.#"], B: ["##.", "#.#", "##.", "#.#", "##."], C: ["###", "#..", "#..", "#..", "###"], D: ["##.", "#.#", "#.#", "#.#", "##."], E: ["###", "#..", "##.", "#..", "###"], F: ["###", "#..", "##.", "#..", "#.."],
        G: ["###", "#..", "#.#", "#.#", "###"], H: ["#.#", "#.#", "###", "#.#", "#.#"], I: ["###", ".#.", ".#.", ".#.", "###"], J: ["..#", "..#", "..#", "#.#", "###"], K: ["#.#", "#.#", "##.", "#.#", "#.#"], L: ["#..", "#..", "#..", "#..", "###"],
        M: ["#...#", "##.##", "#.#.#", "#...#", "#...#"], N: ["#..#", "##.#", "#.##", "#..#", "#..#"], O: ["###", "#.#", "#.#", "#.#", "###"], P: ["###", "#.#", "###", "#..", "#.."], R: ["##.", "#.#", "##.", "#.#", "#.#"],
        S: ["###", "#..", "###", "..#", "###"], T: ["###", ".#.", ".#.", ".#.", ".#."], U: ["#.#", "#.#", "#.#", "#.#", "###"], V: ["#.#", "#.#", "#.#", "#.#", ".#."], W: ["#...#", "#...#", "#.#.#", "##.##", "#...#"], Y: ["#.#", "#.#", ".#.", ".#.", ".#."]
    })

}
