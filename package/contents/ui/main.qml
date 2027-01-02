pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQml
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.plasma.plasmoid
import Intaria.Design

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
    // Корень контейнера занимает всё окно панели; фон и контент ограничены
    // своими отступами (margin фона плюс padding)
    readonly property bool sidePaddingEnabled: panelBgItem?.cfg.padding.enabled ?? false
    readonly property bool contentInsetsEnabled: isEnabled
        && (insetLeft > 0 || insetRight > 0 || insetTop > 0 || insetBottom > 0)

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

    // Отступы области контента — только там, где они заданы: штатные боковые
    // отступы раскладки остаются как есть.
    readonly property real insetLeft: (panelBgItem?.marginLeft ?? 0)
        + (sidePaddingEnabled ? panelBgItem.cfg.padding.side.left : 0)
    readonly property real insetRight: (panelBgItem?.marginRight ?? 0)
        + (sidePaddingEnabled ? panelBgItem.cfg.padding.side.right : 0)
    readonly property real insetTop: (panelBgItem?.marginTop ?? 0)
        + (sidePaddingEnabled ? panelBgItem.cfg.padding.side.top : 0)
    readonly property real insetBottom: (panelBgItem?.marginBottom ?? 0)
        + (sidePaddingEnabled ? panelBgItem.cfg.padding.side.bottom : 0)

    Binding {
        target: main.panelLayoutContainer
        property: "anchors.leftMargin"
        value: main.insetLeft
        when: main.isEnabled && main.insetLeft > 0
        restoreMode: Binding.RestoreBindingOrValue
        delayed: true
    }

    Binding {
        target: main.panelLayoutContainer
        property: "anchors.rightMargin"
        value: main.insetRight
        when: main.isEnabled && main.insetRight > 0
        restoreMode: Binding.RestoreBindingOrValue
        delayed: true
    }

    Binding {
        target: main.panelLayoutContainer
        property: "anchors.topMargin"
        value: main.insetTop
        when: main.isEnabled && main.insetTop > 0
        restoreMode: Binding.RestoreBindingOrValue
        delayed: true
    }

    Binding {
        target: main.panelLayoutContainer
        property: "anchors.bottomMargin"
        value: main.insetBottom
        when: main.isEnabled && main.insetBottom > 0
        restoreMode: Binding.RestoreBindingOrValue
        delayed: true
    }

    // Оболочка задаёт размер контейнера апплета от корня контейнера панели
    // (root.height - margins). Корень занимает всё окно, поэтому контейнерам
    // считаем его от области контента — иначе апплеты растут до высоты окна.
    property var boundContainers: new Set()

    function bindContainerSizes() {
        if (!panelLayout)
            return;
        for (const child of panelLayout.children) {
            if (child?.isAppletContainer !== true || boundContainers.has(child))
                continue;
            boundContainers.add(child);
            containerHeightBinding.createObject(child, { "target": child });
            containerWidthBinding.createObject(child, { "target": child });
        }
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


    // Плавное появление при загрузке: содержимое панели прозрачно, пока лоток не
    // сообщит о готовности коррекции апплетов (Design.panelContentReady), затем
    // проявляется за fadeInDuration. Только рантайм — в конфиг ничего не пишется,
    // при удалении виджета прозрачность снимается; предохранитель — таймер
    readonly property bool fadeInEnabled: Plasmoid.configuration.fadeIn && isEnabled && !editMode
    property bool fadeInDone: false
    property Item fadedItem: null

    function revealPanel() {
        if (fadeInDone) {
            return;
        }
        fadeInDone = true;
        readyTimer.stop();
        if (!fadedItem) {
            return;
        }
        if (fadeInEnabled) {
            fadeInAnimation.target = fadedItem;
            fadeInAnimation.restart();
        } else {
            fadedItem.opacity = 1;
        }
        fadedItem = null;
    }
    function hidePanelForFade() {
        if (!fadeInEnabled || fadeInDone || !containmentItem) {
            return;
        }
        fadedItem = containmentItem;
        fadedItem.opacity = 0;
        readyTimer.restart();
        // включение на живой панели — содержимое уже готово: показать сразу, с проявлением
        if (Design.panelContentReady) {
            Qt.callLater(revealPanel);
        }
    }
    onFadeInEnabledChanged: {
        if (fadeInEnabled) {
            hidePanelForFade();
        } else {
            revealPanel();
        }
    }
    onContainmentItemChanged: {
        Utils.toggleTransparency(containmentItem, nativePanelBackgroundEnabled);
        if (fadedItem && fadedItem !== containmentItem) {
            fadedItem.opacity = 1;
            fadedItem = null;
        }
        hidePanelForFade();
    }

    Connections {
        target: Design
        function onPanelContentReadyChanged() {
            if (Design.panelContentReady) {
                Qt.callLater(revealPanel);
            }
        }
    }
    Timer {
        id: readyTimer
        interval: 3000
        onTriggered: revealPanel()
    }
    NumberAnimation {
        id: fadeInAnimation
        property: "opacity"
        from: 0
        to: 1
        duration: Plasmoid.configuration.fadeInDuration
        easing.type: Easing.OutCubic
    }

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
            if (item.applet) {
                item.applet.contextualActionsAboutToShow.disconnect(contextMenuAboutToShow);
                item.applet.contextualActionsAboutToShow.connect(contextMenuAboutToShow);
            }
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
        bindContainerSizes();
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

    Component {
        id: containerHeightBinding

        Binding {
            property: "availHeight"
            // при остановке оболочки layout умирает раньше контейнеров —
            // значение сходит в 0 вместо падения на null
            value: main.panelLayoutContainer
                ? main.panelLayoutContainer.height - target.Layout.topMargin - target.Layout.bottomMargin
                : 0
            when: main.contentInsetsEnabled
        }
    }

    Component {
        id: containerWidthBinding

        Binding {
            property: "availWidth"
            value: main.panelLayoutContainer
                ? main.panelLayoutContainer.width - target.Layout.leftMargin - target.Layout.rightMargin
                : 0
            when: main.contentInsetsEnabled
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
                main.pressedPluginId = main.pluginIdAt(mouse.x, mouse.y);
                main.injectContainmentActions();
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

    property string pressedPluginId: ""

    // plugin id апплета под курсором; "" — пустое место панели
    function pluginIdAt(x, y) {
        if (!panelLayout)
            return "";
        const base = scenePos(clickObserver);
        const px = base.x + x;
        const py = base.y + y;
        for (const container of panelLayout.children) {
            if (container?.isAppletContainer !== true)
                continue;
            const pos = scenePos(container);
            if (px < pos.x || py < pos.y || px >= pos.x + container.width || py >= pos.y + container.height)
                continue;
            return container.applet?.plasmoid?.pluginName ?? "";
        }
        return "";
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
        panelBgItem = backgroundComponent.createObject(panel, {"z": -1});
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

    // Стандартные пункты панели (add widgets, configure) отключены в
    // ActionPlugins — плагин дописывает их в меню каждого апплета, поэтому
    // несём их здесь же, в действиях контейнмента
    function injectedActions() {
        const cont = Plasmoid.containment;
        const addWidgets = cont ? cont.internalAction("add widgets") : null;
        const contConfigure = cont ? cont.internalAction("configure") : null;
        const actions = [];
        if (addWidgets)
            actions.push(addWidgets);
        actions.push(configureDesktopAction, configureDisplaysAction);
        const appletConfigure = Plasmoid.internalAction("configure");
        if (appletConfigure)
            actions.push(appletConfigure);
        if (contConfigure)
            actions.push(contConfigure);
        return actions;
    }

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
        const filtered = cont.contextualActions.filter(action => own.indexOf(action) < 0);
        if (filtered.length !== cont.contextualActions.length)
            cont.contextualActions = filtered;
    }

    Timer {
        id: actionsRetryTimer
        interval: 1000
        property int attempts: 0
        onTriggered: main.injectContainmentActions()
    }

    // Гейт плагина читает действия контейнмента до сигналов aboutToShow, поэтому
    // при нажатии список всегда полный; убрать наш блок можно только при сборке
    // меню. Спейсер и виджет панели несут его всегда
    function contextMenuAboutToShow() {
        const id = main.pressedPluginId;
        if (id && id !== "org.kde.plasma.panelspacer" && id !== "intaria.desktop-panel-widget")
            main.removeContainmentActions();
        else
            main.injectContainmentActions();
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
        hidePanelForFade();
        updatePlasmoidStatus();
        injectContainmentActions();
        Qt.callLater(initAll);
    }

    Component.onDestruction: {
        // панель без нашего виджета должна остаться видимой
        readyTimer.stop();
        fadeInAnimation.stop();
        if (fadedItem) {
            fadedItem.opacity = 1;
        }
        removeContainmentActions();
    }
}
