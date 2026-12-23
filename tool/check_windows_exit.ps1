# Starts the built app, closes its window the way the "x" does and checks
# that it ends cleanly: exit code 0 and no crash report in Windows' event
# log. The "Windows build" workflow runs it on the fresh build:
#
#   pwsh tool\check_windows_exit.ps1 build\windows\x64\runner\Release\simado.exe
param(
  [Parameter(Mandatory)] [string] $Exe,
  # Files to open at the start; none for the empty window.
  [string[]] $Files = @()
)

$ErrorActionPreference = 'Stop'
$started = Get-Date
$start = @{ FilePath = $Exe; PassThru = $true }
if ($Files.Count -gt 0) { $start.ArgumentList = $Files }
$app = Start-Process @start
# Without the handle the exit code is lost once the process has ended.
$null = $app.Handle

for ($i = 0; $i -lt 60 -and $app.MainWindowHandle -eq 0; $i++) {
  Start-Sleep -Milliseconds 500
  $app.Refresh()
  if ($app.HasExited) { throw "The app ended by itself with code $($app.ExitCode)." }
}
if ($app.MainWindowHandle -eq 0) {
  $app.Kill()
  throw 'The app showed no window within 30 seconds.'
}
# Time for the first frame and the plugins.
Start-Sleep -Seconds 5

$null = $app.CloseMainWindow()
if (!$app.WaitForExit(30000)) {
  $app.Kill()
  throw 'The app did not end within 30 seconds after its window was closed.'
}
$code = $app.ExitCode
Write-Host ('Exit code: {0} (0x{0:X8})' -f $code)

# Crash reports reach the log a moment after the process is gone.
Start-Sleep -Seconds 10
$name = [IO.Path]::GetFileName($Exe)
$reports = Get-WinEvent -ErrorAction SilentlyContinue -FilterHashtable @{
  LogName = 'Application'; StartTime = $started
  ProviderName = 'Application Error', 'Windows Error Reporting', 'Application Hang'
} | Where-Object { $_.Message -match [regex]::Escape($name) }
foreach ($report in $reports) {
  Write-Host "--- $($report.ProviderName), $($report.TimeCreated)"
  Write-Host $report.Message
}

if ($code -ne 0 -or $reports) { throw 'The app did not end cleanly.' }
Write-Host 'The app ended cleanly.'
