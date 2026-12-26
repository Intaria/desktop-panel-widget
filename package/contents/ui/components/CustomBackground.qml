pragma ComponentBehavior: Bound

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.ksvg as KSvg
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

import "../code/utils.js" as Utils

Rectangle {
    id: rect

    property var target
    property var main
    property bool panelWidgetBgManaged: true

    property var cfg: main.cfg.panel
    property var bgCfg: cfg.background
    property bool bgEnabled: main.isEnabled && bgCfg.enabled
    property bool radiusEnabled: bgEnabled && cfg.radius.enabled
    property bool marginEnabled: bgEnabled && cfg.margin.enabled
    property bool borderEnabled: bgEnabled && cfg.border.enabled
    property bool bgShadowEnabled: bgEnabled && cfg.shadow.enabled

    opacity: bgEnabled ? 1 : 0

    anchors.fill: parent

    function limitRadius(cornerName) {
        const cfgVal = cfg.radius.corner[cornerName] ?? 0;
        const limit = Math.floor(Math.min(rect.height, rect.width) / 2);
        return Math.min(cfgVal, limit);
    }

    topLeftRadius: radiusEnabled ? limitRadius("topLeft") : 0
    topRightRadius: radiusEnabled ? limitRadius("topRight") : 0
    bottomLeftRadius: radiusEnabled ? limitRadius("bottomLeft") : 0
    bottomRightRadius: radiusEnabled ? limitRadius("bottomRight") : 0

    color: (bgEnabled && !bgCfg.gradient.enabled) ? Utils.getColor(bgCfg.color, bgCfg.alpha) : "transparent"

    GradientRoundedRectangle {
        stops: rect.bgCfg.gradient.stops || []
        visible: rect.bgEnabled && rect.bgCfg.gradient.enabled
        orientation: rect.bgCfg.gradient.orientation === 0 ? Gradient.Horizontal : Gradient.Vertical
        corners: {
            "topLeftRadius": rect.topLeftRadius,
            "topRightRadius": rect.topRightRadius,
            "bottomLeftRadius": rect.bottomLeftRadius,
            "bottomRightRadius": rect.bottomRightRadius
        }
    }

    property int marginLeft: marginEnabled ? cfg.margin.side.left : 0
    property int marginRight: marginEnabled ? cfg.margin.side.right : 0
    property int marginTop: marginEnabled ? cfg.margin.side.top : 0
    property int marginBottom: marginEnabled ? cfg.margin.side.bottom : 0

    readonly property int resizeHandle: 3

    // Inset the whole panel background so everything moves with it
    Binding {
        target: rect.target
        property: "anchors.leftMargin"
        value: rect.marginLeft
        when: rect.main.isEnabled
        delayed: true
    }

    Binding {
        target: rect.target
        property: "anchors.rightMargin"
        value: rect.marginRight
        when: rect.main.isEnabled
        delayed: true
    }

    Binding {
        target: rect.target
        property: "anchors.topMargin"
        value: rect.marginTop
        when: rect.main.isEnabled
        delayed: true
    }

    Binding {
        target: rect.target
        property: "anchors.bottomMargin"
        value: rect.marginBottom
        when: rect.main.isEnabled
        delayed: true
    }
    // The shell cuts the window input area by the background mask. With the
    // native background off the mask is empty and the whole window takes input.
    //
    // Margin strip: it stays with the panel except for the last resizeHandle
    // pixels next to the windows. There lies the invisible resize border every
    // window has outside its frame (KWin's or the client's own); reachable
    // through the whole strip, it turned the cursor 10px before the window,
    // unreachable, it left maximized windows without a top edge to pull. With
    // the band the cursor changes on the edge and the drag works. The part of
    // the strip kept by the panel is covered by the shield in main.qml.
    //
    // Floating margins pass input through entirely.
    //
    // A panel with no background and no visible applets is a pure spacer: its
    // visible area is a one-pixel line along the screen edge (the shell falls
    // back to the whole window on an empty mask), the rest of the gap passes
    // input through.
    KSvg.FrameSvgItem {
        id: maskSource
        visible: false
        imagePath: "widgets/panel-background"

        readonly property bool spacer: !rect.bgEnabled && !rect.main.hasVisibleApplets
        readonly property bool edgeX: spacer && (Plasmoid.location === PlasmaCore.Types.LeftEdge || Plasmoid.location === PlasmaCore.Types.RightEdge)
        readonly property real marginToWindows: {
            switch (Plasmoid.location) {
            case PlasmaCore.Types.TopEdge:
                return rect.marginBottom;
            case PlasmaCore.Types.BottomEdge:
                return rect.marginTop;
            case PlasmaCore.Types.LeftEdge:
                return rect.marginRight;
            default:
                return rect.marginLeft;
            }
        }
        readonly property real band: rect.marginEnabled ? Math.max(0, marginToWindows - rect.resizeHandle) : 0

        x: spacer && Plasmoid.location === PlasmaCore.Types.RightEdge ? rect.width - 1
            : Plasmoid.location === PlasmaCore.Types.RightEdge ? -band : 0
        y: spacer && Plasmoid.location === PlasmaCore.Types.BottomEdge ? rect.height - 1
            : Plasmoid.location === PlasmaCore.Types.BottomEdge ? -band : 0
        width: spacer && edgeX ? 1
            : rect.width + ((Plasmoid.location === PlasmaCore.Types.LeftEdge || Plasmoid.location === PlasmaCore.Types.RightEdge) ? band : 0)
        height: spacer && !edgeX ? 1
            : rect.height + ((Plasmoid.location === PlasmaCore.Types.TopEdge || Plasmoid.location === PlasmaCore.Types.BottomEdge) ? band : 0)
    }
    Binding {
        target: rect.main.panelElement
        property: "panelMask"
        value: maskSource.mask
        when: rect.main.isEnabled
            && (rect.marginEnabled || rect.main.panelElement?.floating === true || maskSource.spacer)
        restoreMode: Binding.RestoreBindingOrValue
    }

    Rectangle {
        anchors.fill: parent
        color: "transparent"
        visible: rect.borderEnabled && rect.cfg.border.width > 0 && Math.min(rect.height, rect.width) > 1
        border {
            color: Utils.getColor(rect.cfg.border.color, rect.cfg.border.alpha)
            width: rect.cfg.border.width
            pixelAligned: false
        }
        topLeftRadius: rect.topLeftRadius
        topRightRadius: rect.topRightRadius
        bottomLeftRadius: rect.bottomLeftRadius
        bottomRightRadius: rect.bottomRightRadius
        antialiasing: true
    }

    Kirigami.ShadowedRectangle {
        anchors.fill: parent
        color: "transparent"
        z: -1
        corners {
            topLeftRadius: rect.topLeftRadius
            topRightRadius: rect.topRightRadius
            bottomLeftRadius: rect.bottomLeftRadius
            bottomRightRadius: rect.bottomRightRadius
        }
        shadow {
            size: rect.bgShadowEnabled ? rect.cfg.shadow.size : 0
            color: Utils.getColor(rect.cfg.shadow.color, rect.cfg.shadow.alpha)
            xOffset: rect.cfg.shadow.xOffset
            yOffset: rect.cfg.shadow.yOffset
        }
    }
}
