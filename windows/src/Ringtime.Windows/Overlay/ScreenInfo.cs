using System.Runtime.InteropServices;
using Ringtime.Models;
using Ringtime.Support;

namespace Ringtime.Overlay;

/// <summary>Screens in physical pixels, the unit overlay positions are saved in.</summary>
internal static class ScreenInfo
{
    public static OverlayFrame DefaultFrame(int slot)
    {
        var monitor = Native.MonitorFromPoint(default, Native.MONITOR_DEFAULTTOPRIMARY);
        var info = new Native.MONITORINFO { Size = Marshal.SizeOf<Native.MONITORINFO>() };
        Native.GetMonitorInfo(monitor, ref info);
        var scale = Native.GetDpiForMonitor(monitor, Native.MDT_EFFECTIVE_DPI, out var dpi, out _) == 0 ? dpi / 96.0 : 1;
        var work = info.Work;
        var area = new ScreenArea(work.Left, work.Top, work.Right - work.Left, work.Bottom - work.Top);
        return OverlayPlacement.DefaultFrame(slot, area, scale);
    }

    public static bool IsOnAnyScreen(OverlayFrame frame)
    {
        var rect = new Native.RECT { Left = frame.X, Top = frame.Y, Right = frame.X + frame.Width, Bottom = frame.Y + frame.Height };
        return Native.MonitorFromRect(ref rect, Native.MONITOR_DEFAULTTONULL) != 0;
    }
}
