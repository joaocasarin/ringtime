using System.Threading;
using System.Windows.Threading;

namespace Ringtime.App;

/// <summary>
/// Two copies would show every overlay twice and fight over the shortcuts, so a second copy only brings the
/// first one's window forward and quits.
/// </summary>
public sealed class SingleInstance : IDisposable
{
    private const string Name = @"Local\dev.casarin.ringtime";

    private readonly Mutex _mutex;
    private readonly EventWaitHandle _showRequest;
    private RegisteredWaitHandle? _wait;

    private SingleInstance(Mutex mutex, EventWaitHandle showRequest)
    {
        _mutex = mutex;
        _showRequest = showRequest;
    }

    /// <summary>Null when another copy is running; that copy has been asked to show its window.</summary>
    public static SingleInstance? Start(bool relaunched)
    {
        var showRequest = new EventWaitHandle(false, EventResetMode.AutoReset, Name + ".show");
        var mutex = new Mutex(false, Name);
        bool owned;
        try
        {
            // After a relaunch the previous copy may still be quitting, so wait for it instead of handing over to it.
            owned = mutex.WaitOne(relaunched ? TimeSpan.FromSeconds(5) : TimeSpan.Zero);
        }
        catch (AbandonedMutexException)
        {
            // The previous copy crashed without releasing it; the mutex is now ours.
            owned = true;
        }

        if (owned)
        {
            return new SingleInstance(mutex, showRequest);
        }

        showRequest.Set();
        mutex.Dispose();
        showRequest.Dispose();
        return null;
    }

    public void OnShowRequested(Action show, Dispatcher dispatcher) =>
        _wait = ThreadPool.RegisterWaitForSingleObject(
            _showRequest, (_, _) => dispatcher.BeginInvoke(show), null, Timeout.Infinite, executeOnlyOnce: false);

    public void Dispose()
    {
        _wait?.Unregister(null);
        _mutex.ReleaseMutex();
        _mutex.Dispose();
        _showRequest.Dispose();
    }
}
