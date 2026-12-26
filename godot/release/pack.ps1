# 把匯出好的執行檔、玩法說明、授權聲明包成一個 zip，給別人試玩。
# 先匯出執行檔，再執行：
#   powershell -ExecutionPolicy Bypass -File godot\release\pack.ps1
param([string]$BuildDir = 'D:\Project\DiceFight-Build')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem

$godot = Split-Path $PSScriptRoot
$exe = Join-Path $BuildDir 'DICE FIGHT.exe'
if (-not (Test-Path $exe)) { throw "找不到執行檔，請先匯出：$exe" }

# 專案和執行檔的版本號要一樣，不然是忘了改其中一邊，或忘了重新匯出
if ((Get-Content "$godot\project.godot" -Raw -Encoding UTF8) -notmatch 'config/version="([^"]+)"') { throw '專案沒有版本號' }
$version = $Matches[1]
$built = (Get-Item $exe).VersionInfo.FileVersion
if ($built -ne "$version.0") { throw "版本號不一致：專案是 $version，執行檔是 $built" }

$newer = Get-ChildItem $godot -Recurse -File |
	Where-Object { $_.FullName -notmatch '\\(\.godot|tests|release)\\' -and $_.LastWriteTime -gt (Get-Item $exe).LastWriteTime }
if ($newer) { Write-Warning "有 $(@($newer).Count) 個檔案比執行檔新，可能要先重新匯出（例如 $(@($newer)[0].Name)）" }

$zip = Join-Path $BuildDir "DICE_FIGHT_v${version}_Windows.zip"
$temp = "$zip.tmp"
if (Test-Path $temp) { Remove-Item $temp }
$archive = [IO.Compression.ZipFile]::Open($temp, 'Create', [Text.Encoding]::UTF8)
try {
	[void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $exe, 'DICE FIGHT/DICE FIGHT.exe')
	foreach ($file in Get-ChildItem $PSScriptRoot -Filter *.txt) {
		$text = [IO.File]::ReadAllText($file.FullName).Replace('{version}', $version)
		$writer = New-Object IO.StreamWriter($archive.CreateEntry("DICE FIGHT/$($file.Name)").Open(), (New-Object Text.UTF8Encoding($true)))
		$writer.Write($text)
		$writer.Dispose()
	}
} finally { $archive.Dispose() }
Move-Item $temp $zip -Force
"完成：$zip（$([math]::Round((Get-Item $zip).Length / 1MB)) MB）"
