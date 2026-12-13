using System.Globalization;
using System.IO;
using System.Windows;
using System.Windows.Threading;
using Ringtime.App;
using Ringtime.Localization;
using Ringtime.Overlay;
using Ringtime.Store;
using Ringtime.Support;
using Ringtime.Tray;
using Ringtime.Views.Main;

namespace Ringtime;

public partial class RingtimeApp : Application
{
    /// <summary>Also the AppUserModelID of the Start menu shortcut, which is what lets Windows show Ringtime's notifications.</summary>
    public const string AppId = "dev.casarin.ringtime";

    private SingleInstance? _instance;
    private DispatcherTimer? _clock;
    private TrayIcon? _tray;
    private OverlayManager? _overlays;
    private bool _quitting;

    public static new RingtimeApp Current => (RingtimeApp)Application.Current;

    public TimerStore Store { get; private set; } = null!;

    public Localizer Localizer { get; private set; } = null!;

    public ShortcutSettings Shortcuts { get; private set; } = null!;

    public AppWindows AppWindows { get; private set; } = null!;

    public void ShowMainWindow()
    {
        var main = MainWindow!;
        main.Show();
        if (main.WindowState == WindowState.Minimized)
        {
            main.WindowState = WindowState.Normal;
        }

        main.Activate();
    }

    public void Quit()
    {
        _quitting = true;
        Shutdown();
    }

    protected override void OnStartup(StartupEventArgs e)
    {
        base.OnStartup(e);
        Log.Start(DataFolder(Environment.SpecialFolder.LocalApplicationData));
        DispatcherUnhandledException += (_, args) => Log.Error("Unhandled exception", args.Exception);

        _instance = SingleInstance.Start(relaunched: e.Args.Contains(LaunchArguments.Relaunched));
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
            relaunched: e.Args.Contains(LaunchArguments.Relaunched));
        Store.SaveFailed += () => Log.Error("Could not save timers.json");
        _clock = new DispatcherTimer(TimeSpan.FromMilliseconds(250), DispatcherPriority.Normal, (_, _) => Store.Tick(), Dispatcher);

        AppWindows = new AppWindows(Store, () => _quitting);
        MainWindow = new MainWindow();
        AppWindows.Track(MainWindow);
        _overlays = new OverlayManager(Store, Shortcuts, Localizer);
        _tray = new TrayIcon(Store, Localizer, ShowMainWindow, Quit);
        _instance.OnShowRequested(ShowMainWindow, Dispatcher);

        if (!e.Args.Contains(LaunchArguments.Background))
        {
            ShowMainWindow();
        }

        Log.Info($"Started, {Store.Timers.Count} timers");
    }

    protected override void OnExit(ExitEventArgs e)
    {
        _clock?.Stop();
        if (_instance is not null)
        {
            Store.SaveNow();
        }

        _tray?.Dispose();
        _instance?.Dispose();
        base.OnExit(e);
    }

    private static string DataFolder(Environment.SpecialFolder root) =>
        Path.Combine(Environment.GetFolderPath(root), "Ringtime");
}
