# Starts the built app, ends it and checks that it ended cleanly: exit
# code 0 and no crash report in Windows' event log. It ends it the way the
# "x" of the window does, or with -Quit the way "Quit" in the menu does
# (by its key, Ctrl+Q): the two take different ways through the engine.
# The "Windows build" workflow runs it on the fresh build:
#
#   pwsh tool\check_windows_exit.ps1 build\windows\x64\runner\Release\simado.exe
param(
  [Parameter(Mandatory)] [string] $Exe,
  # Files to open at the start; none for the empty window.
  [string[]] $Files = @(),
  # End it with "Quit" (Ctrl+Q), not by closing the window.
  [switch] $Quit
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
$handle = $app.MainWindowHandle
# Time for the first frame and the plugins.
Start-Sleep -Seconds 5

if ($Quit) {
  $shell = New-Object -ComObject WScript.Shell
  if (!$shell.AppActivate($app.Id)) {
    $app.Kill()
    throw 'The window could not be brought to the front for Ctrl+Q.'
  }
  Start-Sleep -Seconds 1
  $shell.SendKeys('^q')
} else {
  $null = $app.CloseMainWindow()
}
$ended = $app.WaitForExit(30000)
if ($ended) {
  $code = $app.ExitCode
  Write-Host ('Exit code: {0} (0x{0:X8})' -f $code)
} else {
  # Still there. With its window gone it hangs while shutting down; with
  # the window still open it never got the message or the key.
  $window = Add-Type -PassThru -Name Window -Namespace SimadoCheck -MemberDefinition `
    '[DllImport("user32.dll")] public static extern bool IsWindow(IntPtr window);'
  $open = $window::IsWindow($handle)
  $app.Refresh()
  Write-Host "Not ended after 30 seconds. Window still open: $open. Responding: $($app.Responding)."
  $app.Kill()
}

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

if (!$ended) { throw 'The app did not end within 30 seconds after it was told to.' }
if ($code -ne 0 -or $reports) { throw 'The app did not end cleanly.' }
Write-Host 'The app ended cleanly.'
