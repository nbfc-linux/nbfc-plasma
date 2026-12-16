/*
    SPDX-FileCopyrightText: 2026 Benjamin Abendroth <braph93@gmx.de>
    SPDX-License-Identifier: GPL-3.0-only
*/

import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents

ColumnLayout {
    id: root

    property int fanIndex: 0
    property var client: null
    property real speed: 100
    property bool autoMode: false

    spacing: 8

    // The GTK tray draws the scale value at the top; keep the same order.
    PlasmaComponents.Label {
        Layout.alignment: Qt.AlignHCenter
        text: Math.round(speedSlider.value)
    }

    PlasmaComponents.Slider {
        id: speedSlider

        from: 0
        to: 100
        stepSize: 1
        orientation: Qt.Vertical
        Layout.preferredWidth: 80
        Layout.preferredHeight: 200
        value: root.speed

        onMoved: {
            root.client.setFanSpeed(root.fanIndex, value)

            // Deactivating "Auto" must not re-send the speed. QQC2's
            // toggled only fires on user interaction, so no suppression
            // flag is needed (unlike the GTK version).
            autoCheck.checked = false
        }
    }

    PlasmaComponents.CheckBox {
        id: autoCheck

        text: i18n("Auto")
        checked: root.autoMode

        onToggled: root.client.setFanSpeed(
            root.fanIndex,
            checked ? -1 : speedSlider.value)
    }
}