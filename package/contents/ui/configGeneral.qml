pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "code/globals.js" as Globals
import "code/utils.js" as Utils
import "components" as Components
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami

KCM.SimpleKCM {
    id: root

    property alias cfg_isEnabled: enableToggle.checked
    property alias cfg_hideWidget: hideWidget.checked
    property alias cfg_thicknessOverride: thicknessOverride.checked
    property alias cfg_fadeIn: fadeInBox.checked
    property alias cfg_fadeInDuration: fadeInDurationSpin.value
    property var cfg_hiddenApplets: []
    property string cfg_settings
    property var s: JSON.parse(JSON.stringify(Globals.defaultConfig))
    property bool ready: false

    Component.onCompleted: {
        try {
            s = Utils.mergeConfigs(Globals.defaultConfig, JSON.parse(cfg_settings));
        } catch (e) {
            console.error(e);
        }
        ready = true;
    }

    function commit() {
        cfg_settings = JSON.stringify(s);
        s = JSON.parse(cfg_settings);
    }

    ColumnLayout {
        Kirigami.FormLayout {
            Layout.fillWidth: true

            RowLayout {
                Kirigami.FormData.label: i18n("Enable:")
                CheckBox {
                    id: enableToggle
                }
            }

            CheckBox {
                id: hideWidget
                Kirigami.FormData.label: i18n("Hide widget:")
                text: i18n("Visible in panel edit mode")
            }

            CheckBox {
                id: thicknessOverride
                Kirigami.FormData.label: i18n("Override size:")
                text: i18n("Remove theme minimum thickness (panel size is set in panel settings)")
            }

            CheckBox {
                id: fadeInBox
                Kirigami.FormData.label: i18n("Fade in on load:")
                text: i18n("Show the panel only after the tray has loaded and corrected the applets")
            }

            RowLayout {
                enabled: fadeInBox.checked
                Kirigami.FormData.label: i18n("Fade duration:")
                SpinBox {
                    id: fadeInDurationSpin
                    from: 0
                    to: 5000
                    stepSize: 50
                }
                Label {
                    text: i18n("ms")
                }
            }

            RowLayout {
                Kirigami.FormData.label: i18n("Hide applets:")
                Layout.fillWidth: true

                TextField {
                    Layout.fillWidth: true
                    placeholderText: "org.kde.plasma.clipboard"
                    text: cfg_hiddenApplets.join(", ")
                    onEditingFinished: {
                        cfg_hiddenApplets = text.split(",").map(s => s.trim()).filter(s => s.length > 0);
                    }
                }
            }
        }

        ColumnLayout {
            enabled: root.cfg_isEnabled
            Layout.fillWidth: true

            Kirigami.FormLayout {
                Layout.fillWidth: true

                Kirigami.Separator {
                    Kirigami.FormData.isSection: true
                    Kirigami.FormData.label: i18n("Native panel background")
                    Layout.fillWidth: true
                }

                CheckBox {
                    Kirigami.FormData.label: i18n("Show:")
                    checked: s.nativePanel.background.enabled
                    onCheckedChanged: {
                        if (!root.ready)
                            return;
                        s.nativePanel.background.enabled = checked;
                        root.commit();
                    }
                }

                Components.DoubleSpinBoxCompat {
                    Kirigami.FormData.label: i18n("Opacity:")
                    from: 0 * multiplier
                    to: 1 * multiplier
                    stepSize: 0.05 * multiplier
                    value: s.nativePanel.background.opacity * multiplier
                    onValueModified: {
                        s.nativePanel.background.opacity = value / multiplier;
                        root.commit();
                    }
                }

                CheckBox {
                    Kirigami.FormData.label: i18n("Panel shadow:")
                    text: i18n("Show")
                    checked: s.nativePanel.background.shadow
                    onCheckedChanged: {
                        if (!root.ready)
                            return;
                        s.nativePanel.background.shadow = checked;
                        root.commit();
                    }
                }

                Kirigami.Separator {
                    Kirigami.FormData.isSection: true
                    Kirigami.FormData.label: i18n("Background")
                    Layout.fillWidth: true
                }

                CheckBox {
                    Kirigami.FormData.label: i18n("Show:")
                    checked: s.panel.background.enabled
                    onCheckedChanged: {
                        if (!root.ready)
                            return;
                        s.panel.background.enabled = checked;
                        root.commit();
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Color:")
                    enabled: s.panel.background.enabled

                    Components.ColorButton {
                        color: s.panel.background.color
                        dialogTitle: i18n("Background color")
                        onAccepted: color => {
                            s.panel.background.color = color.toString();
                            root.commit();
                        }
                    }

                    Label {
                        text: i18n("Alpha:")
                    }

                    Components.DoubleSpinBoxCompat {
                        from: 0 * multiplier
                        to: 1 * multiplier
                        stepSize: 0.05 * multiplier
                        value: s.panel.background.alpha * multiplier
                        onValueModified: {
                            s.panel.background.alpha = value / multiplier;
                            root.commit();
                        }
                    }
                }

                CheckBox {
                    Kirigami.FormData.label: i18n("Gradient:")
                    enabled: s.panel.background.enabled
                    checked: s.panel.background.gradient.enabled
                    onCheckedChanged: {
                        if (!root.ready)
                            return;
                        s.panel.background.gradient.enabled = checked;
                        root.commit();
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Orientation:")
                    enabled: s.panel.background.enabled && s.panel.background.gradient.enabled

                    ComboBox {
                        model: [i18n("Horizontal"), i18n("Vertical")]
                        currentIndex: s.panel.background.gradient.orientation
                        onActivated: index => {
                            s.panel.background.gradient.orientation = index;
                            root.commit();
                        }
                    }
                }

                ColumnLayout {
                    Kirigami.FormData.label: i18n("Stops:")
                    enabled: s.panel.background.enabled && s.panel.background.gradient.enabled
                    Layout.fillWidth: true

                    Components.ColorPickerGradientList {
                        Layout.fillWidth: true
                        stopsList: s.panel.background.gradient.stops
                        onColorsChanged: list => {
                            if (!root.ready)
                                return;
                            s.panel.background.gradient.stops = list;
                            root.commit();
                        }
                    }
                }

                CheckBox {
                    Kirigami.FormData.label: i18n("Rounded corners:")
                    enabled: s.panel.background.enabled
                    checked: s.panel.radius.enabled
                    onCheckedChanged: {
                        if (!root.ready)
                            return;
                        s.panel.radius.enabled = checked;
                        root.commit();
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Radius:")
                    enabled: s.panel.background.enabled && s.panel.radius.enabled

                    Label {
                        text: i18n("TL")
                    }
                    SpinBox {
                        from: 0
                        to: 999
                        value: s.panel.radius.corner.topLeft
                        onValueModified: {
                            s.panel.radius.corner.topLeft = value;
                            root.commit();
                        }
                    }
                    Label {
                        text: i18n("TR")
                    }
                    SpinBox {
                        from: 0
                        to: 999
                        value: s.panel.radius.corner.topRight
                        onValueModified: {
                            s.panel.radius.corner.topRight = value;
                            root.commit();
                        }
                    }
                    Label {
                        text: i18n("BR")
                    }
                    SpinBox {
                        from: 0
                        to: 999
                        value: s.panel.radius.corner.bottomRight
                        onValueModified: {
                            s.panel.radius.corner.bottomRight = value;
                            root.commit();
                        }
                    }
                    Label {
                        text: i18n("BL")
                    }
                    SpinBox {
                        from: 0
                        to: 999
                        value: s.panel.radius.corner.bottomLeft
                        onValueModified: {
                            s.panel.radius.corner.bottomLeft = value;
                            root.commit();
                        }
                    }
                }

                CheckBox {
                    Kirigami.FormData.label: i18n("Margin:")
                    text: i18n("Inset background from panel edges")
                    enabled: s.panel.background.enabled
                    checked: s.panel.margin.enabled
                    onCheckedChanged: {
                        if (!root.ready)
                            return;
                        s.panel.margin.enabled = checked;
                        root.commit();
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Sides:")
                    enabled: s.panel.background.enabled && s.panel.margin.enabled

                    Label {
                        text: i18n("Left")
                    }
                    SpinBox {
                        from: 0
                        to: 999
                        value: s.panel.margin.side.left
                        onValueModified: {
                            s.panel.margin.side.left = value;
                            root.commit();
                        }
                    }
                    Label {
                        text: i18n("Top")
                    }
                    SpinBox {
                        from: 0
                        to: 999
                        value: s.panel.margin.side.top
                        onValueModified: {
                            s.panel.margin.side.top = value;
                            root.commit();
                        }
                    }
                    Label {
                        text: i18n("Right")
                    }
                    SpinBox {
                        from: 0
                        to: 999
                        value: s.panel.margin.side.right
                        onValueModified: {
                            s.panel.margin.side.right = value;
                            root.commit();
                        }
                    }
                    Label {
                        text: i18n("Bottom")
                    }
                    SpinBox {
                        from: 0
                        to: 999
                        value: s.panel.margin.side.bottom
                        onValueModified: {
                            s.panel.margin.side.bottom = value;
                            root.commit();
                        }
                    }
                }

                CheckBox {
                    Kirigami.FormData.label: i18n("Padding:")
                    text: i18n("Push content from panel edges")
                    checked: s.panel.padding.enabled
                    onCheckedChanged: {
                        if (!root.ready)
                            return;
                        s.panel.padding.enabled = checked;
                        root.commit();
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Sides:")
                    enabled: s.panel.padding.enabled

                    Label {
                        text: i18n("Left")
                    }
                    SpinBox {
                        from: 0
                        to: 999
                        value: s.panel.padding.side.left
                        onValueModified: {
                            s.panel.padding.side.left = value;
                            root.commit();
                        }
                    }
                    Label {
                        text: i18n("Top")
                    }
                    SpinBox {
                        from: 0
                        to: 999
                        value: s.panel.padding.side.top
                        onValueModified: {
                            s.panel.padding.side.top = value;
                            root.commit();
                        }
                    }
                    Label {
                        text: i18n("Right")
                    }
                    SpinBox {
                        from: 0
                        to: 999
                        value: s.panel.padding.side.right
                        onValueModified: {
                            s.panel.padding.side.right = value;
                            root.commit();
                        }
                    }
                    Label {
                        text: i18n("Bottom")
                    }
                    SpinBox {
                        from: 0
                        to: 999
                        value: s.panel.padding.side.bottom
                        onValueModified: {
                            s.panel.padding.side.bottom = value;
                            root.commit();
                        }
                    }
                }

                CheckBox {
                    Kirigami.FormData.label: i18n("Border:")
                    enabled: s.panel.background.enabled
                    checked: s.panel.border.enabled
                    onCheckedChanged: {
                        if (!root.ready)
                            return;
                        s.panel.border.enabled = checked;
                        root.commit();
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Width:")
                    enabled: s.panel.background.enabled && s.panel.border.enabled

                    SpinBox {
                        from: 0
                        to: 99
                        value: s.panel.border.width
                        onValueModified: {
                            s.panel.border.width = value;
                            root.commit();
                        }
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Color:")
                    enabled: s.panel.background.enabled && s.panel.border.enabled

                    Components.ColorButton {
                        color: s.panel.border.color
                        dialogTitle: i18n("Border color")
                        onAccepted: color => {
                            s.panel.border.color = color.toString();
                            root.commit();
                        }
                    }

                    Label {
                        text: i18n("Alpha:")
                    }

                    Components.DoubleSpinBoxCompat {
                        from: 0 * multiplier
                        to: 1 * multiplier
                        stepSize: 0.05 * multiplier
                        value: s.panel.border.alpha * multiplier
                        onValueModified: {
                            s.panel.border.alpha = value / multiplier;
                            root.commit();
                        }
                    }
                }

                CheckBox {
                    Kirigami.FormData.label: i18n("Shadow:")
                    enabled: s.panel.background.enabled
                    checked: s.panel.shadow.enabled
                    onCheckedChanged: {
                        if (!root.ready)
                            return;
                        s.panel.shadow.enabled = checked;
                        root.commit();
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Color:")
                    enabled: s.panel.background.enabled && s.panel.shadow.enabled

                    Components.ColorButton {
                        color: s.panel.shadow.color
                        dialogTitle: i18n("Shadow color")
                        onAccepted: color => {
                            s.panel.shadow.color = color.toString();
                            root.commit();
                        }
                    }

                    Label {
                        text: i18n("Alpha:")
                    }

                    Components.DoubleSpinBoxCompat {
                        from: 0 * multiplier
                        to: 1 * multiplier
                        stepSize: 0.05 * multiplier
                        value: s.panel.shadow.alpha * multiplier
                        onValueModified: {
                            s.panel.shadow.alpha = value / multiplier;
                            root.commit();
                        }
                    }

                    Label {
                        text: i18n("Size:")
                    }

                    SpinBox {
                        from: 0
                        to: 99
                        value: s.panel.shadow.size
                        onValueModified: {
                            s.panel.shadow.size = value;
                            root.commit();
                        }
                    }
                }

                RowLayout {
                    Kirigami.FormData.label: i18n("Offset:")
                    enabled: s.panel.background.enabled && s.panel.shadow.enabled

                    Label {
                        text: i18n("X:")
                    }
                    SpinBox {
                        from: -99
                        to: 99
                        value: s.panel.shadow.xOffset
                        onValueModified: {
                            s.panel.shadow.xOffset = value;
                            root.commit();
                        }
                    }
                    Label {
                        text: i18n("Y:")
                    }
                    SpinBox {
                        from: -99
                        to: 99
                        value: s.panel.shadow.yOffset
                        onValueModified: {
                            s.panel.shadow.yOffset = value;
                            root.commit();
                        }
                    }
                }
            }
        }
    }
}
