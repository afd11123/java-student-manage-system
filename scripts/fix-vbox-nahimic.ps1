# ============================================================
#  修复 VirtualBox 无法启动虚拟机（Nahimic / A-Volute 注入导致）
#
#  背景：
#    Nahimic 音频组件会把 C:\ProgramData\A-Volute 下的 DLL 注入到所有进程。
#    VirtualBox 启动虚拟机时会做「硬化」校验，拒绝加载这个未受信的 DLL，
#    于是 VirtualBoxVM.exe 直接 fail-fast 退出（0xc0000409），
#    上层再把失败包装成误导性的 VERR_INVALID_NAME (-104)。
#
#  本脚本做的事（都可撤销）：
#    1. 停止并禁用 NahimicService 服务
#    2. 结束残留的 A-Volute / Nahimic 进程
#    3. 禁用 Nahimic 相关计划任务
#    4. 把 C:\ProgramData\A-Volute 改名为 A-Volute.disabled
#
#  撤销方法（管理员 PowerShell）：
#    Rename-Item 'C:\ProgramData\A-Volute.disabled' 'A-Volute'
#    Set-Service NahimicService -StartupType Automatic
#    Start-Service NahimicService
# ============================================================

$ErrorActionPreference = 'Continue'

$logDir  = Join-Path $PSScriptRoot ''
$logFile = Join-Path $PSScriptRoot 'fix-vbox-nahimic.log'
try { Start-Transcript -Path $logFile -Force | Out-Null } catch { }

Write-Host "============================================================"
Write-Host " 修复 VirtualBox / Nahimic 冲突    $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Host " 当前身份: $([Security.Principal.WindowsIdentity]::GetCurrent().Name)"
$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
$isAdmin = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
Write-Host " 管理员权限: $isAdmin"
$label = (whoami /groups | Select-String 'Mandatory Label')
if ($label) { Write-Host " 完整性级别: $($label.Line.Trim())" }
Write-Host "============================================================"

if (-not $isAdmin) {
    Write-Host ""
    Write-Host "[失败] 没有管理员权限，无法修改系统服务。"
    Write-Host "请双击 fix-vbox.bat，并在 UAC 窗口点【是】。"
    try { Stop-Transcript | Out-Null } catch { }
    exit 1
}

# ---------- 1. 停止并禁用 Nahimic 服务 ----------
Write-Host ""
Write-Host "[1/4] 处理 NahimicService 服务"
$svc = Get-Service -Name 'NahimicService' -ErrorAction SilentlyContinue
if ($null -eq $svc) {
    Write-Host "      未找到 NahimicService（可能已卸载，跳过）"
} else {
    Write-Host "      当前: $($svc.Status) / $($svc.StartType)"
    Stop-Service -Name 'NahimicService' -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
    Set-Service -Name 'NahimicService' -StartupType Disabled -ErrorAction SilentlyContinue
    $svc2 = Get-Service -Name 'NahimicService' -ErrorAction SilentlyContinue
    Write-Host "      之后: $($svc2.Status) / $($svc2.StartType)"
}

# ---------- 2. 结束残留进程 ----------
Write-Host ""
Write-Host "[2/4] 结束 A-Volute / Nahimic 残留进程"
$killed = 0
Get-Process -ErrorAction SilentlyContinue | Where-Object {
    ($_.Name -match 'Nahimic') -or ($_.Path -and $_.Path -like '*A-Volute*')
} | ForEach-Object {
    Write-Host "      结束 $($_.Name) (PID $($_.Id))"
    Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue
    $killed++
}
if ($killed -eq 0) { Write-Host "      没有需要结束的进程" }

# ---------- 3. 禁用计划任务 ----------
Write-Host ""
Write-Host "[3/4] 禁用 Nahimic 相关计划任务"
$tasks = Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object {
    $_.TaskName -match 'Nahimic|A-Volute|AVolute'
}
if ($tasks) {
    foreach ($t in $tasks) {
        Write-Host "      禁用: $($t.TaskPath)$($t.TaskName)"
        Disable-ScheduledTask -TaskName $t.TaskName -TaskPath $t.TaskPath -ErrorAction SilentlyContinue | Out-Null
    }
} else {
    Write-Host "      没有相关计划任务"
}

# ---------- 4. 改名目录 ----------
Write-Host ""
Write-Host "[4/4] 让 VirtualBox 不再加载那个 DLL"
$src = 'C:\ProgramData\A-Volute'
$dst = 'C:\ProgramData\A-Volute.disabled'
$renamed = $false
if (Test-Path -LiteralPath $src) {
    Start-Sleep -Seconds 1
    try {
        Rename-Item -LiteralPath $src -NewName 'A-Volute.disabled' -ErrorAction Stop
        Write-Host "      改名成功：$src -> $dst"
        $renamed = $true
    } catch {
        Write-Host "      改名失败：$($_.Exception.Message)"
        $mod = 'C:\ProgramData\A-Volute\A-Volute.Nahimic\Modules\Scheduled'
        if (Test-Path -LiteralPath $mod) {
            try {
                Rename-Item -LiteralPath $mod -NewName 'Scheduled.disabled' -ErrorAction Stop
                Write-Host "      退而求其次：已改名模块目录 $mod"
                $renamed = $true
            } catch {
                Write-Host "      模块目录也改不了：$($_.Exception.Message)"
            }
        }
    }
} else {
    Write-Host "      目录不存在（可能已处理过）"
    $renamed = $true
}

# ---------- 结果 ----------
Write-Host ""
Write-Host "============================================================"
Write-Host " 结果校验"
Write-Host "============================================================"
$svc3 = Get-Service -Name 'NahimicService' -ErrorAction SilentlyContinue
if ($svc3) { Write-Host (" NahimicService : {0} / {1}" -f $svc3.Status, $svc3.StartType) }
Write-Host (" A-Volute 目录存在          : {0}" -f (Test-Path 'C:\ProgramData\A-Volute'))
Write-Host (" A-Volute.disabled 目录存在 : {0}" -f (Test-Path 'C:\ProgramData\A-Volute.disabled'))

Write-Host ""
if ($renamed) {
    Write-Host " >>> 成功。请【重启电脑】，然后启动 Ubuntu 虚拟机。"
} else {
    Write-Host " >>> 服务已处理，但目录改名被占用挡住了。"
    Write-Host " >>> 请【重启电脑】后，再双击一次 fix-vbox.bat（那时不会被占用）。"
}
Write-Host ""
Write-Host " 日志已保存到: $logFile"
Write-Host "============================================================"

if ($Host.Name -eq 'ConsoleHost') {
    Write-Host ""
    Write-Host "按任意键关闭..."
    try { $null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown') } catch { }
}

try { Stop-Transcript | Out-Null } catch { }
