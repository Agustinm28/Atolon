import QtQuick
import QtQml.Models
import qs.bar
import qs.components
import qs.config
import qs.platform.kde
import qs.services

// Miniaturas de las ventanas de una app, para elegir cuál ver o cerrar, con los
// controles de lo que reproducen.
BarPopup {
    id: root

    required property var source
    required property int row
    required property var entry

    readonly property bool group: entry.IsGroupParent === true
    readonly property int card: 216
    readonly property int gap: 6
    // Alto de una miniatura sin controles, y lo que suman.
    readonly property int plain: 154
    readonly property int controls: 34
    readonly property int count: group ? Math.max(1, windows.count) : 1
    readonly property int fit: Math.max(1, Math.floor(((bar.vertical ? bar.screen.height - 24 : bar.screen.width) - 24) / ((bar.vertical ? plain + controls : card) + gap)))
    readonly property int columns: bar.vertical ? Math.ceil(count / fit) : Math.min(count, fit)

    signal done

    // Miniaturas con algo arrastrado encima.
    property int carrying: 0
    readonly property bool carried: carrying > 0

    // Todas miden lo mismo, aunque una sola tenga controles.
    property bool playing: false
    // Si ningún título nombra lo que suena, los controles van en la primera ventana.
    property bool lost: false
    function look(): void {
        const cards = [];
        for (const from of [single, several])
            for (let i = 0; i < from.count; i++)
                if (from.itemAt(i))
                    cards.push(from.itemAt(i));
        lost = !cards.some(c => c.own);
        playing = cards.some(c => c.player);
    }

    // El tamaño queda fijo aunque se cierren ventanas o empiece a sonar algo mientras está abierto.
    Component.onCompleted: {
        const rows = Math.ceil(count / columns);
        canvas = Qt.size(columns * (card + gap) - gap + Theme.padding * 2, rows * (plain + controls + gap) - gap + Theme.padding * 2);
        open = true;
    }

    component Card: Pressable {
        id: tile

        property int child: -1
        property var info
        readonly property string uuid: info.WinIdList?.[0] ?? ""

        readonly property string app: root.entry.AppId ?? ""
        readonly property string name: root.entry.AppName ?? ""
        readonly property var own: Players.titled(app, name, info.display ?? "")
        // El último que se usó: al pausarlo no pasa a mandar otro de la misma app.
        property var used: null
        readonly property var player: Players.list.includes(used) ? used : own ?? (root.lost && child <= 0 ? Players.any(app, name) : null)
        onOwnChanged: Qt.callLater(root.look)
        onPlayerChanged: Qt.callLater(root.look)
        Component.onCompleted: Qt.callLater(root.look)

        width: root.card
        height: root.plain + (root.playing ? root.controls : 0)
        highlighted: info.IsActive === true
        // En un grupo, cuál de sus ventanas pide atención.
        border.width: info.IsDemandingAttention === true ? 2 : 0
        border.color: Theme.attention
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: event => {
            if (event.button === Qt.MiddleButton) {
                root.source.close(root.row, child);
                return;
            }
            root.source.activate(root.row, child);
            root.done();
        }

        carried: drop.containsDrag
        onCarriedChanged: root.carrying += carried ? 1 : -1
        Component.onDestruction: if (carried) root.carrying -= 1
        BarDrop {
            id: drop
            anchors.fill: parent
            bar: root.bar
            takesFiles: true
            onFilesDropped: urls => {
                root.source.openUrls(root.row, urls);
                root.done();
            }
        }
        // Al esperar encima trae esa ventana, para soltar el archivo adentro.
        Timer {
            interval: 400
            running: tile.carried
            onTriggered: root.source.activate(root.row, tile.child)
        }

        AppIcon { x: 8; y: 8; width: 16; height: 16; source: tile.info.decoration }
        Label {
            x: 30
            width: close.x - x - 4
            height: 32
            verticalAlignment: Text.AlignVCenter
            text: tile.info.display ?? ""
        }
        Pressable {
            id: close
            x: parent.width - width - 4
            y: 4
            width: 24
            height: 24
            opacity: tile.hovered || hovered ? 1 : 0
            onClicked: root.source.close(root.row, tile.child)
            Symbol { anchors.centerIn: parent; text: "close"; font.pixelSize: 16 }
        }
        Rectangle {
            x: 8
            y: 34
            width: parent.width - 16
            height: parent.height - y - 8 - (tile.player ? root.controls : 0)
            radius: 4
            color: Theme.surface

            // Una ventana minimizada no se dibuja: se ve su ícono.
            AppIcon {
                anchors.centerIn: parent
                visible: !(shot.item?.ready ?? false)
                width: 40
                height: 40
                source: tile.info.decoration
                opacity: 0.8
            }
            Loader {
                id: shot
                anchors.fill: parent
                active: tile.uuid !== "" && tile.info.IsMinimized !== true
                sourceComponent: Thumbnail { uuid: tile.uuid }
            }
        }
        // Entre los botones, o sobre uno apagado, un clic no abre la ventana.
        MouseArea { anchors.fill: keys; visible: keys.visible }
        Row {
            id: keys
            visible: tile.player !== null
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height - height - 5
            spacing: 8

            MediaKey {
                visible: (tile.player?.canGoPrevious || tile.player?.canGoNext) ?? false
                enabled: tile.player?.canGoPrevious ?? false
                icon: "skip_previous"
                onClicked: { tile.used = tile.player; tile.player.previous(); }
            }
            MediaKey {
                icon: tile.player?.isPlaying ? "pause" : "play_arrow"
                onClicked: { tile.used = tile.player; tile.player.togglePlaying(); }
            }
            MediaKey {
                visible: (tile.player?.canGoPrevious || tile.player?.canGoNext) ?? false
                enabled: tile.player?.canGoNext ?? false
                icon: "skip_next"
                onClicked: { tile.used = tile.player; tile.player.next(); }
            }
        }
    }

    Grid {
        columns: root.columns
        spacing: root.gap

        Repeater {
            id: single
            model: root.group ? null : 1
            Card { info: root.entry }
        }
        Repeater {
            id: several
            model: DelegateModel {
                id: windows
                model: root.group ? root.source : null
                rootIndex: root.source.makeModelIndex(root.row)
                delegate: Card {
                    required property int index
                    required property var model
                    child: index
                    info: model
                }
            }
        }
    }
}
