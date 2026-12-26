pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQml
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as Plasma5Support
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
    property bool fixedSidePaddingEnabled: isEnabled && (panelBgItem?.cfg.padding.enabled ?? false)

    property Components.CustomBackground panelBgItem
    property var panelView: null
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
        value: main.panelBgItem ? main.panelBgItem.cfg.padding.side.left : 0
        when: main.fixedSidePaddingEnabled
        delayed: true
    }

    Binding {
        target: main.panelLayoutContainer
        property: "anchors.rightMargin"
        value: main.panelBgItem ? main.panelBgItem.cfg.padding.side.right : 0
        when: main.fixedSidePaddingEnabled
        delayed: true
    }

    Binding {
        target: main.panelLayoutContainer
        property: "anchors.topMargin"
        value: main.panelBgItem ? main.panelBgItem.cfg.padding.side.top : 0
        when: main.fixedSidePaddingEnabled
        delayed: true
    }

    Binding {
        target: main.panelLayoutContainer
        property: "anchors.bottomMargin"
        value: main.panelBgItem ? main.panelBgItem.cfg.padding.side.bottom : 0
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
        target: Plasmoid.containment
        property: "backgroundHints"
        when: main.isEnabled && (Plasmoid.configuration.thicknessOverride ?? false)
        value: PlasmaCore.Types.NoBackground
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
        applyHiddenApplets();
    }

    // Скрытие апплетов панели по plugin id (например org.kde.plasma.clipboard):
    // контейнеру ставится видимость только в режиме редактирования — layout
    // схлопывает слот без дырки, сам апплет продолжает работать
    function applyHiddenApplets() {
        const hidden = Plasmoid.configuration.hiddenApplets ?? [];
        if (!panelLayout || hidden.length === 0)
            return;
        const children = panelLayout.children;
        for (let i = 0; i < children.length; i++) {
            const child = children[i];
            if (child?.isAppletContainer !== true || !child.applet)
                continue;
            const plugin = child.applet?.Plasmoid?.pluginName;
            if (plugin && hidden.indexOf(plugin) >= 0)
                child.visible = Qt.binding(() => main.editMode);
        }
    }

    function updatePlasmoidStatus() {
        Plasmoid.status = (editMode || !hideWidget) ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.HiddenStatus;
    }

    onHideWidgetChanged: updatePlasmoidStatus()

    property Component backgroundComponent: Components.CustomBackground {
        main: main
    }

    // Полоса margin остаётся областью ввода панели (кроме последних пикселей у
    // самих окон — их пропускает маска в CustomBackground, там лежит рамка
    // ресайза). Оболочка дожимает события из полосы в контейнер (Fitts's law),
    // и они подсвечивают и нажимают апплет над курсором. Трекер видит реальное
    // положение курсора в полосе, заглушка над апплетами включается только тогда.
    // Трекер занимает только полосу и не перекрывает контейнер: элемент с
    // HoverHandler поверх всей панели забирал бы hover у всех апплетов.
    Item {
        id: marginStrip
        parent: main.panelBg.parent
        visible: main.panelBg !== null

        readonly property rect area: main.panelBg
            ? Qt.rect(main.panelBg.x, main.panelBg.y, main.panelBg.width, main.panelBg.height)
            : Qt.rect(0, 0, 0, 0)

        // Геометрия — по сигналу, не привязками: при старте контейнера и
        // родителя ещё нет, привязка падает с TypeError и не восстанавливается —
        // трекер остаётся на всю панель и забирает hover у апплетов.
        onAreaChanged: updateGeometry()
        onParentChanged: updateGeometry()
        Component.onCompleted: updateGeometry()

        readonly property bool active: stripArea.containsMouse

        function updateGeometry() {
            if (!parent)
                return;
            // сторона полосы — та, где margin (к окнам): низ для верхней панели,
            // верх для нижней, право для левой, лево для правой
            const towardEnd = Plasmoid.location === PlasmaCore.Types.TopEdge
                || Plasmoid.location === PlasmaCore.Types.LeftEdge;
            const alongX = Plasmoid.location === PlasmaCore.Types.LeftEdge
                || Plasmoid.location === PlasmaCore.Types.RightEdge;
            if (alongX) {
                y = area.y;
                height = area.height;
                x = towardEnd ? area.x + area.width : 0;
                width = Math.max(0, parent.width - (towardEnd ? area.x + area.width : area.x));
            } else {
                x = area.x;
                width = area.width;
                y = towardEnd ? area.y + area.height : 0;
                height = Math.max(0, parent.height - (towardEnd ? area.y + area.height : area.y));
            }
        }

        // не HoverHandler: на элементе с перепривязкой родителя он ломал доставку
        // hover по всему окну панели
        MouseArea {
            id: stripArea
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
        }
    }
    Item {
        id: stripShield
        parent: main.panelBg
        anchors.fill: parent
        // не просто enabled: false — выключенный, но видимый элемент с hoverEnabled
        // всё равно получает hover (Qt пропускает только невидимые) и забрал бы
        // его у всех апплетов
        visible: marginStrip.active

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.AllButtons
        }
    }

    // Клик по панели сворачивает открытые попапы её апплетов — как клик по
    // рабочему столу: на Wayland панель не забирает фокус, и попап не получает
    // deactivate. События дальше уходят апплетам; апплет под курсором не трогаем,
    // чтобы его собственный переключатель сработал.
    Item {
        id: clickObserver
        parent: main.panelBg
        anchors.fill: parent

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: mouse => {
                mouse.accepted = false;
                main.collapsePopups(clickObserver, mouse.x, mouse.y);
            }
        }
    }

    // mapToScene из QML недоступен — позиция в сцене суммой по родителям
    function scenePos(item) {
        let x = 0;
        let y = 0;
        for (let it = item; it; it = it.parent) {
            x += it.x;
            y += it.y;
        }
        return { "x": x, "y": y };
    }

    // Окно попапа создаёт оболочка (CompactApplet, objectName "popupWindow") —
    // у обёртки апплета в контейнере. Его видимость — единственный точный признак
    // открытого попапа: expanded у апплетов без попапа (spacer, pager, tasks)
    // всегда true.
    function popupWindowOf(container) {
        const find = (item, depth) => {
            for (const child of item.children) {
                if (!(child instanceof Item))
                    continue;
                if (child.plasmoidItem === container.applet) {
                    for (const obj of child.data) {
                        if (obj && obj.objectName === "popupWindow")
                            return obj;
                    }
                }
                if (depth > 0) {
                    const found = find(child, depth - 1);
                    if (found)
                        return found;
                }
            }
            return null;
        };
        return find(container, 3);
    }

    function collapsePopups(origin, x, y) {
        if (!panelLayout)
            return;
        const base = scenePos(origin);
        const px = base.x + x;
        const py = base.y + y;
        const children = panelLayout.children;
        for (let i = 0; i < children.length; i++) {
            const container = children[i];
            const popup = popupWindowOf(container);
            if (!popup || !popup.visible)
                continue;
            const pos = scenePos(container);
            if (px >= pos.x && py >= pos.y && px < pos.x + container.width && py < pos.y + container.height)
                continue;
            container.applet.expanded = false;
        }
    }

    function showPanelBg(panel) {
        if (!panel || Utils.getBgManaged(panel))
            return;
        panelBgItem = backgroundComponent.createObject(panel, {
            "z": -1,
            "target": panel,
        });
    }

    Plasma5Support.DataSource {
        id: commandSource
        engine: "executable"
        connectedSources: []

        onNewData: sourceName => disconnectSource(sourceName)
    }

    PlasmaCore.Action {
        id: configureDesktopAction
        text: i18ndc("plasma_applet_org.kde.desktopcontainment", "@action:inmenu opens config dialog", "Desktop and Wallpaper")
        icon.name: "preferences-desktop-wallpaper"
        shortcut: "Ctrl+Shift+D"
        onTriggered: commandSource.connectSource("kcmshell6 kcm_wallpaper")
    }

    PlasmaCore.Action {
        id: configureDisplaysAction
        text: i18ndc("plasma_containmentactions_contextmenu", "plasma_containmentactions_contextmenu", "Display Configuration")
        icon.name: "preferences-desktop-display"
        onTriggered: commandSource.connectSource("systemsettings kcm_kscreen")
    }

    function injectedActions() {
        const actions = [configureDesktopAction, configureDisplaysAction];
        const appletConfigure = Plasmoid.internalAction("configure");
        if (appletConfigure)
            actions.push(appletConfigure);
        return actions;
    }

    // Native panel context menu items are taken from containment's
    // contextualActions, so our actions ride along the standard ones
    function injectContainmentActions() {
        const cont = Plasmoid.containment;
        if (!cont)
            return;
        const current = cont.contextualActions.slice();
        let changed = false;
        for (const action of injectedActions()) {
            if (current.indexOf(action) < 0) {
                current.push(action);
                changed = true;
            }
        }
        if (changed) {
            cont.contextualActions = current;
        } else if (!Plasmoid.internalAction("configure") && actionsRetryTimer.running === false && actionsRetryTimer.attempts < 4) {
            actionsRetryTimer.attempts += 1;
            actionsRetryTimer.restart();
        }
    }

    function removeContainmentActions() {
        const cont = Plasmoid.containment;
        if (!cont)
            return;
        const own = injectedActions();
        cont.contextualActions = cont.contextualActions.filter(action => own.indexOf(action) < 0);
    }

    Timer {
        id: actionsRetryTimer
        interval: 1000
        property int attempts: 0
        onTriggered: main.injectContainmentActions()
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
    fullRepresentation: Item {}

    Component.onCompleted: {
        updatePlasmoidStatus();
        injectContainmentActions();
        Qt.callLater(initAll);
    }

    Component.onDestruction: removeContainmentActions()
}
