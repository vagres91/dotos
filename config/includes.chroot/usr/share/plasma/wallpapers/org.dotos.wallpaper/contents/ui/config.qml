import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    property string cfg_Scene
    property alias cfg_Moving: moving.checked

    QQC2.ComboBox {
        Kirigami.FormData.label: "Picture:"
        textRole: "text"
        valueRole: "value"
        model: [{ text: "Orbit", value: "orbit" }, { text: "Light under the door", value: "door" }]
        currentIndex: cfg_Scene === "door" ? 1 : 0
        onActivated: cfg_Scene = currentValue
    }
    QQC2.CheckBox { id: moving; text: "Moving" }
}
