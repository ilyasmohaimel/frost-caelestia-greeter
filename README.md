# Frost Caelestia login screen

SDDM theme adapted from the lock screen in [caelestia-dots/shell](https://github.com/caelestia-dots/shell). The original layout and design are Caelestia's work. The adaptation uses normal SDDM authentication and retains the desktop selector. It is separate from the in-session Caelestia locker.

The installed theme is `/usr/share/sddm/themes/frost-caelestia`. Caelestia's current Hyprland wallpaper, avatar and palette are copied into `/var/lib/frost-greeter/assets` as normalized raster images and JSON. The user service watches wallpaper and scheme changes; the existing theme hook also refreshes these assets. No browser data, private notifications, account credentials or music metadata are exported. Cached weather expires after an hour. Music and notifications show sign-in empty states.

SDDM is enabled for the next boot. Plasma Login Manager remains running for the current session. The default session is the existing Caelestia auto-GPU wrapper; the other installed desktop entries remain available. PAM, the desktop startup wrapper and GPU configuration were not changed.

## Validation

An isolated KVM VM used the installed Arch binaries, read-only `/usr`, a RAM-backed root and a disposable account. It had no network and no host home or account database. The final test also loaded the installed theme from `/usr/share/sddm/themes/frost-caelestia`.

Observed results:

- The themed greeter rendered at 1920 by 1080 with the Hyprland wallpaper and palette.
- A wrong password was rejected by PAM, cleared the field and showed the retry message.
- A correct password opened an actual Hyprland session with a visible Foot terminal.
- A correct password opened an actual Plasma Wayland desktop with the Welcome Center.
- Both desktops returned to the custom greeter on normal logout.
- A successful graphical session retired the recovery guard without interrupting that session.
- An injected SDDM service failure invoked recovery, restored the display-manager alias to Plasma Login Manager and reached its visible login screen.
- The installed system units passed `systemd-analyze verify --man=no`.
- The asset exporter also passed when run through its installed user service.

This validates the greeter and login handoff in the VM. A physical reboot and login on this laptop's AMD hardware remain pending.

## First-boot recovery

A root-owned marker arms `frost-greeter-guard.timer` for the next boot. Every 15 seconds after the first 20 seconds, it checks for a real graphical user session. A successful login removes the marker and disables the guard. If five minutes pass without a graphical login, it switches back to Plasma Login Manager. SDDM startup failures also invoke the fallback immediately. The recovery helper refuses to replace a running authenticated graphical session.

If the first boot is left at the login screen for over five minutes, the old login manager will return intentionally.

From a text console, when no graphical session is running, manual recovery is:

```sh
sudo /usr/local/libexec/frost-greeter-recover --restore
```

The pre-installation configuration backup is `/var/backups/frost-greeter/20261025-195806`. Its manifest records which paths existed, including the original display-manager symlink and theme hook.

## Files

`theme/` holds the QML theme, fonts and attribution. `export-assets.py` exports the desktop appearance; `status.py` supplies public CPU, memory, disk and uptime values. `recover.py` implements recovery. `install/` contains the installed service and configuration templates. Local `vm/`, `evidence/`, and `assets/` directories are excluded from the repository because they contain runtime artifacts or personal images. The install templates include host-specific paths and require review before use on another machine.

## Remembered desktop selection

The selector explicitly restores SDDM’s saved successful session after its model is ready. It matches the desktop file path, including Hyprland GPU variants, and leaves a new user selection untouched. SDDM remains responsible for saving successful logins. VM checks covered saved Plasma and Hyprland choices across service restarts, and an actual Hyprland login that saved its choice and restored it when the greeter restarted. The host theme update takes effect at the next greeter launch.
