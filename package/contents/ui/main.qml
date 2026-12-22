/*
    SPDX-FileCopyrightText: 2026 Benjamin Abendroth <braph93@gmx.de>
    SPDX-License-Identifier: GPL-3.0-only
*/

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasmoid
import org.nbfc.plasma

PlasmoidItem {
    id: root

    Plasmoid.title: i18n("NBFC")

    switchWidth: Kirigami.Units.gridUnit * 10
    switchHeight: Kirigami.Units.gridUnit * 10

    // The XFCE tray rebuilds its popup on every open; refresh the fan
    // data the same way, whenever the plasmoid expands.
    onExpandedChanged: if (root.expanded)
        nbfcClient.refresh()

    NbfcClient {
        id: nbfcClient
    }

    compactRepresentation: MouseArea {
        property bool wasExpanded

        Accessible.name: Plasmoid.title
        Accessible.role: Accessible.Button

        // The panel sizes the compact representation from its implicit
        // size; Layout.minimumWidth alone leaves it at zero width.
        implicitWidth: Kirigami.Units.gridUnit * 2
        implicitHeight: Kirigami.Units.gridUnit * 2
        Layout.minimumWidth: Kirigami.Units.gridUnit * 2
        Layout.minimumHeight: Kirigami.Units.gridUnit * 2

        onPressed: wasExpanded = root.expanded
        onClicked: root.expanded = !wasExpanded

        Image {
            anchors.fill: parent
            smooth: true
            source: "../images/nbfc.png"
        }
    }

    fullRepresentation: PlasmaExtras.Representation {
        Layout.preferredWidth: fanRow.implicitWidth + Kirigami.Units.largeSpacing * 2
        Layout.preferredHeight: fanRow.implicitHeight + Kirigami.Units.largeSpacing * 2

        contentItem: RowLayout {
            id: fanRow
            spacing: 12

            Repeater {
                model: nbfcClient.fans

                delegate: FanControl {
                    fanIndex: index
                    client: nbfcClient
                    speed: modelData.RequestedSpeed
                    autoMode: modelData.AutoMode
                }
            }
        }
    }
}