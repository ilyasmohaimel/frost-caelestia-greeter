from pathlib import Path
import json
R=Path(__file__).resolve().parent
files={
'frost-greeter-fallback.service':'''[Unit]
Description=Restore previous login manager after failed SDDM validation
[Service]
Type=oneshot
ExecStart=/usr/local/libexec/frost-greeter-recover
''',
'frost-greeter-guard.timer':'''[Unit]
Description=Check the first SDDM boot reached a desktop
ConditionPathExists=/var/lib/frost-greeter/needs-validation
[Timer]
OnBootSec=20sec
OnUnitActiveSec=15sec
Unit=frost-greeter-guard.service
[Install]
WantedBy=timers.target
''',
'frost-greeter-guard.service':'''[Unit]
Description=Validate the first SDDM graphical login
[Service]
Type=oneshot
ExecStart=/usr/local/libexec/frost-greeter-recover --guard
''',
'frost-greeter-status.service':'''[Unit]
Description=Public system indicators for the login screen
[Service]
User=sddm
Group=sddm
RuntimeDirectory=frost-greeter-status
RuntimeDirectoryMode=0755
ExecStart=/usr/local/libexec/frost-greeter-status
Restart=on-failure
NoNewPrivileges=yes
ProtectSystem=strict
ProtectHome=yes
PrivateTmp=yes
ProtectKernelTunables=yes
ProtectKernelModules=yes
ProtectControlGroups=yes
RestrictAddressFamilies=AF_UNIX
[Install]
WantedBy=multi-user.target
''',
'sddm-recovery.conf':'''[Unit]
OnFailure=frost-greeter-fallback.service
[Service]
ExecStartPre=/usr/bin/test -r /var/lib/frost-greeter/assets/wallpaper.png
ExecStartPre=/usr/bin/test -r /usr/share/sddm/themes/frost-caelestia/Main.qml
''',
'90-frost-caelestia.conf':'''[General]
DisplayServer=x11
GreeterEnvironment=QSG_RHI_BACKEND=opengl,QML_XHR_ALLOW_FILE_READ=1
[Theme]
Current=frost-caelestia
CursorTheme=breeze_cursors
Font=Rubik
[Users]
RememberLastUser=true
RememberLastSession=true
''',
'frost-greeter-assets.service':'''[Unit]
Description=Sync current Caelestia wallpaper and colours to the login screen
[Service]
Type=oneshot
ExecStart=/home/lookfrost/.local/bin/frost-greeter-assets
''',
'frost-greeter-assets.path':'''[Unit]
Description=Watch Caelestia appearance changes for the login screen
[Path]
PathChanged=/home/lookfrost/.local/state/caelestia/wallpaper/path.txt
PathChanged=/home/lookfrost/.local/state/caelestia/scheme.json
Unit=frost-greeter-assets.service
[Install]
WantedBy=default.target
'''}
for name,content in files.items():
 p=R/'install'/name;p.parent.mkdir(exist_ok=True);p.write_text(content);p.chmod(0o644)
