using System.Security;
using System.Web;
using System.Windows.Threading;
using Ringtime.Localization;
using Ringtime.Models;
using Ringtime.Store;
using Ringtime.Support;
using Windows.Data.Xml.Dom;
using Windows.UI.Notifications;

namespace Ringtime.Alerts;

/// <summary>One "time's up" notification per timer, with Restart and Stop buttons that act only on that timer.</summary>
internal sealed class NotificationManager : IDisposable
{
    private const string Group = "timers";

    private readonly TimerStore _store;
    private readonly Localizer _localizer;
    private readonly string _appId;
    private readonly Dispatcher _dispatcher;
    private readonly ToastNotifier _notifier;
    // Held until removed, so Windows can still report a click on one sitting in the notification center.
    private readonly Dictionary<Guid, ToastNotification> _shown = [];

    public NotificationManager(TimerStore store, Localizer localizer, string appId, Dispatcher dispatcher)
    {
        _store = store;
        _localizer = localizer;
        _appId = appId;
        _dispatcher = dispatcher;
        try
        {
            StartMenuShortcut.Ensure(appId);
        }
        catch (Exception exception)
        {
            Log.Error("Could not create the Start menu shortcut; notifications may not show", exception);
        }

        _notifier = ToastNotificationManager.CreateToastNotifier(appId);
        store.AlertDismissed += Remove;
        RefreshStatus();
    }

    /// <summary>Called when the main window comes forward, since the user may have changed it in Windows settings.</summary>
    public void RefreshStatus()
    {
        try
        {
            _store.NotificationsBlocked = _notifier.Setting != NotificationSetting.Enabled;
        }
        catch (Exception exception)
        {
            // Windows throws instead of answering while it doesn't know the app yet; that is not "blocked".
            Log.Info($"Notification setting unknown (0x{exception.HResult:X8})");
            _store.NotificationsBlocked = false;
        }
    }

    public void Post(TimerItem timer)
    {
        var xml = new XmlDocument();
        // Silent, because Ringtime plays the timer's own sound, which also plays with notifications off.
        xml.LoadXml(
            $"<toast><visual><binding template='ToastGeneric'><text>{Escape(timer.Name)}</text>" +
            $"<text>{Escape(_localizer.Tr(L10n.NotificationBody))}</text></binding></visual>" +
            $"<actions>{Button(L10n.Restart, "restart", timer.Id)}{Button(L10n.Stop, "stop", timer.Id)}</actions>" +
            "<audio silent='true'/></toast>");
        var toast = new ToastNotification(xml) { Tag = timer.Id.ToString(), Group = Group };
        toast.Activated += (_, args) => OnActivated((args as ToastActivatedEventArgs)?.Arguments);
        toast.Failed += (_, args) => Log.Error($"Notification failed (0x{args.ErrorCode.HResult:X8})");
        _shown[timer.Id] = toast;
        try
        {
            _notifier.Show(toast);
        }
        catch (Exception exception)
        {
            Log.Error("Could not show the notification", exception);
        }
    }

    /// <summary>Nothing would answer a button clicked after Ringtime quits, so none is left behind.</summary>
    public void Dispose() => UpdateHistory(history => history.Clear(_appId));

    private void Remove(Guid id)
    {
        _shown.Remove(id);
        UpdateHistory(history => history.Remove(id.ToString(), Group, _appId));
    }

    // Throws while Windows doesn't know the app yet, e.g. right after the Start menu shortcut was made.
    private static void UpdateHistory(Action<ToastNotificationHistory> change)
    {
        try
        {
            change(ToastNotificationManager.History);
        }
        catch (Exception exception)
        {
            Log.Info($"Notification history unavailable (0x{exception.HResult:X8})");
        }
    }

    // Windows reports the click on a background thread.
    private void OnActivated(string? arguments)
    {
        var query = HttpUtility.ParseQueryString(arguments ?? "");
        if (!Guid.TryParse(query["id"], out var id))
        {
            return;
        }

        var action = query["action"];
        _dispatcher.InvokeAsync(() =>
        {
            if (action == "restart")
            {
                _store.Restart(id);
            }
            else if (action == "stop")
            {
                _store.Stop(id);
            }
        });
    }

    private string Button(L10n title, string action, Guid id) =>
        $"<action content='{Escape(_localizer.Tr(title))}' arguments='action={action}&amp;id={id}'/>";

    private static string Escape(string text) => SecurityElement.Escape(text);
}
