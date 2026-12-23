# Plays the Windows build on a real copy of Windows and takes pictures of it.
# The "Windows check" workflow runs this on a machine GitHub lends us, since
# Dusk is made on a Mac. That machine has no graphics card: Windows draws
# everything in software, so it proves the game works, not how fast it is.
#   pwsh tools/windows_check.ps1 <folder with Dusk.exe> <folder for pictures>
param([string]$Game, [string]$Out)
$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Force $Out | Out-Null
$Out = (Resolve-Path $Out).Path
$exe = Join-Path (Resolve-Path $Game).Path "Dusk.exe"
$data = Join-Path $env:APPDATA "Godot\app_userdata\Dusk"
$failed = @()

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public static class Keys2 {
  [DllImport("user32.dll")] static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
  [DllImport("user32.dll")] static extern uint MapVirtualKey(uint code, uint kind);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr window);
  public static void Down(byte vk) { keybd_event(vk, (byte)MapVirtualKey(vk, 0), 0, UIntPtr.Zero); }
  public static void Up(byte vk) { keybd_event(vk, (byte)MapVirtualKey(vk, 0), 2, UIntPtr.Zero); }
}
"@

function Press([string]$key, [int]$ms = 400) {
  $vk = [byte][char]$key
  [Keys2]::Down($vk); Start-Sleep -Milliseconds $ms; [Keys2]::Up($vk); Start-Sleep -Milliseconds 600
}

# Saves the screen, and returns how many different colours are in it. A blank
# or frozen window has only a few.
function Photo([string]$name) {
  $area = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  $picture = New-Object System.Drawing.Bitmap $area.Width, $area.Height
  $pen = [System.Drawing.Graphics]::FromImage($picture)
  $pen.CopyFromScreen($area.Location, [System.Drawing.Point]::Empty, $area.Size)
  $picture.Save((Join-Path $Out "$name.png"))
  $colours = @{}
  for ($x = 0; $x -lt $area.Width; $x += 9) { for ($y = 0; $y -lt $area.Height; $y += 9) { $colours[$picture.GetPixel($x, $y).ToArgb()] = 1 } }
  $pen.Dispose(); $picture.Dispose()
  Write-Host "$name.png: $($colours.Count) colours"
  return $colours.Count
}

$info = (Get-Item $exe).VersionInfo
Write-Host "Dusk.exe: '$($info.ProductName)' $($info.FileVersion)"
if ($info.ProductName -ne "Dusk") { $failed += "Dusk.exe has no name of its own" }
$icon = [System.Drawing.Icon]::ExtractAssociatedIcon($exe).ToBitmap()
$icon.Save((Join-Path $Out "icon.png"))

# 1. Start it as a friend would, begin a new game and look around.
$log = Join-Path $Out "play.log"
$p = Start-Process $exe -ArgumentList "--log-file", "`"$log`"" -PassThru
Start-Sleep 60
if ($p.HasExited) { $failed += "it closed by itself (code $($p.ExitCode))" }
else {
  [Keys2]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
  if ((Photo "1-title") -lt 500) { $failed += "the title screen looks blank" }
  Press "J"; Start-Sleep 8; Photo "2-new-game" | Out-Null
  Press "J"; Start-Sleep 45
  if ((Photo "3-story") -lt 300) { $failed += "the opening looks blank" }
  1..6 | ForEach-Object { Press "J"; Start-Sleep 4 }
  Photo "4-story" | Out-Null
  if ($p.HasExited) { $failed += "it closed while playing (code $($p.ExitCode))" }
  else {
    $p.CloseMainWindow() | Out-Null
    if (-not $p.WaitForExit(30000)) { $failed += "it did not close when asked"; $p.Kill() }
  }
}
Get-ChildItem $data -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notmatch "cache" } | ForEach-Object { Write-Host "saved: $($_.Name) $($_.Length) bytes" }
if (-not (Get-ChildItem $data -Filter "*.json" -ErrorAction SilentlyContinue)) { $failed += "no save was written" }

# 2. Visit places all over the game with its own benchmark. Ignore the speed.
$bench = Join-Path $Out "places.log"
$p = Start-Process $exe -ArgumentList "--audio-driver", "Dummy", "--log-file", "`"$bench`"", "--", "--bench=quick", "--bench-suite=all", "--bench-graphics=low", "--bench-only=quay,willow,works,cottage,fire_city" -PassThru
$end = (Get-Date).AddMinutes(12); $shots = 0
while (-not $p.HasExited -and (Get-Date) -lt $end) {
  Start-Sleep 20
  if ($shots -lt 6 -and -not $p.HasExited) { $shots++; Photo "place-$shots" | Out-Null }
}
if (-not $p.HasExited) { $p.Kill(); Write-Host "places: stopped after 12 minutes" }
Start-Sleep 2

foreach ($file in $log, $bench) {
  if (-not (Test-Path $file)) { $failed += "no log at $file"; continue }
  Write-Host "--- $(Split-Path $file -Leaf)"; Get-Content $file | Select-Object -Last 60
  if (Select-String -Path $file -Pattern "SCRIPT ERROR|Failed to load|crash" -Quiet) { $failed += "errors in $(Split-Path $file -Leaf)" }
}
if ($failed) { $failed | ForEach-Object { Write-Host "FAIL: $_" }; exit 1 }
Write-Host "PASS"
