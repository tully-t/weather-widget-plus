/*
 * Copyright 2026  Russell Luther
 *
 * This program is free software; you can redistribute it and/or
 * modify it under the terms of the GNU General Public License as
 * published by the Free Software Foundation; either version 2 of
 * the License, or (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <http: //www.gnu.org/licenses/>.
 */
import QtQuick
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import "../code/unit-utils.js" as UnitUtils

// Hover crosshair for the meteogram.
// Lay it over the chart's plot area (the same box the hour grid fills).
// While the mouse is over it, a vertical line snaps to the nearest hour
// and a small box shows that hour's values in the user's units.
MouseArea {
    id: crosshair

    // hourGridModel from the meteogram: one entry per hour, evenly spaced
    // across this item's width (first hour at x = 0, last at x = width).
    property var model
    property int temperatureType
    property int pressureType
    property int windSpeedType
    property int precType
    property color temperatureColor: Kirigami.Theme.textColor
    property color pressureColor: Kirigami.Theme.textColor

    hoverEnabled: true
    acceptedButtons: Qt.NoButton    // never swallow clicks meant for the widget

    readonly property real stepWidth: (model && model.count > 1) ? width / (model.count - 1) : 0
    readonly property int hourIndex: (containsMouse && stepWidth > 0)
                                     ? Math.max(0, Math.min(model.count - 1, Math.round(mouseX / stepWidth)))
                                     : -1
    readonly property var hour: hourIndex >= 0 ? model.get(hourIndex) : null

    function timeText(date) {
        var locale = Qt.locale()
        return locale.toString(date, "ddd") + " " + locale.toString(date, locale.timeFormat(Locale.ShortFormat))
    }

    function temperatureText(celsius) {
        return UnitUtils.getTemperatureNumber(celsius, temperatureType) + UnitUtils.getTemperatureEnding(temperatureType)
    }

    function pressureText(hpa) {
        // The axis rounds inHg to 0.1, which hides most changes; show 0.01 here.
        if (pressureType === UnitUtils.PressureType.INHG) {
            return (hpa * 0.0295299830714).toFixed(2) + " " + UnitUtils.getPressureEnding(pressureType)
        }
        return UnitUtils.getPressureText(Math.round(hpa), pressureType)
    }

    function precipitationText(amount) {
        // amount is already in the user's unit: inches when precType === 1, else mm.
        amount = Number(amount) || 0
        return precType === 1 ? amount.toFixed(2) + " in" : amount.toFixed(1) + " mm"
    }

    function windText(directionDeg, speedMps) {
        var points = ["N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE",
                      "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW"]
        var from = points[Math.round((((directionDeg % 360) + 360) % 360) / 22.5) % 16]
        return from + " " + Math.round(UnitUtils.getWindSpeedNumber(speedMps, windSpeedType)) + " " + UnitUtils.getWindSpeedEnding(windSpeedType)
    }

    Rectangle {
        id: line
        visible: crosshair.hour !== null
        x: Math.round(crosshair.hourIndex * crosshair.stepWidth)
        width: 1
        height: crosshair.height
        color: Kirigami.Theme.textColor
        opacity: 0.7
    }

    Rectangle {
        id: readout
        visible: crosshair.hour !== null
        // Sit to the right of the line; flip to the left near the right edge.
        x: (line.x + 8 + width > crosshair.width) ? line.x - 8 - width : line.x + 8
        y: 4
        width: readoutColumn.implicitWidth + Kirigami.Units.smallSpacing * 4
        height: readoutColumn.implicitHeight + Kirigami.Units.smallSpacing * 2
        radius: Kirigami.Units.smallSpacing
        color: Kirigami.Theme.backgroundColor
        border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.3)
        opacity: 0.95

        Column {
            id: readoutColumn
            anchors.centerIn: parent
            spacing: 1

            PlasmaComponents.Label {
                text: crosshair.hour ? crosshair.timeText(crosshair.hour.dateFrom) : ""
                font.bold: true
            }
            PlasmaComponents.Label {
                text: crosshair.hour ? crosshair.temperatureText(crosshair.hour.temperature) : ""
                color: crosshair.temperatureColor
            }
            PlasmaComponents.Label {
                text: crosshair.hour ? crosshair.pressureText(crosshair.hour.pressureHpa) : ""
                color: crosshair.pressureColor
            }
            PlasmaComponents.Label {
                text: crosshair.hour ? i18n("Precip") + " " + crosshair.precipitationText(crosshair.hour.precipitationRaw) : ""
            }
            PlasmaComponents.Label {
                text: crosshair.hour ? i18n("Wind") + " " + crosshair.windText(crosshair.hour.windDirection, crosshair.hour.windSpeedMps) : ""
            }
        }
    }
}
