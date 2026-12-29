import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class OrbitApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        return [new OrbitView()];
    }

    // Called when the accent color is changed in the Connect IQ phone app.
    function onSettingsChanged() as Void {
        WatchUi.requestUpdate();
    }
}
