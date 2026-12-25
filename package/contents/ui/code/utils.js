function getManagedItem(item, marker) {
    let managed = null;
    if (item?.children) {
        for (let i in item.children) {
            const child = item.children[i];
            if (!child?.[marker]) continue;
            managed = child;
        }
    }
    return managed;
}

function getBgManaged(item) {
    return getManagedItem(item, "panelWidgetBgManaged");
}

function panelOpacity(panelElement, enabled, panelRealBgOpacity) {
    if (!panelElement) return;
    for (let i in panelElement.children) {
        const current = panelElement.children[i];

        if (
            current.imagePath &&
            current.imagePath.toString().includes("panel-background")
        ) {
            current.opacity = enabled ? panelRealBgOpacity : 1;
        }
    }
}

function toggleTransparency(containmentItem, nativePanelBackgroundEnabled) {
    if (!containmentItem) return;
    containmentItem.Plasmoid.backgroundHints = !nativePanelBackgroundEnabled
        ? PlasmaCore.Types.NoBackground
        : PlasmaCore.Types.DefaultBackground;
}

function hexToRgb(hex) {
    var result = /^#?([a-f\d]{2})([a-f\d]{2})([a-f\d]{2})$/i.exec(hex);
    return result
        ? {
            r: parseInt(result[1], 16),
            g: parseInt(result[2], 16),
            b: parseInt(result[3], 16),
        }
        : null;
}

function getColor(hex, alpha) {
    const rgb = hexToRgb(hex);
    if (!rgb) {
        return Qt.rgba(0, 0, 0, alpha);
    }
    const color = Qt.rgba(rgb.r / 255, rgb.g / 255, rgb.b / 255, 1);
    return Qt.hsla(color.hslHue, color.hslSaturation, color.hslLightness, alpha);
}

function mergeConfigs(sourceConfig, newConfig) {
    for (var key in sourceConfig) {
        if (Array.isArray(sourceConfig[key])) {
            if (!newConfig.hasOwnProperty(key)) {
                newConfig[key] = sourceConfig[key].slice();
            }
        } else if (
            typeof sourceConfig[key] === "object" &&
            sourceConfig[key] !== null
        ) {
            if (!newConfig.hasOwnProperty(key)) {
                newConfig[key] = {};
            }
            mergeConfigs(sourceConfig[key], newConfig[key]);
        } else {
            if (!newConfig.hasOwnProperty(key)) {
                newConfig[key] = sourceConfig[key];
            }
        }
    }
    return newConfig;
}

function delay(interval, callback, parentItem) {
    let timer = Qt.createQmlObject("import QtQuick; Timer {}", parentItem);
    timer.interval = interval;
    timer.repeat = false;
    timer.triggered.connect(callback);
    timer.triggered.connect(function release() {
        timer.triggered.disconnect(callback);
        timer.triggered.disconnect(release);
        timer.destroy();
    });
    timer.start();
}
