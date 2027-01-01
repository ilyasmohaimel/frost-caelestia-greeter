// Caelestia's lock layout adapted for SDDM. Original design: caelestia-dots/shell.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects
import M3Shapes

Rectangle {
    id: root
    width: 1920; height: 1080
    color: themeColours.surface
    readonly property var themeColours: assets.palette || ({surface:"#0a0f10",surfaceContainer:"#172326",surfaceContainerHigh:"#243339",surfaceContainerHighest:"#31434a",onSurface:"#dce4e7",onSurfaceVariant:"#bac7cb",primary:"#9ccfd8",secondary:"#bacbd0",primaryContainer:"#1d4851",onPrimary:"#00363e",tertiary:"#d3bfe6",error:"#ffb4ab",outline:"#859397"})
    property var assets: ({})
    property var systemStatus: ({})
    property string message: ""
    property bool busy: false
    property bool sessionChosen: false
    property date now: new Date()
    readonly property real uiScale: Math.min(width / 1920, height / 1080)
    readonly property real panelWidth: 1344 * uiScale
    readonly property real panelHeight: 756 * uiScale
    readonly property real centerWidth: 450 * uiScale
    readonly property string assetRoot: config.AssetRoot || "/var/lib/frost-greeter/assets"

    function readAssets() {
        const req = new XMLHttpRequest();
        req.onreadystatechange = function() {
            if (req.readyState === XMLHttpRequest.DONE && (req.status === 0 || req.status === 200)) {
                try { root.assets = JSON.parse(req.responseText); } catch(e) {}
            }
        };
        req.open("GET", "file://" + assetRoot + "/appearance.json"); req.send();
    }
    function readStatus() {
        const req = new XMLHttpRequest();
        req.onreadystatechange = function() {
            if (req.readyState === XMLHttpRequest.DONE && (req.status === 0 || req.status === 200)) {
                try { root.systemStatus = JSON.parse(req.responseText); } catch(e) {}
            }
        };
        req.open("GET", "file:///run/frost-greeter-status/status.json"); req.send();
    }
    readonly property bool hasWeather: assets.weather?.temperature !== undefined && now.getTime()/1000 - (assets.updatedAt || 0) < 3600
    // Read the saved successful login after the ComboBox model is ready.
    // Keep SDDM responsible for writing this state; never override a user's new choice.
    function restoreLastSession() {
        const req = new XMLHttpRequest();
        req.onreadystatechange = function() {
            if (req.readyState !== XMLHttpRequest.DONE || root.sessionChosen ||
                    (req.status !== 0 && req.status !== 200)) return;
            let section = "";
            for (const raw of req.responseText.split("\n")) {
                const line = raw.trim();
                if (line.startsWith("[")) section = line;
                if (section === "[Last]" && line.startsWith("Session=")) {
                    const saved = line.slice(8).split("#")[0].trim();
                    const index = sessions.indexOfValue(saved);
                    if (index >= 0) sessions.currentIndex = index;
                    return;
                }
            }
        };
        req.open("GET", "file:///var/lib/sddm/state.conf"); req.send();
    }
    function login() {
        if (busy || !password.text.length || !username.text.length || sessions.currentIndex < 0) return;
        busy = true; message = "Signing in…";
        sddm.login(username.text, password.text, sessions.currentIndex);
    }
    Component.onCompleted: { readAssets(); readStatus(); password.forceActiveFocus(); Qt.callLater(root.restoreLastSession); }
    Timer { interval:1000; running:true; repeat:true; onTriggered: root.now = new Date() }
    Timer { interval:10000; running:true; repeat:true; onTriggered: root.readAssets() }
    Timer { interval:3000; running:true; repeat:true; onTriggered:root.readStatus() }
    Connections {
        target: sddm
        function onLoginFailed() { root.busy = false; root.message = "Password not accepted. Try again."; password.text=""; password.forceActiveFocus(); }
        function onLoginSucceeded() { root.message = "Welcome back"; }
    }

    FontLoader { source: "fonts/Rubik.ttf" }
    FontLoader { source: "fonts/MaterialSymbolsRounded.ttf" }
    Image {
        id: wallpaper
        anchors.fill: parent; source: "file://" + root.assetRoot + "/wallpaper.png?v=" + (root.assets.version || "0")
        fillMode: Image.PreserveAspectCrop
        layer.enabled: true
        layer.effect: MultiEffect { blurEnabled:true; blur:1; blurMax:64; autoPaddingEnabled:false }
    }
    Rectangle { anchors.fill:parent; color:root.themeColours.surface; opacity:0.3 }

    Rectangle {
        id: panel
        anchors.centerIn:parent; width:root.panelWidth; height:root.panelHeight
        radius:42 * root.uiScale; color:Qt.alpha(root.themeColours.surface,0.82)
        opacity:0; scale:0.96
        Component.onCompleted: entrance.start()
        ParallelAnimation {
            id:entrance
            NumberAnimation {target:panel;property:"opacity";to:1;duration:400;easing.type:Easing.OutCubic}
            NumberAnimation {target:panel;property:"scale";to:1;duration:550;easing.type:Easing.OutCubic}
        }
        RowLayout {
            anchors.fill:parent; anchors.margins:16 * root.uiScale; spacing:40 * root.uiScale
            ColumnLayout {
                Layout.fillWidth:true; Layout.fillHeight:true; spacing:12 * root.uiScale
                Card {
                    Layout.fillWidth:true; Layout.preferredHeight:203 * root.uiScale; radius:48 * root.uiScale
                    Column {
                        anchors.centerIn:parent; spacing:12 * root.uiScale; width:parent.width-40*root.uiScale
                        LabelText { width:parent.width; horizontalAlignment:Text.AlignHCenter; text:"Weather"; pixelSize:17*root.uiScale; color:root.themeColours.onSurfaceVariant }
                        Icon { anchors.horizontalCenter:parent.horizontalCenter; text:root.hasWeather?root.assets.weather.temperature:"partly_cloudy_day"; pixelSize:58*root.uiScale; font.family:root.hasWeather?"Rubik":"Material Symbols Rounded"; color:root.themeColours.secondary }
                        LabelText { width:parent.width; horizontalAlignment:Text.AlignHCenter; text:root.hasWeather?("Wind " + root.assets.weather.windSpeed + " " + root.assets.weather.windUnit):"Available after sign-in"; pixelSize:16*root.uiScale; color:root.themeColours.onSurfaceVariant }
                    }
                }
                Card {
                    Layout.fillWidth:true; Layout.preferredHeight:248*root.uiScale; radius:12*root.uiScale
                    Column {
                        anchors.fill:parent; anchors.margins:24*root.uiScale; spacing:12*root.uiScale
                        Row {
                            spacing:12*root.uiScale
                            Rectangle {width:36*root.uiScale;height:28*root.uiScale;radius:8*root.uiScale;color:root.themeColours.primary
                                LabelText {anchors.centerIn:parent;text:">";color:root.themeColours.onPrimary;pixelSize:18*root.uiScale}}
                            LabelText {text:"caelestiafetch.sh";pixelSize:17*root.uiScale;font.family:"monospace"}
                        }
                        LabelText {text:"OS  : Arch Linux";pixelSize:17*root.uiScale;font.family:"monospace"}
                        LabelText {text:"WM  : " + sessions.currentText;pixelSize:17*root.uiScale;font.family:"monospace";width:parent.width;elide:Text.ElideRight}
                        LabelText {text:"USER: " + username.text;pixelSize:17*root.uiScale;font.family:"monospace";width:parent.width;elide:Text.ElideRight}
                        LabelText {text:"UP  : " + (root.systemStatus.uptime || "…");pixelSize:17*root.uiScale;font.family:"monospace"}
                        Row {
                            spacing:12*root.uiScale
                            Repeater {model:[root.themeColours.primary,root.themeColours.secondary,root.themeColours.tertiary,root.themeColours.primaryContainer,root.themeColours.onSurface]
                                Rectangle {required property color modelData;width:28*root.uiScale;height:28*root.uiScale;radius:8*root.uiScale;color:modelData}}
                        }
                    }
                }
                Card {
                    Layout.fillWidth:true;Layout.fillHeight:true;radius:28*root.uiScale
                    Column {
                        anchors.centerIn:parent;width:parent.width-40*root.uiScale;spacing:12*root.uiScale
                        LabelText {width:parent.width;text:"Nothing playing";horizontalAlignment:Text.AlignHCenter;color:root.themeColours.primary;pixelSize:22*root.uiScale}
                        LabelText {width:parent.width;text:"Your music returns after sign-in";horizontalAlignment:Text.AlignHCenter;color:root.themeColours.onSurfaceVariant;pixelSize:14*root.uiScale;wrapMode:Text.WordWrap}
                        Row {anchors.horizontalCenter:parent.horizontalCenter;spacing:20*root.uiScale
                            Icon {text:"skip_previous";pixelSize:24*root.uiScale;color:root.themeColours.onSurfaceVariant;opacity:0.5}
                            Icon {text:"play_arrow";pixelSize:30*root.uiScale;color:root.themeColours.primary;opacity:0.5}
                            Icon {text:"skip_next";pixelSize:24*root.uiScale;color:root.themeColours.onSurfaceVariant;opacity:0.5}}
                    }
                }
            }
            Item {
                Layout.preferredWidth:root.centerWidth;Layout.fillHeight:true
                Column {
                    anchors.horizontalCenter:parent.horizontalCenter;width:parent.width;spacing:20*root.uiScale
                    Item {
                        width:parent.width;height:190*root.uiScale
                        Row {
                            anchors.horizontalCenter:parent.horizontalCenter;anchors.bottom:parent.bottom;spacing:8*root.uiScale
                            Text {text:Qt.formatDateTime(root.now,"hh");font.family:"Rubik";font.pixelSize:202*root.uiScale;font.variableAxes: ({"wdth":30});color:root.themeColours.primary;renderType:Text.NativeRendering}
                            Text {text:Qt.formatDateTime(root.now,"mm");font.family:"Rubik";font.pixelSize:202*root.uiScale;font.variableAxes: ({"wdth":30});color:root.themeColours.secondary;renderType:Text.NativeRendering}
                        }
                    }
                    LabelText {width:parent.width;text:Qt.formatDateTime(root.now,"dddd • d MMM").toUpperCase();horizontalAlignment:Text.AlignHCenter;pixelSize:20*root.uiScale;font.weight:Font.DemiBold}
                    Item {
                        anchors.horizontalCenter:parent.horizontalCenter;width:315*root.uiScale;height:224*root.uiScale
                        MaterialShape {id:avatarMask;anchors.centerIn:parent;implicitSize:parent.width;shape:MaterialShape.ClamShell;color:root.themeColours.surfaceContainerHighest;layer.enabled:true}
                        Image {
                            anchors.fill:avatarMask;source:"file://"+root.assetRoot+"/avatar.png?v="+(root.assets.version || "0");fillMode:Image.PreserveAspectCrop
                            layer.enabled:true;layer.effect:MultiEffect {maskEnabled:true;maskSource:avatarMask}
                        }
                    }
                    TextField {
                        id:username;anchors.horizontalCenter:parent.horizontalCenter;width:360*root.uiScale;height:38*root.uiScale
                        text:userModel.lastUser || config.DefaultUser || "";placeholderText:"Username";horizontalAlignment:TextInput.AlignHCenter
                        font.family:"Rubik";font.pixelSize:17*root.uiScale;color:root.themeColours.onSurface;selectionColor:root.themeColours.primaryContainer
                        background:Rectangle {color:"transparent";radius:20*root.uiScale;border.color:username.activeFocus?root.themeColours.primary:"transparent"}
                        onAccepted:password.forceActiveFocus()
                        KeyNavigation.tab:password
                        Accessible.name:"Username"
                    }
                    Rectangle {
                        anchors.horizontalCenter:parent.horizontalCenter;width:360*root.uiScale;height:58*root.uiScale;radius:height/2;color:root.themeColours.surfaceContainer
                        Icon {anchors.left:parent.left;anchors.leftMargin:16*root.uiScale;anchors.verticalCenter:parent.verticalCenter;text:"lock";pixelSize:22*root.uiScale;color:root.themeColours.onSurfaceVariant}
                        TextField {
                            id:password;anchors.left:parent.left;anchors.right:submit.left;anchors.leftMargin:51*root.uiScale;anchors.rightMargin:4*root.uiScale;anchors.verticalCenter:parent.verticalCenter
                            height:parent.height;echoMode:TextInput.Password;passwordCharacter:"●";placeholderText:root.busy?"Signing in…":"Enter your password"
                            font.family:"Rubik";font.pixelSize:16*root.uiScale;color:root.themeColours.onSurface;placeholderTextColor:root.themeColours.onSurfaceVariant
                            selectionColor:root.themeColours.primaryContainer;background:Item{}
                            enabled:!root.busy;onAccepted:root.login()
                            KeyNavigation.tab:sessions;Accessible.name:"Password"
                        }
                        RoundButton {
                            id:submit;anchors.right:parent.right;anchors.rightMargin:7*root.uiScale;anchors.verticalCenter:parent.verticalCenter;width:44*root.uiScale;height:44*root.uiScale
                            enabled:!root.busy && password.text.length>0;onClicked:root.login();Accessible.name:"Sign in"
                            background:Rectangle {radius:width/2;color:submit.enabled?root.themeColours.primary:root.themeColours.surfaceContainerHigh}
                            contentItem:Icon {text:"arrow_forward";pixelSize:24*root.uiScale;color:submit.enabled?root.themeColours.onPrimary:root.themeColours.onSurfaceVariant}
                        }
                    }
                    ComboBox {
                        id:sessions;anchors.horizontalCenter:parent.horizontalCenter;width:360*root.uiScale;height:40*root.uiScale
                        model:sessionModel;textRole:"name";valueRole:"file"
                        onActivated: root.sessionChosen = true
                        currentIndex:sessionModel.lastIndex>=0?sessionModel.lastIndex:0
                        font.family:"Rubik";font.pixelSize:14*root.uiScale
                        background:Rectangle {radius:20*root.uiScale;color:root.themeColours.surfaceContainer; border.color:sessions.activeFocus?root.themeColours.primary:"transparent"}
                        contentItem:LabelText {leftPadding:16*root.uiScale;rightPadding:32*root.uiScale;verticalAlignment:Text.AlignVCenter;text:sessions.displayText;pixelSize:14*root.uiScale;elide:Text.ElideRight}
                        indicator:Icon {x:parent.width-width-12*root.uiScale;y:(parent.height-height)/2;text:"expand_more";pixelSize:22*root.uiScale;color:root.themeColours.onSurfaceVariant}
                        delegate:ItemDelegate {
                            width:sessions.width;required property string name;required property int index
                            text:name;highlighted:sessions.highlightedIndex===index
                            font.family:"Rubik";font.pixelSize:14*root.uiScale
                            contentItem:LabelText {text:parent.text;pixelSize:14*root.uiScale;elide:Text.ElideRight;verticalAlignment:Text.AlignVCenter}
                            background:Rectangle {radius:12*root.uiScale;color:parent.highlighted?root.themeColours.primaryContainer:root.themeColours.surfaceContainer}
                        }
                        popup:Popup {
                            y:sessions.height+4;width:sessions.width;padding:6
                            implicitHeight:Math.min(contentItem.implicitHeight+12,280*root.uiScale)
                            background:Rectangle {radius:18*root.uiScale;color:root.themeColours.surfaceContainer;border.color:root.themeColours.outline}
                            contentItem:ListView {clip:true;implicitHeight:contentHeight;model:sessions.popup.visible?sessions.delegateModel:null;currentIndex:sessions.highlightedIndex;ScrollIndicator.vertical:ScrollIndicator{}}
                        }
                        KeyNavigation.tab:username;Accessible.name:"Desktop session"
                    }
                    LabelText {width:parent.width;text:root.message;horizontalAlignment:Text.AlignHCenter;pixelSize:14*root.uiScale;color:root.busy?root.themeColours.primary:root.themeColours.error;wrapMode:Text.WordWrap}
                }
            }
            ColumnLayout {
                Layout.fillWidth:true;Layout.fillHeight:true;spacing:12*root.uiScale
                Card {
                    Layout.fillWidth:true;Layout.preferredHeight:160*root.uiScale;radius:28*root.uiScale
                    Row {
                        anchors.centerIn:parent;spacing:18*root.uiScale
                        Repeater {model:[{icon:"memory",label:"CPU",kind:"cpu",shape:MaterialShape.Pentagon},{icon:"memory_alt",label:"RAM",kind:"memory",shape:MaterialShape.Slanted},{icon:"hard_disk",label:"Disk",kind:"disk",shape:MaterialShape.Gem}]
                            Item {required property var modelData;width:96*root.uiScale;height:104*root.uiScale
                                MaterialShape {anchors.centerIn:parent;implicitSize:parent.width;shape:parent.modelData.shape;color:root.themeColours.primaryContainer}
                                Column {anchors.centerIn:parent;spacing:4*root.uiScale
                                    Icon {anchors.horizontalCenter:parent.horizontalCenter;text:modelData.icon;pixelSize:25*root.uiScale;color:root.themeColours.secondary}
                                    LabelText {text:root.systemStatus[modelData.kind] || modelData.label;pixelSize:22*root.uiScale;color:root.themeColours.primary;anchors.horizontalCenter:parent.horizontalCenter}}
                            }}
                    }
                }
                Card {
                    Layout.fillWidth:true;Layout.fillHeight:true;radius:12*root.uiScale;bottomRightRadius:28*root.uiScale
                    Column {
                        anchors.centerIn:parent;width:parent.width-40*root.uiScale;spacing:16*root.uiScale
                        Icon {anchors.horizontalCenter:parent.horizontalCenter;text:"notifications_paused";pixelSize:52*root.uiScale;color:root.themeColours.onSurfaceVariant}
                        LabelText {width:parent.width;text:"Sign in for notifications";horizontalAlignment:Text.AlignHCenter;pixelSize:20*root.uiScale;color:root.themeColours.onSurfaceVariant;wrapMode:Text.WordWrap}
                    }
                    Row {
                        anchors.bottom:parent.bottom;anchors.horizontalCenter:parent.horizontalCenter;anchors.bottomMargin:24*root.uiScale;spacing:20*root.uiScale
                        RoundButton {width:48*root.uiScale;height:48*root.uiScale;visible:sddm.canReboot;onClicked:sddm.reboot();Accessible.name:"Restart"
                            background:Rectangle{radius:16*root.uiScale;color:root.themeColours.surfaceContainerHigh}
                            contentItem:Icon{text:"restart_alt";pixelSize:25*root.uiScale;color:root.themeColours.onSurface}}
                        RoundButton {width:48*root.uiScale;height:48*root.uiScale;visible:sddm.canPowerOff;onClicked:sddm.powerOff();Accessible.name:"Shut down"
                            background:Rectangle{radius:16*root.uiScale;color:root.themeColours.surfaceContainerHigh}
                            contentItem:Icon{text:"power_settings_new";pixelSize:25*root.uiScale;color:root.themeColours.onSurface}}
                    }
                }
            }
        }
    }
    component Card: Rectangle { color:Qt.alpha(root.themeColours.surfaceContainer,0.84) }
    component LabelText: Text { property int pixelSize:18; font.family:"Rubik";font.pixelSize:pixelSize;color:root.themeColours.onSurface;elide:Text.ElideRight }
    component Icon: Text {property int pixelSize:24;font.family:"Material Symbols Rounded";font.pixelSize:pixelSize;renderType:Text.NativeRendering}
}
