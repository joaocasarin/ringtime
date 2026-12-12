#!/usr/bin/env python3
"""Prints a Markdown summary of a test run: results, failures and the core library's code coverage by folder.

Usage: test-summary.py <results folder>. The workflows append it to the run's summary page."""
import collections
import glob
import os
import sys
import xml.etree.ElementTree as ET

TRX = "{http://microsoft.com/schemas/VisualStudio/TeamTest/2010}"


def find_files(folder, pattern, recursive=False):
    if recursive:
        return glob.glob(os.path.join(folder, "**", pattern), recursive=True)
    return glob.glob(os.path.join(folder, pattern))


results_folder = sys.argv[1]
trx_files = find_files(results_folder, "*.trx")
if not trx_files:
    sys.exit(f"No .trx files in {results_folder}.")

passed = failed = skipped = 0
failures = []
for path in sorted(trx_files):
    root = ET.parse(path).getroot()
    counters = root.find(f"{TRX}ResultSummary/{TRX}Counters")
    total = int(counters.get("total"))
    if "executed" in counters.attrib:
        skipped += total - int(counters.get("executed"))
    else:
        skipped += int(counters.get("notExecuted", 0))
    passed += int(counters.get("passed"))
    failed += int(counters.get("failed"))
    for result in root.iter(f"{TRX}UnitTestResult"):
        if result.get("outcome") != "Failed":
            continue
        message = result.findtext(f"{TRX}Output/{TRX}ErrorInfo/{TRX}Message", default="").strip()
        first_line = message.splitlines()[0] if message else "(no message)"
        failures.append((result.get("testName"), first_line))

print(f"### Tests: {'Passed' if failed == 0 else 'Failed'}")
print()
print(f"{passed} passed, {failed} failed, {skipped} skipped.")
for name, message in failures:
    print(f"- **{name}**: {message}")

coverage_files = find_files(results_folder, "*.cobertura.xml", recursive=True)
if not coverage_files:
    sys.exit(0)  # No coverage in a run that failed to build.

coverage = ET.parse(max(coverage_files, key=os.path.getmtime)).getroot()
package = next((p for p in coverage.iter("package") if p.get("name") == "Ringtime.Core"), None)
if package is not None:
    rate, heading = float(package.get("line-rate")), "Ringtime.Core"
else:
    rate, heading = float(coverage.get("line-rate")), "all packages"

# The report lists a file once for each class in it, so lines are merged per file before counting.
files = collections.defaultdict(dict)  # path under Ringtime.Core -> line number -> hits
for cls in coverage.iter("class"):
    filename = cls.get("filename", "").replace("\\", "/")
    if "Ringtime.Core/" not in filename:
        continue
    lines = files[filename.split("Ringtime.Core/", 1)[1]]
    for line in cls.iter("line"):
        number = line.get("number")
        lines[number] = max(lines.get(number, 0), int(line.get("hits")))

folders = collections.defaultdict(lambda: [0, 0])  # folder -> [covered, executable]
for relative_path, lines in files.items():
    parts = relative_path.split("/")
    folder = parts[0] if len(parts) > 1 else "(root)"
    folders[folder][0] += sum(1 for hits in lines.values() if hits > 0)
    folders[folder][1] += len(lines)

print()
print(f"### Coverage ({heading}): {rate:.1%}")
print()
print("| Folder | Lines covered |")
print("|---|---|")
for folder, (covered, executable) in sorted(folders.items()):
    if executable:
        print(f"| {folder} | {covered / executable:.0%} |")
