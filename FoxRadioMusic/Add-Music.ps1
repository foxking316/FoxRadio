#requires -Version 5.1
$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}

$here = $PSScriptRoot
$vodka = Split-Path -Parent $here
$pkg = Join-Path $vodka 'packages\FoxRadio'
$libDir = Join-Path $pkg 'scripts\lib'
$userModule = Join-Path $libDir 'user_music.luau'
$outDir = Join-Path $vodka 'scripts\FoxRadioUserMusic'

Write-Host '狐狸的电台 - 音乐导入'
Write-Host "游戏目录: $vodka"

if (-not (Test-Path -LiteralPath $pkg)) {
    Write-Host '找不到 packages\FoxRadio。请确认本文件夹在 VODKA 根目录下，且已经解压了整合包的 packages 文件夹。'
    exit 1
}
if (-not (Test-Path -LiteralPath $libDir)) {
    New-Item -ItemType Directory -Path $libDir -Force | Out-Null
}

$ffmpeg = (Get-Command ffmpeg.exe -ErrorAction SilentlyContinue | Select-Object -First 1).Source
$ffprobe = (Get-Command ffprobe.exe -ErrorAction SilentlyContinue | Select-Object -First 1).Source
if (-not $ffmpeg -or -not $ffprobe) {
    Write-Host '找不到 ffmpeg / ffprobe。请先安装 ffmpeg 并把它加入 PATH，再重新运行 Add-Music.cmd。'
    Write-Host '（只需要在放新歌时用一次；.opus 文件也一样需要 ffprobe 读取时长。）'
    exit 1
}

$running = Get-Process -Name vodka -ErrorAction SilentlyContinue
if ($running) {
    Write-Host '警告：检测到 VODKA 正在运行。建议先关闭游戏再导入，否则热重载可能让轮盘里出现多个“狐狸的电台”。'
}

$exts = @('.mp3', '.flac', '.m4a', '.aac', '.wav', '.ogg', '.opus')
$audios = @(Get-ChildItem -LiteralPath $here -File -ErrorAction SilentlyContinue |
    Where-Object { $exts -contains $_.Extension.ToLowerInvariant() } |
    Sort-Object Name)

New-Item -ItemType Directory -Path $outDir -Force | Out-Null
Get-ChildItem -LiteralPath $outDir -File -Filter 'user_*' -ErrorAction SilentlyContinue |
    Remove-Item -Force -ErrorAction SilentlyContinue

if ($audios.Count -eq 0) {
    [System.IO.File]::WriteAllText($userModule, "-- 由 FoxRadioMusic/Add-Music.ps1 自动生成；当前没有外部歌曲`nreturn {}`n", (New-Object System.Text.UTF8Encoding($false)))
    Write-Host 'FoxRadioMusic 里没有音频文件，已清空自定义歌单。'
    exit 0
}

$inv = [System.Globalization.CultureInfo]::InvariantCulture
function Fmt-Num([double]$v) { return $v.ToString('0.######', $inv) }

$lines = New-Object System.Collections.Generic.List[string]
$lines.Add('-- 由 FoxRadioMusic/Add-Music.ps1 自动生成（重新运行会覆盖本文件）')
$lines.Add('return {')
$idx = 0
$okCount = 0

foreach ($f in $audios) {
    $idx++
    $title = [System.IO.Path]::GetFileNameWithoutExtension($f.Name)
    $escaped = $title.Replace('\', '\\').Replace('"', '\"').Replace("`r", ' ').Replace("`n", ' ')
    Write-Host "[$idx] 处理: $($f.Name)"

    $durText = (& $ffprobe -v error -show_entries format=duration -of csv=p=0 $f.FullName 2>$null | Select-Object -First 1)
    $dur = 0.0
    if (-not [double]::TryParse(($durText + '').Trim(), [System.Globalization.NumberStyles]::Float, $inv, [ref]$dur) -or $dur -le 0) {
        Write-Host "    跳过：无法读取音频时长"
        continue
    }

    $chunkLines = New-Object System.Collections.Generic.List[string]
    $start = 0.0
    $n = 1
    $ok = $true
    while ($start -lt ($dur - 0.2)) {
        $seg = [Math]::Min(150.0, $dur - $start)
        $outName = ('user_{0:D3}_{1}.opus' -f $idx, $n)
        $outFile = Join-Path $outDir $outName
        & $ffmpeg -y -hide_banner -loglevel error -ss (Fmt-Num $start) -t (Fmt-Num $seg) -i $f.FullName -vn -c:a libopus -b:a 160k -application audio $outFile 2>$null
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $outFile)) {
            Write-Host "    转换失败：第 $n 段"
            $ok = $false
            break
        }
        $cdText = (& $ffprobe -v error -show_entries format=duration -of csv=p=0 $outFile 2>$null | Select-Object -First 1)
        $cd = 0.0
        [void][double]::TryParse(($cdText + '').Trim(), [System.Globalization.NumberStyles]::Float, $inv, [ref]$cd)
        if ($cd -le 0) { $cd = $seg }
        $chunkLines.Add(('                {{ file = "FoxRadioUserMusic/{0}", len = {1} }},' -f $outName, (Fmt-Num $cd)))
        $start += $seg
        $n++
    }

    if (-not $ok -or $chunkLines.Count -eq 0) {
        Get-ChildItem -LiteralPath $outDir -File -Filter ("user_{0:D3}_*.opus" -f $idx) -ErrorAction SilentlyContinue |
            Remove-Item -Force -ErrorAction SilentlyContinue
        continue
    }

    $lines.Add('    {')
    $lines.Add(('        title = "{0}",' -f $escaped))
    $lines.Add('        artist = "",')
    $lines.Add('        chunks = {')
    foreach ($cl in $chunkLines) { $lines.Add($cl) }
    $lines.Add('        },')
    $lines.Add('        lrc = "",')
    $lines.Add('    },')
    $okCount++
    Write-Host "    完成：$($chunkLines.Count) 段"
}

$lines.Add('}')
[System.IO.File]::WriteAllText($userModule, ($lines -join "`n") + "`n", (New-Object System.Text.UTF8Encoding($false)))

Write-Host ''
Write-Host "完成：共导入 $okCount 首。自定义音乐没有歌词图，所以不会显示歌词。"
Write-Host '接下来重启 VODKA 游戏即可在 F2 点歌台里看到这些歌（接在内置 5 首后面）。'
