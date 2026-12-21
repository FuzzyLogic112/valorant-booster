# 无畏契约加速器 - 一键还原系统默认设置
# 请以管理员身份运行：powershell -NoProfile -ExecutionPolicy Bypass -File .\RestoreDefaults.ps1
$ErrorActionPreference = 'SilentlyContinue'

$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
  Write-Host "[!] 请使用管理员身份运行 PowerShell 后再执行本还原脚本。" -ForegroundColor Red
  exit 1
}

Write-Host "`n=== 无畏契约加速器 · 还原系统默认设置 ===" -ForegroundColor Cyan

# 1. 恢复平衡电源计划
$Balanced = '381b4222-f694-41f0-9685-ff5bb260df2e'
powercfg /setactive $Balanced | Out-Null
Write-Host "[√] 已恢复平衡电源计划"

# 2. 恢复后台更新相关服务
foreach ($s in 'wuauserv','DoSvc','BITS') {
  Start-Service -Name $s
}
Write-Host "[√] 已尝试启动 wuauserv / DoSvc / BITS 服务"

# 3. 移除 Valorant QoS 策略
if (Get-NetQosPolicy -Name 'Valorant') {
  Remove-NetQosPolicy -Name 'Valorant' -Confirm:$false | Out-Null
  Write-Host "[√] 已移除 Valorant QoS 策略"
} else {
  Write-Host "[i] 未发现 Valorant QoS 策略，无需移除"
}

# 4. 清除网卡接口上的 Nagle 注册表覆盖（恢复 Windows 默认行为）
Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces' | ForEach-Object {
  Remove-ItemProperty -Path $_.PSPath -Name 'TcpAckFrequency'
  Remove-ItemProperty -Path $_.PSPath -Name 'TCPNoDelay'
}
Write-Host "[√] 已清除 TcpAckFrequency / TCPNoDelay 覆盖项"

# 5. 恢复多媒体网络限流与系统响应默认值
$mm = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'
if (Test-Path $mm) {
  Set-ItemProperty -Path $mm -Name 'NetworkThrottlingIndex' -Value 10 -Type DWord
  Set-ItemProperty -Path $mm -Name 'SystemResponsiveness' -Value 20 -Type DWord
}
Write-Host "[√] 已恢复 NetworkThrottlingIndex=10 与 SystemResponsiveness=20"

# 6. 恢复 Xbox Game DVR 默认开启状态
New-Item 'HKCU:\System\GameConfigStore' -Force | Out-Null
Set-ItemProperty 'HKCU:\System\GameConfigStore' GameDVR_Enabled 1
New-Item 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' -Force | Out-Null
Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' AppCaptureEnabled 1
Write-Host "[√] 已恢复 Xbox Game DVR 设置"

# 7. 刷新 DNS 缓存
ipconfig /flushdns | Out-Null
Write-Host "[√] DNS 缓存已刷新"

Write-Host "`n还原完成！建议重启电脑使所有网络协议栈参数完全恢复默认。" -ForegroundColor Green
