# 无畏契约 游戏加速器 (安全版：不碰 Vanguard / 游戏内存，不注入)
$ErrorActionPreference = 'SilentlyContinue'
$Host.UI.RawUI.WindowTitle = 'Valorant Booster'

# 要关闭的后台程序（可自行增删；不要加入 vgc / vgtray / RiotClient*）
$KillList = @(
  'LeASWpTip','LeAppOM','LenovoTray',              # 联想弹窗/推送
  'QQLiveService','QQLiveLCService',               # QQ直播后台
  'SOGOUSmartAssistant','SogouCloud','SGTool',     # 搜狗助手（输入法本体保留）
  'OneDrive','OneDrive.Sync.Service',              # 云盘同步占磁盘/网络
  'msedge','AdsPower','Marvis','MSPCManager',
  'WeChatAppEx'                                    # 微信小程序/内置浏览器（微信本体保留）
)
$Game = 'VALORANT-Win64-Shipping'
$Balanced = '381b4222-f694-41f0-9685-ff5bb260df2e'
$HighPerf = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'

Write-Host "`n=== 无畏契约加速器 启动 ===" -ForegroundColor Cyan

# 1. 高性能电源计划
powercfg -duplicatescheme $HighPerf $HighPerf | Out-Null
powercfg /setactive $HighPerf
Write-Host "[√] 已切换高性能电源计划"

# 2. 关闭后台干扰程序
$freed = 0
foreach ($n in $KillList) {
  Get-Process -Name $n | ForEach-Object { $freed += $_.WorkingSet64; Stop-Process -Id $_.Id -Force; Write-Host "    关闭 $($_.Name)" }
}
Write-Host ("[√] 后台清理完成，释放约 {0:N0} MB 内存" -f ($freed/1MB))

# 3. 关闭 Xbox 后台录制(Game DVR)，开启游戏模式
New-Item 'HKCU:\System\GameConfigStore' -Force | Out-Null
Set-ItemProperty 'HKCU:\System\GameConfigStore' GameDVR_Enabled 0
New-Item 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' -Force | Out-Null
Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' AppCaptureEnabled 0
New-Item 'HKCU:\Software\Microsoft\GameBar' -Force | Out-Null
Set-ItemProperty 'HKCU:\Software\Microsoft\GameBar' AutoGameModeEnabled 1
Write-Host "[√] 已关闭后台录制，开启游戏模式"

# 4. 网络：刷新 DNS
ipconfig /flushdns | Out-Null
Write-Host "[√] DNS 已刷新"

# 4b. 网络优化
# 关闭 Nagle 算法（降低小包延迟）
Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces' | ForEach-Object {
  Set-ItemProperty $_.PSPath TcpAckFrequency 1 -Type DWord
  Set-ItemProperty $_.PSPath TCPNoDelay 1 -Type DWord
}
# 取消多媒体网络限流，系统资源优先给前台游戏
$mm = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'
Set-ItemProperty $mm NetworkThrottlingIndex 0xffffffff -Type DWord
Set-ItemProperty $mm SystemResponsiveness 10 -Type DWord
# TCP 参数
netsh int tcp set global autotuninglevel=normal | Out-Null
netsh int tcp set global rss=enabled | Out-Null
# 游戏流量 QoS 最高优先级(DSCP 46)
if (-not (Get-NetQosPolicy -Name 'Valorant')) { New-NetQosPolicy -Name 'Valorant' -AppPathNameMatchCondition "$Game.exe" -DSCPAction 46 -NetworkProfile All | Out-Null }
# 暂停抢带宽的后台下载：Windows 更新、传递优化、BITS
$PausedSvc = 'wuauserv','DoSvc','BITS'
foreach ($s in $PausedSvc) { Stop-Service $s -Force }
Write-Host "[√] 网络优化完成（Nagle关闭 / 解除限流 / QoS / 暂停后台下载）"
# 代理提醒
if (Get-Process -Name v2rayN) { Write-Host "[!] 检测到 v2rayN 正在运行：若开了系统代理/TUN，游戏可能绕路导致高延迟，建议玩时关闭或设为直连" -ForegroundColor Red }
# 延迟测试
$ping = (Test-Connection 223.5.5.5 -Count 4 | Measure-Object ResponseTime -Average -Maximum)
Write-Host ("[i] 网络延迟：平均 {0:N0} ms，最高 {1} ms" -f $ping.Average, $ping.Maximum)

# 5. 等待游戏启动并提升优先级
Write-Host "`n请启动无畏契约... (保持本窗口开启，游戏退出后自动恢复)" -ForegroundColor Yellow
while (-not (Get-Process -Name $Game)) { Start-Sleep 3 }
Start-Sleep 20
Get-Process -Name $Game | ForEach-Object { $_.PriorityClass = 'High' }
Write-Host "[√] 检测到游戏，已设为高优先级" -ForegroundColor Green

# 6. 游戏中持续压制会复活的弹窗程序
while (Get-Process -Name $Game) {
  foreach ($n in 'LeASWpTip','SOGOUSmartAssistant','QQLiveService') { Stop-Process -Name $n -Force }
  Start-Sleep 30
}

# 7. 恢复
powercfg /setactive $Balanced
foreach ($s in $PausedSvc) { Start-Service $s }
Write-Host "`n游戏已退出，已恢复平衡电源计划。" -ForegroundColor Cyan
Start-Sleep 5
