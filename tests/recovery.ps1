# Run from the repository root. Only the recovery snippets run, with fake OS APIs.
$ErrorActionPreference='Stop'
$src=Get-Content -LiteralPath ValorantBooster.ps1 -Encoding utf8 -Raw
$tok=$null;$errs=$null
[void][System.Management.Automation.Language.Parser]::ParseInput($src,[ref]$tok,[ref]$errs)
if ($errs){throw $errs[0]}
$chunk=$src.Substring($src.IndexOf('$HighPerf ='),$src.IndexOf('# 2.')-$src.IndexOf('$HighPerf ='))+
$src.Substring($src.IndexOf('$PausedSvc ='),$src.IndexOf('Write-Host "[√] 网络')-$src.IndexOf('$PausedSvc ='))+
'$script:plan=$during; if ($interrupt){throw "test-stop"}'+[Environment]::NewLine+
$src.Substring($src.IndexOf('} finally {'),$src.LastIndexOf('Start-Sleep 5')-$src.IndexOf('} finally {'))
$chunk=$chunk.Replace('powercfg ','Invoke-FakePlan ').Replace('Get-Service ','Get-FakeService ').Replace('Stop-Service ','Stop-FakeService ').Replace('Start-Service ','Start-FakeService ')
function Invoke-FakePlan($op,$guid){
 $script:LASTEXITCODE=0
 if($op -eq '/getactivescheme'){return "电源方案 GUID: $script:plan (test)"}
 $script:writes+=$guid
 if($denied){$script:LASTEXITCODE=1}else{$script:plan=$guid}
}
function Get-FakeService($Name){@{Status=if($Name -eq 'DoSvc'){'Stopped'}else{'Running'}}}
function Stop-FakeService($Name){if($Name -eq 'BITS'){throw 'no'};$script:stops+=$Name}
function Start-FakeService($Name){$script:starts+=$Name}
$original='12345678-aaaa-bbbb-cccc-123456789abc'
$high='8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
foreach($case in 'normal','originalHigh','interrupt','manual','denied','unreadable'){
 $script:plan=$original;$during=$high;$interrupt=$case -eq 'interrupt';$denied=$case -eq 'denied'
 $expected="$high,$original"
 switch($case){
  'originalHigh' {$script:plan=$high;$expected=''}
  'manual' {$during='00000000-0000-0000-0000-000000000000';$expected=$high}
  'denied' {$during=$original;$expected=$high}
  'unreadable' {$script:plan='unknown';$expected=''}
 }
 $script:starts=@();$script:stops=@();$script:writes=@()
 try{& ([scriptblock]::Create($chunk)) 3>$null 6>$null}catch{if($_.Exception.Message -ne "test-stop"){throw}}
 if(($script:starts -join ',') -ne 'wuauserv' -or ($script:stops -join ',') -ne 'wuauserv' -or ($script:writes -join ',') -ne $expected){throw "$case $script:writes $script:starts"}
 "$case OK"
}
