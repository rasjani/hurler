from pathlib import Path

from invoke import task


PROJECT_FILE = "Hurler.xcodeproj"
SCHEME = "Hurler"
DERIVED_DATA_PATH = Path("DerivedData")
APP_BUNDLE_PATH = DERIVED_DATA_PATH / "Build/Products/Debug-iphonesimulator/Hurler.app"
SIMULATOR_NAME = "iPhone 16 Pro"
SIMULATOR_OS = "18.4"
SIMULATOR_UDID = "32B8BFBF-23D5-4CE4-8935-7F6E367B4164"


def xcode_destination(name: str = SIMULATOR_NAME, os_version: str = SIMULATOR_OS) -> str:
    return f"platform=iOS Simulator,name={name},OS={os_version}"


@task(name="start-simulator")
def start_simulator(context, udid: str = SIMULATOR_UDID):
    context.run(f"xcrun simctl boot {udid}", warn=True, pty=True)
    context.run("open -a Simulator", pty=True)


@task
def compile(context, name: str = SIMULATOR_NAME, os_version: str = SIMULATOR_OS):
    destination = xcode_destination(name=name, os_version=os_version)
    context.run(
        "xcodebuild "
        f"-project {PROJECT_FILE} "
        f"-scheme {SCHEME} "
        f"-destination '{destination}' "
        f"-derivedDataPath {DERIVED_DATA_PATH} "
        "CODE_SIGNING_ALLOWED=NO "
        "build",
        pty=True,
    )


@task(pre=[compile, start_simulator])
def install(context, udid: str = SIMULATOR_UDID):
    context.run(
        f"xcrun simctl install {udid} {APP_BUNDLE_PATH}",
        pty=True,
    )


@task(name="run-tests")
def run_tests(context, name: str = SIMULATOR_NAME, os_version: str = SIMULATOR_OS):
    destination = xcode_destination(name=name, os_version=os_version)
    context.run(
        "xcodebuild "
        f"-project {PROJECT_FILE} "
        f"-scheme {SCHEME} "
        f"-destination '{destination}' "
        f"-derivedDataPath {DERIVED_DATA_PATH} "
        "CODE_SIGNING_ALLOWED=NO "
        "test",
        pty=True,
    )


@task
def swiftlint(context):
    context.run("swiftlint lint", pty=True)
