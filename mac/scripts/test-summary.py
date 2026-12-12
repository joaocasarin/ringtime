#!/usr/bin/env python3
"""Prints a Markdown summary of a test run: results, failures and the app's code coverage by folder.

Usage: test-summary.py <path to .xcresult>. The workflows append it to the run's summary page."""
import collections
import json
import subprocess
import sys


def xcrun(*args):
    return json.loads(subprocess.run(["xcrun", *args], capture_output=True, text=True, check=True).stdout)


result_bundle = sys.argv[1]
summary = xcrun("xcresulttool", "get", "test-results", "summary", "--path", result_bundle)

print(f"### Tests: {summary['result']}")
print()
print(f"{summary['passedTests']} passed, {summary['failedTests']} failed, {summary['skippedTests']} skipped.")
if summary["runtimeWarnings"]:
    print(f"{len(summary['runtimeWarnings'])} runtime warnings.")
for failure in summary["testFailures"]:
    print(f"- **{failure['testName']}**: {failure['failureText']}")

try:
    report = xcrun("xccov", "view", "--report", "--json", result_bundle)
except subprocess.CalledProcessError:
    sys.exit(0)  # No coverage in a run that failed to build.

app = next((t for t in report["targets"] if t["name"].startswith("Ringtime.app")), None)
if app:
    folders = collections.defaultdict(lambda: [0, 0])
    for file in app["files"]:
        folder = file["path"].split("Sources/Ringtime/")[-1].split("/")[0]
        folders[folder][0] += file["coveredLines"]
        folders[folder][1] += file["executableLines"]
    print()
    print(f"### Coverage: {app['lineCoverage']:.1%}")
    print()
    print("| Folder | Lines covered |")
    print("|---|---|")
    for folder, (covered, total) in sorted(folders.items()):
        print(f"| {folder} | {covered / total:.0%} |")
