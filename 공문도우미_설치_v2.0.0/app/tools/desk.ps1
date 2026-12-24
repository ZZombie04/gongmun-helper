# =============================================================================
#  공문 도우미 — 도우미 창 여는 쪽
#   · 트레이 아이콘(메뉴 · 두 번 누르기)과 바탕 화면 · 시작 메뉴 바로가기가 부른다. 이미 떠 있으면 그 창을 앞으로 부른다.
#   · dist\desk.dat(화면과 부품 소스)을 읽어 창(Gmh.DeskShell)만 먼저 컴파일하고, 나머지는 창이 뜬 뒤에 뒤에서 컴파일한다.
#   · 관리자 권한이 필요 없다. 인터넷에는 사용자가 연결한 캘린더로 일정을 보낼 때만 연결한다.
# =============================================================================
param([string]$Page = "home", [string[]]$Files = @(), [switch]$Load)
$ErrorActionPreference = "Stop"
$deskHere = $PSScriptRoot
if (-not $deskHere -and $env:GMH_HOME) { $deskHere = Join-Path $env:GMH_HOME "tools" }
if (-not $deskHere) { $deskHere = (Get-Location).Path }
$deskRoot = Split-Path -Parent $deskHere

function Write-GmhDeskLog([string]$t) { try { [IO.File]::AppendAllText((Join-Path $deskRoot "desk.log"), ((Get-Date).ToString("MM-dd HH:mm:ss ") + $t + "`r`n"), (New-Object Text.UTF8Encoding($true))) } catch {} }

function Read-GmhDeskParts {
  $b64 = [IO.File]::ReadAllText((Join-Path $deskRoot "dist\desk.dat"), [Text.Encoding]::UTF8)
  $ms = New-Object IO.MemoryStream(, [Convert]::FromBase64String($b64)); $gz = New-Object IO.Compression.GzipStream($ms, [IO.Compression.CompressionMode]::Decompress); $sr = New-Object IO.StreamReader($gz, [Text.Encoding]::UTF8)
  try { $text = $sr.ReadToEnd() } finally { $sr.Close() }
  $parts = New-Object Collections.ArrayList
  foreach ($p in ($text -split "(?m)^//@@GMH-PART ")) { if ($p.Trim()) { $n = $p.IndexOf("`n"); [void]$parts.Add(@($p.Substring(0, $n).Trim(), $p.Substring($n + 1))) } }
  return , $parts
}

$deskParts = Read-GmhDeskParts
Add-Type -AssemblyName System.Windows.Forms; Add-Type -AssemblyName System.Drawing; Add-Type -AssemblyName System.Web.Extensions
if (-not ("Gmh.DeskShell" -as [type])) {
  Add-Type -TypeDefinition (@($deskParts | Where-Object { $_[0] -eq "shell" })[0][1]) -ReferencedAssemblies @("System.dll", "System.Core.dll", "System.Drawing.dll", "System.Windows.Forms.dll", "System.Web.Extensions.dll")
}

function New-GmhDeskStart([string]$home2, [string]$version) {
  $s = New-Object Gmh.DeskStart
  $s.Home = $home2; $s.Version = $version
  $s.Html = @($deskParts | Where-Object { $_[0] -eq "html" })[0][1]
  $s.Engine = [string[]]@($deskParts | Where-Object { $_[0] -like "engine *" } | ForEach-Object { $_[1] })
  $fw = [Runtime.InteropServices.RuntimeEnvironment]::GetRuntimeDirectory(); $wpf = Join-Path $fw "WPF"
  $base = @("System.dll", "System.Core.dll", "System.Drawing.dll", "System.Xml.dll", "System.Xml.Linq.dll", "System.Security.dll", "System.Windows.Forms.dll", "System.Web.Extensions.dll", "System.IO.Compression.dll", "System.IO.Compression.FileSystem.dll", "Microsoft.CSharp.dll", "System.Xaml.dll")
  $s.EngineRefs = [string[]]($base + @((Join-Path $wpf "PresentationCore.dll"), (Join-Path $wpf "WindowsBase.dll")))
  foreach ($i in @((Join-Path $deskRoot "app.ico"), (Join-Path $deskRoot "edge-ext\icons\icon128.png"), (Join-Path $deskRoot "edge-ext\icons\icon32.png"))) {
    if ((Test-Path -LiteralPath $i) -and -not $s.Icon) { try { if ($i -like "*.ico") { $s.Icon = New-Object Drawing.Icon $i } else { $b = New-Object Drawing.Bitmap $i; $s.Icon = [Drawing.Icon]::FromHandle($b.GetHicon()) } } catch {} }
  }
  return $s
}
if ($Load) { return }
[Gmh.DeskShell]::Sharp()

try {
  $deskVer = ""
  try { $head = New-Object IO.StreamReader (Join-Path $deskRoot "dist\version.txt"); $deskVer = $head.ReadLine().Trim(); $head.Close() } catch {}
  $start = New-GmhDeskStart $deskRoot $deskVer
  if ($env:GMH_SEND) {      # 탐색기 [보내기]: 표시 뒤에 붙은 것이 파일 경로다. 실제로 있는 것만 받는다
    $env:GMH_SEND = $null; $all = [Environment]::GetCommandLineArgs(); $at = -1
    for ($i = 0; $i -lt $all.Count; $i++) { if ($all[$i].EndsWith("#gmh-send")) { $at = $i; break } }
    if ($at -ge 0) { $Files = @($all | Select-Object -Skip ($at + 1) | Where-Object { [IO.File]::Exists($_) -or [IO.Directory]::Exists($_) }) }
    $Page = "send"
  }
  $start.Page = $Page; $start.Files = [string[]]@($Files | Where-Object { $_ })
  [void][Gmh.DeskShell]::Run($start)
} catch {
  Write-GmhDeskLog ("창을 열지 못함: " + $_.Exception.Message)
  [void][Windows.Forms.MessageBox]::Show("공문 도우미 창을 열지 못했습니다.`n`n" + $_.Exception.Message + "`n`n설치.bat 을 다시 실행해 주세요.", "공문 도우미")
}
