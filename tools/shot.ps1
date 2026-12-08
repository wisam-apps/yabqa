# Screenshot the emulator into توثيق/صور/شاشات/<name>.png
#   powershell -File tools/shot.ps1 03-الرئيسية [seconds-to-wait]
param([string]$Name, [double]$Wait = 1.5)
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
$dir = Join-Path $PSScriptRoot '..\توثيق\صور\شاشات'
New-Item -ItemType Directory -Force $dir | Out-Null
Start-Sleep -Milliseconds ($Wait * 1000)
& $adb shell screencap -p /sdcard/s.png
& $adb pull /sdcard/s.png (Join-Path $dir "$Name.png") | Out-Null
Resolve-Path (Join-Path $dir "$Name.png") | ForEach-Object Path
