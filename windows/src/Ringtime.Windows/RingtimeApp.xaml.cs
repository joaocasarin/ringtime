using System.Globalization;
using System.IO;
using System.Windows;
using System.Windows.Threading;
using Ringtime.Alerts;
using Ringtime.App;
using Ringtime.Localization;
using Ringtime.Mirror;
using Ringtime.Overlay;
using Ringtime.Store;
using Ringtime.Support;
using Ringtime.Tray;
using Ringtime.Views;
using Ringtime.Views.Main;
using Ringtime.Views.Settings;

namespace Ringtime;

public partial class RingtimeApp : Application
{
    /// <summary>Also the AppUserModelID of the Start menu shortcut, which is what lets Windows show Ringtime's notifications.</summary>
    public const string AppId = "dev.casarin.ringtime";

    private SingleInstance? _instance;
    private DispatcherTimer? _clock;
    private TrayIcon? _tray;
    private OverlayManager? _overlays;
    private HotKeyManager? _hotKeys;
    private EscapeEndsEditing? _escape;
    private NotificationManager? _notifications;
    private SettingsWindow? _settings;
    private AboutWindow? _about;

    public static new RingtimeApp Current => (RingtimeApp)Application.Current;

    public TimerStore Store { get; private set; } = null!;

    public Localizer Localizer { get; private set; } = null!;

    public ShortcutSettings Shortcuts { get; private set; } = null!;

    public AppWindows AppWindows { get; private set; } = null!;

    internal MirrorManager Mirrors { get; private set; } = null!;

    public StartAtLogin StartAtLogin { get; } = new();

    /// <summary>Set once Quit starts, so closing windows during shutdown really closes them.</summary>
    public bool Quitting { get; private set; }

    public void ShowMainWindow() => BringToFront(MainWindow!);

    public void ShowSettings()
    {
        if (_settings is null)
        {
            _settings = new SettingsWindow();
            AppWindows.Track(_settings);
        }

        BringToFront(_settings);
    }

    public void ShowAbout()
    {
        _about ??= new AboutWindow();
        BringToFront(_about);
    }

    public void OpenEditor(Guid? id)
    {
        ShowMainWindow();
        ((Views.Main.MainWindow)MainWindow!).OpenEditor(id);
    }

    public void Quit()
    {
        Quitting = true;
        Shutdown();
    }

    protected override void OnStartup(StartupEventArgs e)
    {
        base.OnStartup(e);
        Log.Start(DataFolder(Environment.SpecialFolder.LocalApplicationData));
        DispatcherUnhandledException += (_, args) => Log.Error("Unhandled exception", args.Exception);

        var relaunched = e.Args.Contains(LaunchArguments.Relaunched);
        _instance = SingleInstance.Start(relaunched);
        if (_instance is null)
        {
            Shutdown();
            return;
        }

        Native.SetCurrentProcessExplicitAppUserModelID(AppId);
        var folder = DataFolder(Environment.SpecialFolder.ApplicationData);
        var settings = new SettingsStore(folder);
        Localizer = new Localizer(settings, CultureInfo.CurrentUICulture.Name);
        Shortcuts = new ShortcutSettings(settings);
        Store = new TimerStore(
            new TimerStorage(folder),
            TimeProvider.System,
            ScreenInfo.DefaultFrame,
            relaunched);
        Store.SaveFailed += () => Log.Error("Could not save timers.json");
        _clock = new DispatcherTimer(TimeSpan.FromMilliseconds(250), DispatcherPriority.Normal, (_, _) => Store.Tick(), Dispatcher);

        StartAtLogin.UpdatePath();
        AppPalette.Apply(this);
        AppWindows = new AppWindows(Store, () => Quitting);
        StartHotKeys();
        Mirrors = new MirrorManager(Store, folder);
        MainWindow = new MainWindow();
        AppWindows.Track(MainWindow);
        StartAlerts();
        _overlays = new OverlayManager(Store, Shortcuts, Localizer);
        _tray = new TrayIcon(this);
        _instance.OnShowRequested(ShowMainWindow, Dispatcher);

        if (!e.Args.Contains(LaunchArguments.Background))
        {
            ShowMainWindow();
        }

        // A language change restarts Ringtime from Settings, so Settings reopens where the user left it.
        if (relaunched)
        {
            ShowSettings();
        }

        Log.Info($"Started, {Store.Timers.Count} timers");
    }

    protected override void OnExit(ExitEventArgs e)
    {
        _clock?.Stop();
        if (_instance is not null)
        {
            Store.SaveNow();
            Mirrors?.SaveNow();
        }

        _notifications?.Dispose();
        _escape?.Dispose();
        _hotKeys?.Dispose();
        _tray?.Dispose();
        _instance?.Dispose();
        base.OnExit(e);
    }

    // The sound plays even with notifications off or Do Not Disturb on, like the blinking border.
    private void StartAlerts()
    {
        var notifications = new NotificationManager(Store, Localizer, AppId, Dispatcher);
        Store.TimeUp += timer =>
        {
            SoundPlayer.Play(timer.Sound);
            notifications.Post(timer);
        };
        MainWindow!.Activated += (_, _) => notifications.RefreshStatus();
        _notifications = notifications;
    }

    // Registered before anything else listens to shortcut changes, so the problems are current when they look.
    private void StartHotKeys()
    {
        _hotKeys = new HotKeyManager();
        _hotKeys.RestartPressed += Store.RestartAt;
        _hotKeys.TogglePressed += Store.ToggleAt;
        Shortcuts.Problems = _hotKeys.Register(Shortcuts.Restart, Shortcuts.Toggle);
        Shortcuts.Changed += () => Shortcuts.Problems = _hotKeys.Register(Shortcuts.Restart, Shortcuts.Toggle);
        _escape = new EscapeEndsEditing(Store, _hotKeys);
    }

    private static void BringToFront(Window window)
    {
        window.Show();
        if (window.WindowState == WindowState.Minimized)
        {
            window.WindowState = WindowState.Normal;
        }

        window.Activate();
    }

    private static string DataFolder(Environment.SpecialFolder root) =>
        Path.Combine(Environment.GetFolderPath(root), "Ringtime");
}
