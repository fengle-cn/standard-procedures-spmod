# SPMod 一键卸载脚本：从备份恢复原版 pck
param([string]$GameDir = "")
$ErrorActionPreference = "Stop"
function Find-GameDir {
    $cands = @()
    try { $sp = (Get-ItemProperty -Path "HKCU:\Software\Valve\Steam" -ErrorAction SilentlyContinue).SteamPath; if ($sp) { $cands += $sp } } catch {}
    try { $sp2 = (Get-ItemProperty -Path "HKLM:\SOFTWARE\WOW6432Node\Valve\Steam" -ErrorAction SilentlyContinue).InstallPath; if ($sp2) { $cands += $sp2 } } catch {}
    $cands += "D:\steam"; $cands += "C:\Program Files (x86)\Steam"; $cands += "C:\Steam"
    $libs = @()
    foreach ($c in $cands) { if ($c -and ($libs -notcontains $c)) { $libs += $c }; $vdf = Join-Path $c "steamapps\libraryfolders.vdf"; if (Test-Path -LiteralPath $vdf) { try { foreach ($m in [regex]::Matches((Get-Content -LiteralPath $vdf -Raw -Encoding UTF8), '"path"\s+"([^"]+)"')) { $p = $m.Groups[1].Value -replace '\\\\','\'; if ($p -and ($libs -notcontains $p)) { $libs += $p } } } catch {} } }
    foreach ($lib in $libs) { $d = Join-Path $lib "steamapps\common\Standard Procedures"; if (Test-Path -LiteralPath (Join-Path $d "Standard_Procedures.pck")) { return $d } }
    return ""
}
if (-not $GameDir) { $GameDir = Find-GameDir }
if (-not $GameDir -or -not (Test-Path -LiteralPath $GameDir)) { $GameDir = (Read-Host "请把游戏文件夹拖到这里后按回车").Trim('"').Trim() }
$dst = Join-Path $GameDir "Standard_Procedures.pck"
$bak = Join-Path $GameDir "Standard_Procedures.pck.spmod_backup"
if (-not (Test-Path -LiteralPath $bak)) {
    Write-Host "没有找到备份 $bak。可尝试 Steam「验证游戏文件完整性」恢复原版。" -ForegroundColor Yellow
    exit 1
}
Copy-Item -LiteralPath $bak -Destination $dst -Force
Write-Host "已恢复原版 pck。" -ForegroundColor Green
