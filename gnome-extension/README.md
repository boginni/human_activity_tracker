# GNOME Shell extension

Wayland does not let ordinary apps see which window is focused, so this extension
runs inside GNOME Shell and answers one D-Bus call:

```
gdbus call --session --dest org.gnome.Shell \
  --object-path /io/github/humanactivitytracker/FocusedWindow \
  --method io.github.humanactivitytracker.FocusedWindow.GetFocusedWindow
```

It returns `(hasFocusedWindow, appId, appName, windowTitle)`. It keeps no state and
records nothing; the daemon polls it. Any process in your session can call it.

Installed by `daemon/install/install.sh`. GNOME on Wayland only discovers new
extensions at login, so log out and back in once after the first install.
