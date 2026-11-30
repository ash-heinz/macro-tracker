"""Bind Flutter's integration test results to XCTest in the generated CI runner."""
from pathlib import Path

ios = Path(__file__).resolve().parents[1] / "ios"
project = ios / "Runner.xcodeproj/project.pbxproj"
source = project.read_text(encoding="utf-8")
reference = "sourcecode.swift; path = RunnerTests.swift"
if reference not in source:
    raise SystemExit("Expected Flutter 3.38.5 RunnerTests target in the generated project")
source = source.replace(reference, "sourcecode.c.objc; path = RunnerTests.m")
project.write_text(source.replace("RunnerTests.swift", "RunnerTests.m"), encoding="utf-8")
(ios / "RunnerTests/RunnerTests.m").write_text(
    "@import XCTest;\n@import integration_test;\nINTEGRATION_TEST_IOS_RUNNER(RunnerTests)\n",
    encoding="utf-8",
)
