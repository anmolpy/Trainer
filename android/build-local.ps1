param([string[]]$Tasks = @(':core:test', ':app:assembleDebug', ':app:testDebugUnitTest', ':app:lintDebug'))
$ErrorActionPreference = 'Stop'
if (-not $env:JAVA_HOME) { $env:JAVA_HOME = 'C:\Program Files\Java\jdk-21' }
$env:ANDROID_HOME = Join-Path $PSScriptRoot '.toolchain/sdk'
if (Test-Path "$PSScriptRoot/.toolchain/gradle-8.13/bin/gradle.bat") {
    & "$PSScriptRoot/.toolchain/gradle-8.13/bin/gradle.bat" -p $PSScriptRoot @Tasks --console plain
} else {
    & "$PSScriptRoot/gradlew.bat" -p $PSScriptRoot @Tasks --console plain
}
exit $LASTEXITCODE
