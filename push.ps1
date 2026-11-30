��键推送到 GitHub（本机 PowerShell 运行）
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
$web = "https://github.com/${user}/${repo}"

# 3. 推送（合并 stderr，方便识别错误）
& $git remote remove origin 2>$null | Out-Null
& $git remote add origin $url

# 国内直连 GitHub 443 经常被干扰：强制 HTTP/1.1、卡住就快速失败，并自动重试一次
$out = @()
$code = 1
for ($i = 1; $i -le 2; $i++) {
    Write-Host "第 $i 次推送..." -ForegroundColor DarkGray
    $out = & $git -c http.version=HTTP/1.1 -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=60 push -u origin main 2>&1
    $code = $LASTEXITCODE
    if ($code -eq 0) { break }
    Start-Sleep -Seconds 2
}
$out | ForEach-Object { Write-Host $_ }

# 4. 抹掉 token
& $git remote set-url origin $clean

if ($code -ne 0) {
    $text = ($out | Out-String)

    if ($text -match 'without .workflow. scope') {
        Fail @"
token 少了 workflow 权限。
去 https://github.com/settings/tokens 点开这个 token，勾上 workflow，点 Update token，再重跑。
"@
    }
    if ($text -match 'Repository not found') {
        Fail "仓库不存在：https://github.com/$user/$repo 先去网页建一个空仓库。"
    }
    if ($text -match 'Authentication failed|Invalid username or password|403') {
        Fail "认证失败：用户名写错，或 token 失效/没勾 repo。"
    }
    if ($text -match 'rejected|fetch first') {
        Fail "远程仓库不是空的（建仓库时勾了 README）。告诉我，我帮你处理。"
    }
    Fail "push 失败（退出码 $code），把上面的报错发我。"
}

Write-Host ""
Write-Host "✓ 完成：$web" -ForegroundColor Green
Write-Host "正在打开 Actions 页面，等 2-3 分钟，产物在 Artifacts。" -ForegroundColor Green
Start-Process "$web/actions"
Read-Host "按回车关闭"
