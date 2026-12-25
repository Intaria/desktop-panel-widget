import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid

Item {
    anchors.fill: parent

    Kirigami.Icon {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing
        source: Plasmoid.metaData.iconName
        opacity: Plasmoid.configuration.isEnabled ? 1 : 0.5
    }
}
