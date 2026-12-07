param([switch]$SkipNative)
$ErrorActionPreference = 'Stop'
$taskRoot = $PSScriptRoot
if (Test-Path (Join-Path $taskRoot 'data\pending-restore.json')) { throw 'Stop the LHDC session and restore Bluetooth before replacing binaries.' }
$csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$engineRoot = Join-Path $taskRoot 'engine\A2DPWB-2.0.1'
$blueCasterRoot = Join-Path $taskRoot 'engine\BlueCaster-3.0.6'
if ((!(Test-Path (Join-Path $blueCasterRoot 'bluecaster-core.exe'))) -or
    (!(Test-Path (Join-Path $blueCasterRoot 'bluecaster-driver.exe'))) -or
    (!(Test-Path (Join-Path $blueCasterRoot 'licenses\README.txt')))) {
    $download = Join-Path $taskRoot 'tools\downloads'
    New-Item -ItemType Directory -Path $download -Force | Out-Null
    $archive = Join-Path $download 'BlueCaster-3.0.6-win64-portable.zip'
    if (!(Test-Path -LiteralPath $archive)) {
        Invoke-WebRequest -UseBasicParsing -Uri 'https://github.com/SeiyaFunaokaJP/BlueCaster/releases/download/v3.0.6/BlueCaster-3.0.6-win64-portable.zip' -OutFile $archive
    }
    if ((Get-FileHash -LiteralPath $archive).Hash -ne 'C5058F69DCF48F3E54D63F028BDF2A8720AA211A1A3FB05BE61E5C8B78F71794') {
        throw "BlueCaster archive SHA256 mismatch. Replace the download at $archive."
    }
    Expand-Archive -LiteralPath $archive -DestinationPath $download -Force
    $source = Join-Path $download 'BlueCaster-3.0.6'
    New-Item -ItemType Directory -Path $blueCasterRoot -Force | Out-Null
    foreach ($name in @('bluecaster-core.exe', 'bluecaster-driver.exe', 'licenses')) {
        Copy-Item -LiteralPath (Join-Path $source $name) -Destination $blueCasterRoot -Recurse -Force
    }
}
foreach ($binary in @{
    'bluecaster-core.exe' = '84702113ED28440F79718E7A4620971A25455217880A08716EE5D956D4DAA215'
    'bluecaster-driver.exe' = '193071772F89B5FA0849A404C4E120BAB4667B7DC8BD987604FCBB4F7E20F786'
}.GetEnumerator()) {
    if ((Get-FileHash -LiteralPath (Join-Path $blueCasterRoot $binary.Key)).Hash -ne $binary.Value) {
        throw "BlueCaster binary SHA256 mismatch: $($binary.Key)"
    }
}
if(!$SkipNative) {
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
$visualStudio = & $vswhere -latest -products '*' -property installationPath
$vcvars = Join-Path $visualStudio 'VC\Auxiliary\Build\vcvars64.bat'
Push-Location $taskRoot
try {
    $nativeCommand = '"' + $vcvars + '" >nul && cl.exe /nologo /EHsc /O2 /MT /std:c++17 src\AudioControl.cpp /Fe:AudioControl.exe /Fo:src\AudioControl.obj ole32.lib uuid.lib'
    & cmd.exe /d /c $nativeCommand
    if ($LASTEXITCODE -ne 0) { throw 'Audio control compilation failed' }
    $earbudCommand = '"' + $vcvars + '" >nul && cl.exe /nologo /EHsc /O2 /MT /std:c++17 src\EarbudControl.cpp /Fe:EarbudControl.exe /Fo:src\EarbudControl.obj ws2_32.lib ole32.lib uuid.lib'
    & cmd.exe /d /c $earbudCommand
    if ($LASTEXITCODE -ne 0) { throw 'Earbud control compilation failed' }
} finally { Pop-Location }
}
$coreHash = (Get-FileHash (Join-Path $engineRoot 'a2dpwb-core.exe') -Algorithm SHA256).Hash
$driverHash = (Get-FileHash (Join-Path $engineRoot 'a2dpwb-driver.exe') -Algorithm SHA256).Hash
$audioHash = (Get-FileHash (Join-Path $taskRoot 'AudioControl.exe') -Algorithm SHA256).Hash
$earbudHash = (Get-FileHash (Join-Path $taskRoot 'EarbudControl.exe') -Algorithm SHA256).Hash
$integrity = 'internal static class EngineIntegrity { internal const string Core = "' + $coreHash + '"; internal const string Driver = "' + $driverHash + '"; internal const string Audio = "' + $audioHash + '"; internal const string Earbud = "' + $earbudHash + '"; }'
[IO.File]::WriteAllText((Join-Path $taskRoot 'src\Integrity.cs'), $integrity, [Text.Encoding]::UTF8)
& $csc /nologo /target:winexe /platform:x64 /optimize+ /utf8output /win32manifest:"$taskRoot\src\app.manifest" /r:System.Windows.Forms.dll /r:System.Drawing.dll /r:System.Web.Extensions.dll /out:"$taskRoot\LHDC-Switch.exe" "$taskRoot\src\Program.cs" "$taskRoot\src\Integrity.cs" "$taskRoot\src\EngineClient.cs" "$taskRoot\src\ModernForm.cs" "$taskRoot\src\TraySupport.cs" "$taskRoot\src\EarbudPanel.cs" "$taskRoot\src\AssemblyInfo.cs"
if ($LASTEXITCODE -ne 0) { throw 'C# compilation failed' }
Write-Output 'Built LHDC-Switch.exe'
