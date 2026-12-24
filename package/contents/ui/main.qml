pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

import "code/globals.js" as Globals
import "code/utils.js" as Utils
import "./components/" as Components

PlasmoidItem {
    id: main

    property bool editMode: Plasmoid.containment.corona?.editMode ?? false
    property bool isWayland: Qt.platform.pluginName.includes("wayland")
    property bool isEnabled: Plasmoid.configuration.isEnabled
    property bool hideWidget: Plasmoid.configuration.hideWidget

    property var cfg: {
        try {
            return Utils.mergeConfigs(Globals.defaultConfig, JSON.parse(Plasmoid.configuration.settings));
        } catch (e) {
            console.error(e);
            return Globals.defaultConfig;
        }
    }

    property bool nativePanelBackgroundEnabled: isEnabled ? cfg.nativePanel.background.enabled : true
    property real nativePanelBackgroundOpacity: isEnabled ? cfg.nativePanel.background.opacity : 1.0
    property bool nativePanelBackgroundShadowEnabled: isEnabled ? cfg.nativePanel.background.shadow : true
    property bool fixedSidePaddingEnabled: isEnabled && panelBgItem?.cfg.padding.enabled

    property Components.CustomBackground panelBgItem
    property Item panelView: null
    property bool doPanelClickFix: false
    property bool doPanelLengthFix: false
    property int panelLayoutCount: panelLayout?.children.length || 0

    // Search the actual gridLayout of the panel
    property Item panelLayout: {
        let candidate = main.parent;
        while (candidate) {
            if (candidate instanceof GridLayout) {
                return candidate;
            }
            candidate = candidate.parent;
        }
        return null;
    }

    property Item panelLayoutContainer: {
        if (!panelLayout)
            return null;
        return panelLayout.parent;
    }

    property QtObject panelBg: {
        if (!panelLayoutContainer)
            return null;
        return panelLayoutContainer.parent;
    }

    // Element the shell reads opacity, mask and shadow from
    property var panelElement: {
        let candidate = main.parent;
        while (candidate) {
            if (candidate.hasOwnProperty("floating")) {
                return candidate;
            }
            candidate = candidate.parent;
        }
        return null;
    }

    property var panelWidth: panelElement?.width ?? 0
    property var panelHeight: panelElement?.height ?? 0

    property var containmentItem: {
        let candidate = main.parent;
        while (candidate) {
            if (candidate.toString().indexOf("ContainmentItem_QML") > -1) {
                return candidate;
            }
            candidate = candidate.parent;
        }
        return null;
    }

    // Extra padding around the panel content, outside the background
    Binding {
        target: main.panelLayoutContainer
        property: "anchors.leftMargin"
        value: main.fixedSidePaddingEnabled ? main.panelBgItem.cfg.padding.side.left : 0
        when: main.fixedSidePaddingEnabled
        delayed: true
    }

    Binding {
        target: main.panelLayoutContainer
        property: "anchors.rightMargin"
        value: main.fixedSidePaddingEnabled ? main.panelBgItem.cfg.padding.side.right : 0
        when: main.fixedSidePaddingEnabled
        delayed: true
    }

    Binding {
        target: main.panelLayoutContainer
        property: "anchors.topMargin"
        value: main.fixedSidePaddingEnabled ? main.panelBgItem.cfg.padding.side.top : 0
        when: main.fixedSidePaddingEnabled
        delayed: true
    }

    Binding {
        target: main.panelLayoutContainer
        property: "anchors.bottomMargin"
        value: main.fixedSidePaddingEnabled ? main.panelBgItem.cfg.padding.side.bottom : 0
        when: main.fixedSidePaddingEnabled
        delayed: true
    }

    Binding {
        target: main.panelElement
        property: "topShadowMargin"
        value: main.panelView !== null ? -main.panelView.height - 8 : 0
        when: !main.nativePanelBackgroundShadowEnabled && main.panelView !== null
    }

    Binding {
        target: main.panelElement
        property: "bottomShadowMargin"
        value: main.panelView !== null ? -main.panelView.height - 8 : 0
        when: !main.nativePanelBackgroundShadowEnabled && main.panelView !== null
    }

    Binding {
        target: main.panelElement
        property: "leftShadowMargin"
        value: main.panelView !== null ? -main.panelView.width - 8 : 0
        when: !main.nativePanelBackgroundShadowEnabled && main.panelView !== null
    }

    Binding {
        target: main.panelElement
        property: "rightShadowMargin"
        value: main.panelView !== null ? -main.panelView.width - 8 : 0
        when: !main.nativePanelBackgroundShadowEnabled && main.panelView !== null
    }

    Binding {
        target: main.panelLayout
        property: "columnSpacing"
        value: 0
        when: main.doPanelLengthFix
    }

    Binding {
        target: main.panelLayout
        property: "rowSpacing"
        value: 0
        when: main.doPanelLengthFix
    }

    onPanelElementChanged: Utils.panelOpacity(panelElement, isEnabled, nativePanelBackgroundOpacity)

    onNativePanelBackgroundOpacityChanged: Utils.panelOpacity(panelElement, isEnabled, nativePanelBackgroundOpacity)

    onNativePanelBackgroundEnabledChanged: {
        Utils.toggleTransparency(containmentItem, nativePanelBackgroundEnabled);
        Utils.panelOpacity(panelElement, isEnabled, nativePanelBackgroundOpacity);
    }

    onContainmentItemChanged: Utils.toggleTransparency(containmentItem, nativePanelBackgroundEnabled)

    // HACK: temporary re-enable the panel background to fix the broken
    // clickable area after the panel is resized
    // https://github.com/luisbocanegra/plasma-panel-colorizer/issues/100
    // https://bugs.kde.org/show_bug.cgi?id=489086
    function runPanelClickFix() {
        doPanelClickFix = true;
        doPanelClickFix = false;
    }

    onPanelWidthChanged: runPanelClickFix()
    onPanelHeightChanged: runPanelClickFix()

    // HACK: reload the panel length after a delay to work around a stale
    // length calculation after the layout changes
    // https://github.com/luisbocanegra/plasma-panel-colorizer/issues/100
    // https://bugs.kde.org/show_bug.cgi?id=489086
    onPanelLayoutChanged: {
        if (!panelLayout)
            return;
        panelFixTimer.restart();
    }

    Timer {
        id: panelFixTimer
        repeat: false
        interval: 2000

        onTriggered: {
            main.doPanelLengthFix = true;
            Utils.delay(200, () => {
                main.doPanelLengthFix = false;
                main.reconfigure();
            }, main);
        }
    }

    onPanelLayoutCountChanged: {
        initAll();
        if (!panelLayout?.children.length)
            return;
        for (let i = 0; i < panelLayout.children.length; i++) {
            const item = panelLayout.children[i];
            if (!item || (!item.hasOwnProperty("draggingChanged")))
                return;
            item.draggingChanged.disconnect(initAll);
            item.draggingChanged.connect(initAll);
        }
    }

    onEditModeChanged: {
        updatePlasmoidStatus();
        if (editMode)
            return;
        initAll();
    }

    function initAll() {
        if (!panelLayout || panelLayoutCount === 0)
            return;
        Qt.callLater(() => {
            showPanelBg(panelBg);
        });
    }

    function updatePlasmoidStatus() {
        Plasmoid.status = (editMode || !hideWidget) ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.HiddenStatus;
    }

    onHideWidgetChanged: updatePlasmoidStatus()

    property Component backgroundComponent: Components.CustomBackground {
        main: main
    }

    function showPanelBg(panel) {
        if (!panel || Utils.getBgManaged(panel))
            return;
        panelBgItem = backgroundComponent.createObject(panel, {
            "z": -1,
            "target": panel,
        });
    }

    DBusPrimary {
        id: dbusKWinReconfigure

        service: "org.kde.KWin"
        objectPath: "/KWin"
        iface: service
        method: "reconfigure"
    }

    // Force the shell to re-read the panel size, only needed on Wayland
    function reconfigure() {
        if (isWayland) {
            dbusKWinReconfigure.call();
        }
    }

    // The panel view is only known once the window is created
    Item {
        onWindowChanged: window => {
            main.panelView = window;
        }
    }

    property PlasmaCore.Action hideWidgetAction: PlasmaCore.Action {
        text: i18n("Hide widget (visible in panel Edit Mode)")
        checkable: true
        icon.name: "visibility-symbolic"
        checked: Plasmoid.configuration.hideWidget
        onTriggered: {
            Plasmoid.configuration.hideWidget = checked;
            Plasmoid.configuration.writeConfig();
        }
    }

    Plasmoid.contextualActions: [hideWidgetAction]

    preferredRepresentation: compactRepresentation
    compactRepresentation: CompactRepresentation {}

    Component.onCompleted: updatePlasmoidStatus()
}
