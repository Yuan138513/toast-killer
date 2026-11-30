# 一键推送到 GitHub（本机 PowerShell 运行）
# 用法：双击同目录的 push.cmd

$ErrorActionPreference = 'Continue'
Set-Location $PSScriptRoot

function Fail($msg) {
    Write-Host ""
    Write-Host "✗ $msg" -ForegroundColor Red
    Write-Host ""
    Read-Host "按回车关闭"
    exit 1
}

# 1. 找 git：优先 PATH；没有就用随包的便携版
$git = $null
try { $git = (Get-Command git -ErrorAction Stop).Source } catch { }
if (-not $git) {
    $p = Join-Path $env:USERPROFILE 'PortableGit\mingw64\bin\git.exe'
    if (Test-Path $p) { $git = $p }
}
if (-not $git) {
    Fail "找不到 git。请确认存在：$env:USERPROFILE\PortableGit\mingw64\bin\git.exe"
}
Write-Host "使用 git: $git" -ForegroundColor DarkGray

# 2. 交互输入
$user = Read-Host "GitHub 用户名"
if ([string]::IsNullOrWhiteSpace($user)) { Fail "用户名不能为空" }

$repo = Read-Host "仓库名（直接回车 = toast-killer）"
if ([string]::IsNullOrWhiteSpace($repo)) { $repo = "toast-killer" }

$sec = Read-Host "粘贴 Personal Access Token（输入时不显示）" -AsSecureString
$plain = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
    [Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)).Trim()
if ([string]::IsNullOrWhiteSpace($plain)) { Fail "token 不能为空" }

$url = "https://${user}:${plain}@github.com/${user}/${repo}.git"
$clean = "https://github.com/${user}/${repo}.git"

# 3. 推送
& $git remote remove origin 2>$null | Out-Null
& $git remote add origin $url
& $git push -u origin main
$code = $LASTEXITCODE

# 4. 抹掉 token
& $git remote set-url origin $clean

if ($code -ne 0) {
    Fail "push 失败（退出码 $code）。常见原因：仓库还没创建 / 用户名或 token 不对 / token 没勾 repo / 仓库里已经有 README。把上面的报错发我。"
}

Write-Host ""
Write-Host "✓ 完成：$clean" -ForegroundColor Green
Write-Host "正在打开 Actions 页面，等 2-3 分钟，产物在 Artifacts。" -ForegroundColor Green
Start-Process "$clean/actions"
Read-Host "按回车关闭"
