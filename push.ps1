# 一键推送到 GitHub（在本机 PowerShell 里运行）
# 用法：右键“使用 PowerShell 运行”，或在 PowerShell 里执行 .\push.ps1

$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

Write-Host "=== toast-killer 推送到 GitHub ===" -ForegroundColor Cyan
$user = Read-Host "GitHub 用户名"
$repo = Read-Host "仓库名（直接回车 = toast-killer）"
if ([string]::IsNullOrWhiteSpace($repo)) { $repo = "toast-killer" }

$sec = Read-Host "粘贴 Personal Access Token（输入时不显示）" -AsSecureString
$plain = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
    [Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec))

$url = "https://${user}:${plain}@github.com/${user}/${repo}.git"
$clean = "https://github.com/${user}/${repo}.git"

git remote remove origin 2>$null | Out-Null
git remote add origin $url

try {
    git push -u origin main
} finally {
    # 推完立刻把 token 从 .git/config 里抹掉
    git remote set-url origin $clean
}

Write-Host ""
Write-Host "完成：$clean" -ForegroundColor Green
Write-Host "正在打开 Actions 页面，等 2-3 分钟，产物在 Artifacts 里。" -ForegroundColor Green
Start-Process "$clean/actions"
