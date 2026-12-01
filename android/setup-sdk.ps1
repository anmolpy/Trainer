$ErrorActionPreference = 'Stop'
if (-not $env:JAVA_HOME) { $env:JAVA_HOME = 'C:\Program Files\Java\jdk-21' }
$env:ANDROID_HOME = Join-Path $PSScriptRoot '.toolchain/sdk'
$manager = Join-Path $PSScriptRoot '.toolchain/sdk-extract/cmdline-tools/bin/sdkmanager.bat'
# sdkmanager prompts for any licenses needed by these specific packages.
& $manager "--sdk_root=$env:ANDROID_HOME" 'platforms;android-36' 'build-tools;35.0.0' 'platform-tools'
exit $LASTEXITCODE
