using Ringtime.Models;
using Ringtime.Overlay;
using Ringtime.Support;
using Xunit;

namespace Ringtime.Tests.Shared;

/// <summary>The behavior every Ringtime app shares, from shared/test-cases/.</summary>
public sealed class SharedCaseTests
{
    // Time text, countdown, overlay sizes and placement, editor choices

    public sealed record TimeCase(double Seconds, string Text);

    public sealed record CountdownCase(double Duration, double WarnBefore, double Countdown);

    public sealed record SizeValue(double Width, double Height);

    public sealed record SizeCase(SizeValue Requested, SizeValue Allowed);

    public sealed record FrameCase(SharedCases.Rect Saved, SharedCases.Rect Shown);

    public sealed record SizeLimitsFile(List<SizeCase> Sizes, List<FrameCase> Frames);

    public sealed record PlacementCase(SharedCases.Rect Area, int Slot, SharedCases.Rect Frame);

    public sealed record PlacementFile(List<PlacementCase> Cases);

    public sealed record OptionsFile(List<string> Symbols, List<string> Sounds);

    public static TheoryData<TimeCase> TimeCases() =>
        new(SharedCases.Load<List<TimeCase>>("time-format.json"));

    public static TheoryData<CountdownCase> CountdownCases() =>
        new(SharedCases.Load<List<CountdownCase>>("countdown.json"));

    public static TheoryData<SizeCase> SizeCases() =>
        new(SharedCases.Load<SizeLimitsFile>("overlay-size-limits.json").Sizes);

    public static TheoryData<FrameCase> FrameCases() =>
        new(SharedCases.Load<SizeLimitsFile>("overlay-size-limits.json").Frames);

    public static TheoryData<PlacementCase> PlacementCases() =>
        new(SharedCases.Load<PlacementFile>("overlay-placement.json").Cases);

    [Theory]
    [MemberData(nameof(TimeCases))]
    public void TimeTextMatchesSharedCase(TimeCase timeCase) =>
        Assert.Equal(timeCase.Text, TimeFormat.ToText(timeCase.Seconds));

    [Theory]
    [MemberData(nameof(CountdownCases))]
    public void CountdownMatchesSharedCase(CountdownCase countdownCase) =>
        Assert.Equal(
            countdownCase.Countdown,
            new TimerItem { Duration = countdownCase.Duration, WarnBefore = countdownCase.WarnBefore }.Countdown);

    [Theory]
    [MemberData(nameof(SizeCases))]
    public void AllowedSizeMatchesSharedCase(SizeCase sizeCase) =>
        Assert.Equal(
            new OverlaySize(sizeCase.Allowed.Width, sizeCase.Allowed.Height),
            OverlayMetrics.AllowedSize(new OverlaySize(sizeCase.Requested.Width, sizeCase.Requested.Height)));

    [Theory]
    [MemberData(nameof(FrameCases))]
    public void AllowedFrameMatchesSharedCase(FrameCase frameCase) =>
        Assert.Equal(ToFrame(frameCase.Shown), OverlayMetrics.AllowedFrame(ToFrame(frameCase.Saved)));

    [Theory]
    [MemberData(nameof(PlacementCases))]
    public void DefaultFrameMatchesSharedCase(PlacementCase placementCase)
    {
        var area = placementCase.Area;
        var screen = new ScreenArea((int)area.Left, (int)area.Top, (int)area.Width, (int)area.Height);

        Assert.Equal(ToFrame(placementCase.Frame), OverlayPlacement.DefaultFrame(placementCase.Slot, screen, 1));
    }

    [Fact]
    public void TimerOptionsMatchSharedFile()
    {
        var file = SharedCases.Load<OptionsFile>("timer-options.json");

        Assert.Equal(file.Symbols, TimerOptions.Symbols);
        Assert.Equal(file.Sounds, TimerOptions.Sounds);
    }

    private static OverlayFrame ToFrame(SharedCases.Rect rect) =>
        new((int)rect.Left, (int)rect.Top, (int)rect.Width, (int)rect.Height);
}
