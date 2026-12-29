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
    property string fanName: ""
    property real speed: 100
    property real currentSpeed: 0
    property real temperature: 0
    property bool autoMode: false

    spacing: 8

    // Row label: fan index + name from status, capped at 20 characters.
    PlasmaComponents.Label {
        Layout.alignment: Qt.AlignHCenter
        text: ("#" + fanIndex + " " + fanName).slice(0, 20)
    }

    // Current speed and temperature, like the other frontends' value label.
    PlasmaComponents.Label {
        Layout.alignment: Qt.AlignHCenter
        text: Math.round(currentSpeed) + "% / " + temperature.toFixed(2) + " °C"
    }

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
        // Integer-only contract (range 0-100, step 1): the daemon may
        // report fractional speeds, so round and clamp before the value
        // ever lands on the slider.
        value: Math.min(100, Math.max(0, Math.round(root.speed)))

        onMoved: {
            // Fires on every drag tick (stepSize 1); no gating. Coerce to
            // an integer so only whole percentages reach the client.
            root.client.setFanSpeed(root.fanIndex, Math.round(value))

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
            checked ? -1 : Math.round(speedSlider.value))
    }
}