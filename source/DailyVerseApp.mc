import Toybox.Application;
import Toybox.Background;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

//! Connect IQ watch-app entry point.
class DailyVerseApp extends Application.AppBase {

    private var _inBackground as Boolean = false;
    private var _verseView as VerseView?;

    function initialize() {
        AppBase.initialize();
    }

    function getVerseView() as VerseView? {
        return _verseView;
    }

    function onStart(state as Dictionary?) as Void {
        // Reschedule whenever the app (or background) starts.
        if (!_inBackground) {
            // Connect Mobile can store a translation that does not belong to the
            // selected language; coerce before any fetch / menu render.
            AppConfig.normalize();
            ReminderScheduler.scheduleNext();
        }
    }

    function onStop(state as Dictionary?) as Void {
        if (!_inBackground) {
            ReminderScheduler.scheduleNext();
        }
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        // Foreground only: getInitialView never runs in the background process.
        syncVersionProperty();
        var view = new VerseView(false);
        _verseView = view;
        var delegate = new VerseDelegate();
        delegate.setView(view);
        return [view, delegate] as [Views, InputDelegates];
    }

    function getServiceDelegate() as [System.ServiceDelegate] {
        _inBackground = true;
        return [new BackgroundService()] as [System.ServiceDelegate];
    }

    function onBackgroundData(data as Application.PersistableType) as Void {
        ReminderScheduler.scheduleNext();
    }

    function onSettingsChanged() as Void {
        // Garmin Connect sends its cached settings back, including a stale
        // appVersion; restore the real one (foreground only, needs WatchUi).
        if (!_inBackground) {
            syncVersionProperty();
            var view = _verseView;
            if (view != null) {
                (view as VerseView).applyBacklightSetting();
            }
        }
        AppConfig.normalize();
        ReminderScheduler.scheduleNext();
        WatchUi.requestUpdate();
    }

    //! The read-only `appVersion` setting shown in Garmin Connect is a stored
    //! property, and stored values survive app updates. Overwrite it with the
    //! packaged version (Rez.Strings.AppVersion, the single source of truth)
    //! so the phone shows the installed version instead of the first one.
    //! Never throws: a failure only leaves the old display value.
    function syncVersionProperty() as Void {
        try {
            if (!(Application has :Properties)) {
                return;
            }
            var actual = WatchUi.loadResource(Rez.Strings.AppVersion);
            if (!(actual instanceof String)) {
                return;
            }
            var stored = Application.Properties.getValue(AppConfig.KEY_APP_VERSION);
            if (!(stored instanceof String) || !(stored as String).equals(actual as String)) {
                Application.Properties.setValue(AppConfig.KEY_APP_VERSION, actual as String);
            }
        } catch (e) {
            // Properties unavailable or key missing: keep running.
        }
    }
}

function getApp() as DailyVerseApp {
    return Application.getApp() as DailyVerseApp;
}
