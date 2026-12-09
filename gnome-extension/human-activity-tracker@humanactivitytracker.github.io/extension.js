import Gio from 'gi://Gio';
import Shell from 'gi://Shell';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

const FOCUSED_WINDOW_OBJECT_PATH = '/io/github/humanactivitytracker/FocusedWindow';
const FOCUSED_WINDOW_INTERFACE_XML = `
<node>
  <interface name="io.github.humanactivitytracker.FocusedWindow">
    <method name="GetFocusedWindow">
      <arg type="b" direction="out" name="hasFocusedWindow"/>
      <arg type="s" direction="out" name="appId"/>
      <arg type="s" direction="out" name="appName"/>
      <arg type="s" direction="out" name="windowTitle"/>
    </method>
  </interface>
</node>`;

class FocusedWindowService {
    GetFocusedWindow() {
        const focusedWindow = global.display.focus_window;
        if (!focusedWindow)
            return [false, '', '', ''];

        const app = Shell.WindowTracker.get_default().get_window_app(focusedWindow);
        const appId = app?.get_id() ?? focusedWindow.get_wm_class() ?? '';
        const appName = app?.get_name() ?? focusedWindow.get_wm_class() ?? '';
        const windowTitle = focusedWindow.get_title() ?? '';

        return [true, appId, appName, windowTitle];
    }
}

export default class HumanActivityTrackerExtension extends Extension {
    enable() {
        this._exportedService = Gio.DBusExportedObject.wrapJSObject(
            FOCUSED_WINDOW_INTERFACE_XML,
            new FocusedWindowService(),
        );
        this._exportedService.export(Gio.DBus.session, FOCUSED_WINDOW_OBJECT_PATH);
    }

    disable() {
        this._exportedService?.unexport();
        this._exportedService = null;
    }
}
