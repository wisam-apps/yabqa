# Creates the release signing key in <project>\keys and writes app\android\key.properties.
# The password is typed here by the owner and never leaves this machine. Both files are git-ignored.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$keys = Join-Path $root 'keys'
$jks = Join-Path $keys 'yabqa-release.jks'
$props = Join-Path $root 'app\android\key.properties'
$keytool = 'C:\Program Files\Microsoft\jdk-17.0.21.103-hotspot\bin\keytool.exe'

if (Test-Path $jks) { Write-Host 'A key already exists. Not touching it.' -ForegroundColor Yellow; exit 1 }
New-Item -ItemType Directory -Force $keys | Out-Null

function Read-Plain($prompt) {
  $s = Read-Host $prompt -AsSecureString
  [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($s))
}
while ($true) {
  $p1 = Read-Plain 'Choose a password for the key (8+ characters, English letters/numbers)'
  $p2 = Read-Plain 'Type it again'
  if ($p1 -ne $p2) { Write-Host 'They do not match, try again.' -ForegroundColor Red; continue }
  if ($p1.Length -lt 8 -or $p1 -notmatch '^[\x21-\x7E]+$') { Write-Host 'Use 8+ English letters, numbers or symbols, no spaces.' -ForegroundColor Red; continue }
  break
}

# keytool rejects the Arabic folder name in a path ("Bad pathname"), so it gets a bare file name from inside the folder.
Push-Location $keys
try {
  & $keytool -genkeypair -keystore 'yabqa-release.jks' -alias yabqa -keyalg RSA -keysize 2048 -validity 10000 `
    -storepass $p1 -keypass $p1 -dname 'CN=Wisam, O=Yabqa' -noprompt
} finally { Pop-Location }
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $jks)) { throw 'keytool failed' }

# Relative ASCII path: Java reads .properties as Latin-1, so the Arabic project path would break.
$esc = $p1.Replace('\', '\\')
@"
storeFile=../../../keys/yabqa-release.jks
storePassword=$esc
keyAlias=yabqa
keyPassword=$esc
"@ | Set-Content -Encoding ascii $props

Write-Host ''
Write-Host "Done. Key: $jks" -ForegroundColor Green
Write-Host 'BACK IT UP NOW: copy the keys folder and the password to a USB stick and to Google Drive.' -ForegroundColor Yellow
Write-Host 'If this key is lost, the app can never be updated on any store.' -ForegroundColor Yellow
