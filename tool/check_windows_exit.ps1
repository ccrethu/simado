# Starts the built app, closes its window the way the "x" does and checks
# that it ends cleanly: exit code 0 and no crash report in Windows' event
# log. The "Windows build" workflow runs it on the fresh build:
#
#   pwsh tool\check_windows_exit.ps1 build\windows\x64\runner\Release\simado.exe
#
# "Quit" in the menu takes another way through the engine and is not
# checked: keys sent to the window (SendKeys, also after a click into it
# and with the window in front) did not reach the app on GitHub's runner.
param(
  [Parameter(Mandatory)] [string] $Exe,
  # Files to open at the start; none for the empty window.
  [string[]] $Files = @(),
  # Where to save a picture of the screen if the app does not end.
  [string] $Picture = ''
)

$ErrorActionPreference = 'Stop'

# Saves what is on the screen, to see afterwards why something did not work.
function Save-Screen([string] $path) {
  try {
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    $area = [Windows.Forms.SystemInformation]::VirtualScreen
    $bitmap = New-Object Drawing.Bitmap $area.Width, $area.Height
    $graphics = [Drawing.Graphics]::FromImage($bitmap)
    $graphics.CopyFromScreen($area.Location, [Drawing.Point]::Empty, $area.Size)
    $bitmap.Save($path)
    Write-Host "Screen saved to $path."
  } catch {
    Write-Host "No picture of the screen: $_"
  }
}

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
$ended = $app.WaitForExit(30000)
if ($ended) {
  $code = $app.ExitCode
  Write-Host ('Exit code: {0} (0x{0:X8})' -f $code)
} else {
  $app.Refresh()
  Write-Host "Not ended after 30 seconds. Responding: $($app.Responding)."
  if ($Picture) { Save-Screen $Picture }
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

if (!$ended) { throw 'The app did not end within 30 seconds after its window was closed.' }
if ($code -ne 0 -or $reports) { throw 'The app did not end cleanly.' }
Write-Host 'The app ended cleanly.'
