# SPMod (三方人质模组) v0.4.6 一键安装脚本 —— 适用 Standard Procedures 1.0.6
# 一般无需参数：双击“一键安装.bat”即可；也可手动指定目录：
#   powershell -ExecutionPolicy Bypass -File .\install.ps1 -GameDir "你的游戏目录"
param(
    [string]$GameDir = "",
    [switch]$Force
)
$ErrorActionPreference = "Stop"
$VANILLA_MD5 = "5ee4659253f835655db0eb5a4aeed207"
$MOD_MD5     = "b2c57b109926e743163b5d2afa347f6a"

function Find-GameDir {
    $cands = New-Object System.Collections.Generic.List[string]
    # 1) 注册表里的 Steam 安装位置
    try {
        $sp = (Get-ItemProperty -Path "HKCU:\Software\Valve\Steam" -ErrorAction SilentlyContinue).SteamPath
        if ($sp) { $cands.Add($sp) }
    } catch {}
    try {
        $sp2 = (Get-ItemProperty -Path "HKLM:\SOFTWARE\WOW6432Node\Valve\Steam" -ErrorAction SilentlyContinue).InstallPath
        if ($sp2) { $cands.Add($sp2) }
    } catch {}
    $cands.Add("D:\steam")
    $cands.Add("C:\Program Files (x86)\Steam")
    $cands.Add("C:\Steam")
    $libs = New-Object System.Collections.Generic.List[string]
    foreach ($c in $cands) {
        if ($c -and -not $libs.Contains($c)) { $libs.Add($c) }
        $vdf = Join-Path $c "steamapps\libraryfolders.vdf"
        if (Test-Path -LiteralPath $vdf) {
            try {
                $txt = Get-Content -LiteralPath $vdf -Raw -Encoding UTF8
                foreach ($m in [regex]::Matches($txt, '"path"\s+"([^"]+)"')) {
                    $p = $m.Groups[1].Value -replace '\\\\', '\'
                    if ($p -and -not $libs.Contains($p)) { $libs.Add($p) }
                }
            } catch {}
        }
    }
    foreach ($lib in $libs) {
        $d = Join-Path $lib "steamapps\common\Standard Procedures"
        if ((Test-Path -LiteralPath (Join-Path $d "Standard_Procedures.exe")) -and
            (Test-Path -LiteralPath (Join-Path $d "Standard_Procedures.pck"))) { return $d }
    }
    return ""
}

Write-Host "========== SPMod v0.4.6 一键安装 =========="
$src = Join-Path $PSScriptRoot "Standard_Procedures.pck"
if (-not (Test-Path -LiteralPath $src)) { Write-Host "找不到 Standard_Procedures.pck（请把本脚本和 pck 放在同一目录）" -ForegroundColor Red; exit 1 }
$srcMd5 = (Get-FileHash -LiteralPath $src -Algorithm MD5).Hash.ToLower()
if ($srcMd5 -ne $MOD_MD5) { Write-Host "警告：模组包 md5 与预期不符（$srcMd5），仍继续安装。" -ForegroundColor Yellow }

if (-not $GameDir) { $GameDir = Find-GameDir }
if (-not $GameDir -or -not (Test-Path -LiteralPath $GameDir)) {
    Write-Host "没有自动找到游戏目录（Standard Procedures）。" -ForegroundColor Yellow
    $GameDir = (Read-Host "请把游戏文件夹拖到这里后按回车（含 Standard_Procedures.exe 的目录）").Trim('"').Trim()
}
$dst = Join-Path $GameDir "Standard_Procedures.pck"
if (-not (Test-Path -LiteralPath $dst)) { Write-Host "游戏目录下找不到 Standard_Procedures.pck：$dst" -ForegroundColor Red; exit 1 }
Write-Host "游戏目录：$GameDir"

$proc = Get-Process -Name "Standard_Procedures" -ErrorAction SilentlyContinue
if ($proc) {
    Write-Host "检测到游戏正在运行，请先关闭游戏。" -ForegroundColor Yellow
    Read-Host "关闭后按回车继续" | Out-Null
}

$cur = (Get-FileHash -LiteralPath $dst -Algorithm MD5).Hash.ToLower()
if ($cur -eq $srcMd5) { Write-Host "已经是 SPMod v0.4.6，无需重复安装。" -ForegroundColor Green; exit 0 }

$bak = Join-Path $GameDir "Standard_Procedures.pck.spmod_backup"
if ($cur -eq $VANILLA_MD5) {
    if (-not (Test-Path -LiteralPath $bak)) { Copy-Item -LiteralPath $dst -Destination $bak -Force; Write-Host "已备份原版 pck -> $bak" }
} elseif (-not $Force) {
    Write-Host "当前 pck 不是原版 1.0.6，也不是 SPMod v0.4.6（可能装过汉化或其他模组）。" -ForegroundColor Yellow
    $ans = Read-Host "是否仍然覆盖安装？（输入 Y 继续，其他取消）"
    if ($ans -notmatch '^[Yy]') { Write-Host "已取消。" -ForegroundColor Yellow; exit 1 }
    $bakOther = Join-Path $GameDir ("Standard_Procedures.pck.backup_" + (Get-Date -Format "yyyyMMdd_HHmmss"))
    Copy-Item -LiteralPath $dst -Destination $bakOther -Force
    Write-Host "已额外备份当前 pck -> $bakOther"
}

Copy-Item -LiteralPath $src -Destination $dst -Force
$new = (Get-FileHash -LiteralPath $dst -Algorithm MD5).Hash.ToLower()
if ($new -ne $srcMd5) { Write-Host "安装校验失败：写入后 md5 不一致！" -ForegroundColor Red; exit 1 }
Write-Host "安装完成！所有联机玩家都必须安装同一版本的 SPMod pck。" -ForegroundColor Green
Write-Host "校验 md5：$new"
