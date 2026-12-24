const defaultConfig = {
    nativePanel: {
        background: {
            enabled: true,
            opacity: 1.0,
            shadow: true,
        },
    },
    panel: {
        background: {
            enabled: false,
            color: "#013eff",
            alpha: 1.0,
            gradient: {
                enabled: false,
                orientation: 0,
                stops: [
                    { color: "#ff0000", position: 0 },
                    { color: "#0e1eff", position: 1 },
                ],
            },
        },
        radius: {
            enabled: false,
            corner: {
                topLeft: 5,
                topRight: 5,
                bottomRight: 5,
                bottomLeft: 5,
            },
        },
        margin: {
            enabled: false,
            side: {
                right: 0,
                left: 0,
                top: 0,
                bottom: 0,
            },
        },
        padding: {
            enabled: false,
            side: {
                right: 0,
                left: 0,
                top: 0,
                bottom: 0,
            },
        },
        border: {
            enabled: false,
            width: 0,
            color: "#ff6c06",
            alpha: 1.0,
        },
        shadow: {
            enabled: false,
            color: "#000000",
            alpha: 1.0,
            size: 5,
            xOffset: 0,
            yOffset: 0,
        },
    },
};
