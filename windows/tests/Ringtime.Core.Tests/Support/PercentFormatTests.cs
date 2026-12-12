using Ringtime.Support;
using Xunit;

namespace Ringtime.Tests.Support;

public sealed class PercentFormatTests
{
    [Theory]
    [InlineData(0.15, "15%")]
    [InlineData(0.6, "60%")]
    [InlineData(0.761, "76%")]
    [InlineData(1, "100%")]
    public void PercentTruncatesFraction(double fraction, string expected) =>
        Assert.Equal(expected, PercentFormat.ToText(fraction));
}
