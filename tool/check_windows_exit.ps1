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
  [switch] $Quit,
  # Where to save a picture of the screen if the app does not end.
  [string] $Picture = ''
)

$ErrorActionPreference = 'Stop'
$user32 = Add-Type -PassThru -Name User32 -Namespace SimadoCheck -MemberDefinition @'
[DllImport("user32.dll")] public static extern bool IsWindow(IntPtr window);
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr window);
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr window, int[] rect);
[DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
[DllImport("user32.dll")] public static extern void mouse_event(uint flags, uint x, uint y, uint data, UIntPtr extra);
'@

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
$handle = $app.MainWindowHandle
# Time for the first frame and the plugins.
Start-Sleep -Seconds 5

if ($Quit) {
  # A click into the text, so that the window is in front and has the
  # keys; then the key of "Quit".
  $rect = New-Object int[] 4
  $null = $user32::GetWindowRect($handle, $rect)
  $x = $rect[0] + [int](($rect[2] - $rect[0]) / 4)
  $y = $rect[1] + [int](($rect[3] - $rect[1]) / 2)
  $null = $user32::SetCursorPos($x, $y)
  $user32::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero)
  $user32::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
  Start-Sleep -Seconds 1
  $null = $user32::SetForegroundWindow($handle)
  Start-Sleep -Seconds 1
  Write-Host "The window is in front: $($user32::GetForegroundWindow() -eq $handle)."
  $keys = New-Object -ComObject WScript.Shell
  # A new tab first: if the app then stays, its picture shows by the
  # second tab whether keys reached it at all.
  $keys.SendKeys('^n')
  Start-Sleep -Seconds 2
  $keys.SendKeys('^q')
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
  $open = $user32::IsWindow($handle)
  $app.Refresh()
  Write-Host "Not ended after 30 seconds. Window still open: $open. Responding: $($app.Responding)."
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

if (!$ended) { throw 'The app did not end within 30 seconds after it was told to.' }
if ($code -ne 0 -or $reports) { throw 'The app did not end cleanly.' }
Write-Host 'The app ended cleanly.'
