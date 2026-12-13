using System.Runtime.ExceptionServices;
using System.Windows.Threading;

namespace Ringtime.Tests.Support;

/// <summary>WPF windows and the hotkey window need a single-threaded apartment with a message loop, which test threads lack.</summary>
internal static class Sta
{
    public static void Run(Action test)
    {
        ExceptionDispatchInfo? failure = null;
        var thread = new Thread(() =>
        {
            try
            {
                test();
            }
            catch (Exception exception)
            {
                failure = ExceptionDispatchInfo.Capture(exception);
            }
            finally
            {
                Dispatcher.CurrentDispatcher.InvokeShutdown();
            }
        });
        thread.SetApartmentState(ApartmentState.STA);
        thread.Start();
        thread.Join();
        failure?.Throw();
    }

    /// <summary>Handles the messages already waiting, such as a posted WM_HOTKEY.</summary>
    public static void HandlePendingMessages()
    {
        var frame = new DispatcherFrame();
        Dispatcher.CurrentDispatcher.BeginInvoke(DispatcherPriority.Background, () => frame.Continue = false);
        Dispatcher.PushFrame(frame);
    }
}
