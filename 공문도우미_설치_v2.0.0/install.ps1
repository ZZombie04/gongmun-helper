# 공문 도우미 설치
#  · 받은 zip 을 [차단 해제] 하지 않고 풀었어도 설치되도록, 파일을 '내용으로' 새로 써서 설치한다
#    (설치된 파일에는 '인터넷에서 받음' 표시가 남지 않는다).
#  · 예전 판의 프로그램 파일을 먼저 지우고 새로 넣는다(설정 settings.json 은 그대로 둔다).
#  · 설치한 뒤 실제로 한 번 띄워 보고(점검), 이 PC 에서 되는 방식으로 자동 시작을 등록한다.
#  · 트레이가 정말 떴는지 확인하고, 안 떴으면 이유를 알려 준다.
#  · 지금 로그인한 사람의 계정으로만 설치하고, 도우미는 언제나 일반 권한으로 띄운다.
#    ('관리자 권한으로 실행' 에 관리자 계정 암호를 넣으면 그 계정에 설치되어 이 사람의 기안 창에 붙지 않는다.)
#    관리자 권한 · 다른 계정으로 남아 있는 예전 도우미는 Windows 확인 창을 거쳐 끈다.
#  · 창 숨김 VBS 를 쓰지 않는다. 인증서를 만들거나 신뢰 저장소에 넣지 않는다.
# -Check: 설치하지 않고 이 PC 에서 설치할 수 있는지만 본다
# -Auto : 도우미가 쉬는 때에 저절로 부르는 설치. 묻지 않고, 관리자 확인 창을 띄우지 않고, 실패하면 예전 판으로 되돌려 띄운다
param([string]$Source = "", [switch]$Silent, [switch]$Check, [switch]$Auto)
if ($Auto) { $Silent = [switch]$true }

$ErrorActionPreference = "Stop"
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}
try { chcp 65001 > $null } catch {}

# 설치.bat 이 '설치 스크립트가 실제로 시작됐는지' 알 수 있게 표시를 남긴다(못 시작했으면 다른 방법으로 다시 돌린다)
if ($env:GMH_MARK) { try { [System.IO.File]::WriteAllText($env:GMH_MARK, "started") } catch {} }

$root = $PSScriptRoot
if (-not $root -and $env:GMH_SRC) { $root = $env:GMH_SRC.TrimEnd('\') }
if (-not $root) { $root = (Get-Location).Path }
if (-not $Source) { $Source = Join-Path $root "app" }

# 공용 함수: 파일로 불러오고, 실행 정책·차단 표시에 걸리면 내용을 읽어 올린다
$commonPath = Join-Path $root "gmh-common.ps1"
$commonOk = $false
try { . $commonPath; $commonOk = $true } catch {}
if (-not $commonOk) {
  try { . ([scriptblock]::Create([System.IO.File]::ReadAllText($commonPath, [System.Text.Encoding]::UTF8))); $commonOk = $true } catch {}
}

$VER = "2.0.0"
# ── 설치 · 제거 창 ─────────────────────────────────────────────────────────
#  install.ps1 과 uninstall.ps1 이 함께 쓴다(묶을 때 두 파일의 '# [GMH-WINDOW]' 자리에 들어간다).
#  창은 따로 도는 스레드에서 뜨고, 설치 스크립트는 하던 대로 한 줄씩 적으며 진행한다. 창을 만들 수 없는 PC 에서는 콘솔 화면 그대로 진행한다.
$script:GmhWin = $false
function Open-GmhWindow([string]$title, [string[]]$steps, [string]$icon) {
  if ($env:GMH_NOWINDOW) { return }
  try {
    Add-Type -AssemblyName System.Windows.Forms -ErrorAction Stop; Add-Type -AssemblyName System.Drawing -ErrorAction Stop
    if (-not ("GmhSetup" -as [type])) {
      Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing -ErrorAction Stop -TypeDefinition @"
using System; using System.Collections.Generic; using System.Drawing; using System.Drawing.Drawing2D; using System.IO; using System.Runtime.InteropServices; using System.Text; using System.Threading; using System.Windows.Forms;
public class GmhPress : Button {
  public bool Main; public float K = 1; bool over;
  public GmhPress() { SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer, true); Cursor = Cursors.Hand; UseMnemonic = false; }
  protected override void OnMouseEnter(EventArgs e) { over = true; base.OnMouseEnter(e); Invalidate(); }
  protected override void OnMouseLeave(EventArgs e) { over = false; base.OnMouseLeave(e); Invalidate(); }
  protected override void OnPaint(PaintEventArgs e) {
    Graphics g = e.Graphics; g.Clear(Parent.BackColor); Color c = Main ? (over ? Color.FromArgb(23, 67, 143) : Color.FromArgb(31, 85, 181)) : over ? Color.FromArgb(244, 246, 250) : Color.White;
    GmhSetup.Box(g, new RectangleF(0.5f, 0.5f, Width - 1.5f, Height - 1.5f), 6 * K, c, Main ? c : Color.FromArgb(203, 210, 220));
    if (Focused && ShowFocusCues) using (Pen p = new Pen(Main ? Color.White : Color.FromArgb(31, 85, 181))) { p.DashStyle = DashStyle.Dot; g.DrawRectangle(p, 4, 4, Width - 9, Height - 9); }
    TextRenderer.DrawText(g, Text, Font, ClientRectangle, Main ? Color.White : Color.FromArgb(27, 33, 48), TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPrefix | TextFormatFlags.SingleLine);
  }
}
public class GmhSetup : Form {
  [DllImport("user32.dll")] static extern IntPtr SetThreadDpiAwarenessContext(IntPtr c);
  [DllImport("user32.dll")] static extern uint GetDpiForSystem();
  [DllImport("user32.dll")] static extern bool SystemParametersInfo(int a, int b, ref RECT r, int f);
  [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int n);
  [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] static extern IntPtr GetSystemMenu(IntPtr h, bool r);
  [DllImport("user32.dll")] static extern bool EnableMenuItem(IntPtr m, int id, int f);
  [DllImport("kernel32.dll")] static extern IntPtr GetConsoleWindow();
  [DllImport("dwmapi.dll")] static extern int DwmSetWindowAttribute(IntPtr h, int a, ref int v, int n);
  struct RECT { public int L, T, R, B; }
  static readonly Color Ink = Color.FromArgb(27, 33, 48), Sub = Color.FromArgb(82, 92, 108), Rule = Color.FromArgb(227, 231, 237), Blue = Color.FromArgb(31, 85, 181), Green = Color.FromArgb(35, 115, 58), Amber = Color.FromArgb(147, 88, 0), Red = Color.FromArgb(189, 42, 31), Wait = Color.FromArgb(150, 160, 175);
  public static float Force = 0; static GmhSetup one; static readonly ManualResetEvent up = new ManualResetEvent(false); static bool dead;
  float K = 1; string[] steps; int at = -1; string head, note = "", body = ""; string mood = "run"; int spin, pick = -1, headH; bool can; ManualResetEvent hit; System.Windows.Forms.Timer tick; Font fHead, fText, fBold, fSmall; TextBox box; readonly List<Button> made = new List<Button>();
  public static void Box(Graphics g, RectangleF r, float rad, Color fill, Color line) {
    g.SmoothingMode = SmoothingMode.AntiAlias; float d = rad * 2; using (GraphicsPath p = new GraphicsPath()) { p.AddArc(r.X, r.Y, d, d, 180, 90); p.AddArc(r.Right - d, r.Y, d, d, 270, 90); p.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90); p.AddArc(r.X, r.Bottom - d, d, d, 90, 90); p.CloseFigure(); using (SolidBrush b = new SolidBrush(fill)) g.FillPath(b, p); if (line != fill) using (Pen n = new Pen(line)) g.DrawPath(n, p); }
  }
  int N(double v) { return (int)Math.Round(v * K); }
  Font F(double px, bool b) { return new Font("맑은 고딕", (float)(px * K), b ? FontStyle.Bold : FontStyle.Regular, GraphicsUnit.Pixel); }
  /** 어절 단위로 줄을 나눈다 */
  static string Wrap(string t, Font f, int w) {
    StringBuilder all = new StringBuilder();
    foreach (string para in t.Replace("\r", "").Split('\n')) {
      string line = ""; if (all.Length > 0) all.Append('\n');
      foreach (string word in para.Split(' ')) { string q = line == "" ? word : line + " " + word; if (line != "" && TextRenderer.MeasureText(q, f, new Size(99999, 999), TextFormatFlags.NoPrefix | TextFormatFlags.NoPadding).Width > w) { all.Append(line).Append('\n'); line = word; } else line = q; }
      all.Append(line);
    }
    return all.ToString();
  }
  static int High(string t, Font f) { return t == "" ? 0 : TextRenderer.MeasureText(t, f, new Size(99999, 99999), TextFormatFlags.NoPrefix | TextFormatFlags.NoPadding).Height; }
  GmhSetup(string title, string[] s, string icon) {
    SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer, true);
    try { K = GetDpiForSystem() / 96f; using (Graphics g = Graphics.FromHwnd(IntPtr.Zero)) if (Force <= 0 && Math.Abs(g.DpiY / 96f - K) > 0.01f) { SetThreadDpiAwarenessContext(new IntPtr(-1)); K = 1; } } catch { K = 1; } if (Force > 0) K = Force; if (K < 1) K = 1;
    Text = title; head = title; steps = s; fHead = F(18, true); fText = F(13, false); fBold = F(13, true); fSmall = F(12, false); Font = fText; AutoScaleMode = AutoScaleMode.None; BackColor = Color.White;
    FormBorderStyle = FormBorderStyle.FixedDialog; MaximizeBox = false; MinimizeBox = true; StartPosition = FormStartPosition.Manual;
    try { if (File.Exists(icon)) Icon = new Icon(icon); } catch { }
    tick = new System.Windows.Forms.Timer(); tick.Interval = 40; tick.Tick += delegate { spin = (spin + 14) % 360; if (mood == "run" && at >= 0) Invalidate(new Rectangle(0, 0, N(60), ClientSize.Height)); }; tick.Start();
    Fit(true);
  }
  protected override void OnHandleCreated(EventArgs e) { base.OnHandleCreated(e); try { int c = 0x00F5F0ED, t = 0x0030211B; DwmSetWindowAttribute(Handle, 35, ref c, 4); DwmSetWindowAttribute(Handle, 36, ref t, 4); } catch { } CanClose(can); }
  void CanClose(bool on) { can = on; try { EnableMenuItem(GetSystemMenu(Handle, false), 0xF060, on ? 0 : 1); } catch { } }
  protected override void OnFormClosing(FormClosingEventArgs e) { if (!can && e.CloseReason == CloseReason.UserClosing) { e.Cancel = true; return; } base.OnFormClosing(e); if (hit != null) hit.Set(); }
  int StepsTop { get { return N(24) + headH + N(14); } }
  int Rows { get { return mood == "ask" ? 0 : steps.Length; } }
  void Fit(bool first) {
    int w = N(460), inner = w - N(48); string hd = Wrap(head, fHead, inner); headH = High(hd, fHead); int h = StepsTop + (Rows > 0 ? Rows * N(32) + N(6) : 0);
    RECT r = new RECT(); Rectangle area = SystemParametersInfo(48, 0, ref r, 0) ? Rectangle.FromLTRB(r.L, r.T, r.R, r.B) : Screen.PrimaryScreen.WorkingArea;
    if (box != null) { Controls.Remove(box); box.Dispose(); box = null; }
    if (body != "") {
      string t = Wrap(body, fText, inner - N(28)); int need = High(t, fText) + N(6), most = Math.Max(N(90), Math.Min(N(240), area.Height - h - N(150))), bh = Math.Min(need, most); if (need > most) t = Wrap(body, fText, inner - N(28) - N(22));
      box = new TextBox(); box.Multiline = true; box.ReadOnly = true; box.WordWrap = false; box.BorderStyle = BorderStyle.None; box.BackColor = Color.FromArgb(247, 249, 251); box.ForeColor = Ink; box.Font = fText; box.TabStop = false; box.Text = t.Replace("\n", "\r\n"); box.ScrollBars = need > most ? ScrollBars.Vertical : ScrollBars.None;
      box.SetBounds(N(24) + N(14), h + N(12), inner - N(28), bh); Controls.Add(box); h += bh + N(24) + N(6);
    } else h += note != "" || mood == "run" ? N(24) : 0;
    if (made.Count > 0) h += N(68); else h += N(10);
    int right = w - N(24); for (int i = made.Count - 1; i >= 0; i--) { Button b = made[i]; b.SetBounds(right - b.Width, h - N(46), b.Width, N(32)); right -= b.Width + N(8); }
    Size old = Size; ClientSize = new Size(w, h);
    if (first) Location = new Point(area.X + (area.Width - Width) / 2, area.Y + Math.Max(0, (area.Height - Height) / 2 - N(30)));
    else Location = new Point(Location.X, Math.Max(area.Y, Math.Min(Location.Y - (Height - old.Height) / 2, area.Bottom - Height)));
    Invalidate();
  }
  protected override void OnPaint(PaintEventArgs e) {
    Graphics g = e.Graphics; g.Clear(Color.White); TextFormatFlags tf = TextFormatFlags.NoPrefix | TextFormatFlags.NoPadding; int inner = ClientSize.Width - N(48);
    TextRenderer.DrawText(g, Wrap(head, fHead, inner), fHead, new Rectangle(N(24), N(24), inner + N(6), headH + N(4)), mood == "fail" ? Red : mood == "warn" ? Amber : Ink, tf);
    int y = StepsTop; g.SmoothingMode = SmoothingMode.AntiAlias;
    for (int i = 0; i < Rows; i++, y += N(32)) {
      bool done = i < at || mood == "ok", now = i == at && mood != "ok"; RectangleF c = new RectangleF(N(24) + 0.5f, y + N(7), N(18), N(18));
      if (done) { using (SolidBrush b = new SolidBrush(Blue)) g.FillEllipse(b, c); Mark(g, c, true); }
      else if (now && (mood == "fail" || mood == "warn")) { using (SolidBrush b = new SolidBrush(mood == "fail" ? Red : Amber)) g.FillEllipse(b, c); Mark(g, c, false); }
      else { using (Pen p = new Pen(Color.FromArgb(214, 220, 229), 2 * K)) g.DrawEllipse(p, c.X + K, c.Y + K, c.Width - 2 * K, c.Height - 2 * K); if (now) using (Pen p = new Pen(Blue, 2 * K)) g.DrawArc(p, c.X + K, c.Y + K, c.Width - 2 * K, c.Height - 2 * K, spin - 90, 100); }
      TextRenderer.DrawText(g, steps[i], now ? fBold : fText, new Rectangle(N(52), y, inner - N(28), N(32)), done || now ? Ink : Wait, tf | TextFormatFlags.VerticalCenter | TextFormatFlags.EndEllipsis);
    }
    if (box != null) Box(g, new RectangleF(N(24), box.Top - N(12), inner, box.Height + N(24)), 8 * K, Color.FromArgb(247, 249, 251), Rule);
    else if (note != "") TextRenderer.DrawText(g, note, fSmall, new Rectangle(N(24), y + N(4), inner, N(22)), Sub, tf | TextFormatFlags.VerticalCenter | TextFormatFlags.EndEllipsis);
    if (made.Count > 0) using (Pen p = new Pen(Rule)) g.DrawLine(p, 0, ClientSize.Height - N(60), ClientSize.Width, ClientSize.Height - N(60));
  }
  void Mark(Graphics g, RectangleF c, bool ok) {
    using (Pen p = new Pen(Color.White, 1.8f * K)) { p.StartCap = LineCap.Round; p.EndCap = LineCap.Round; p.LineJoin = LineJoin.Round;
      if (ok) g.DrawLines(p, new PointF[] { new PointF(c.X + 5 * K, c.Y + 9.3f * K), new PointF(c.X + 8 * K, c.Y + 12.2f * K), new PointF(c.X + 13.2f * K, c.Y + 6.2f * K) });
      else { g.DrawLine(p, c.X + 9 * K, c.Y + 5 * K, c.X + 9 * K, c.Y + 10 * K); g.DrawLine(p, c.X + 9 * K, c.Y + 13 * K, c.X + 9 * K, c.Y + 13.1f * K); } }
  }
  void Buttons(string[] t) {
    foreach (Button b in made) { Controls.Remove(b); b.Dispose(); } made.Clear();
    for (int i = 0; i < t.Length; i++) { GmhPress b = new GmhPress(); int k = i; b.K = K; b.Text = t[i]; b.Main = i == 0; b.Font = i == 0 ? fBold : fText; b.Width = Math.Max(N(76), TextRenderer.MeasureText(t[i], b.Font).Width + N(28)); b.Click += delegate { pick = k; if (hit != null) hit.Set(); }; made.Add(b); Controls.Add(b); }
  }
  /** 창을 띄운다. 뜨지 못하면 false */
  public static bool Start(string title, string[] s, string icon) {
    Thread t = new Thread(delegate() { try { try { SetThreadDpiAwarenessContext(new IntPtr(-2)); } catch { } one = new GmhSetup(title, s, icon); one.Shown += delegate { up.Set(); one.Activate(); SetForegroundWindow(one.Handle); }; Application.Run(one); } catch { } dead = true; up.Set(); if (one != null && one.hit != null) one.hit.Set(); });
    t.SetApartmentState(ApartmentState.STA); t.IsBackground = true; t.Start(); return up.WaitOne(10000) && !dead;
  }
  static void Do(Action a) { if (one == null || dead) return; try { one.Invoke(a); } catch { } }
  public static void Console(bool on) { try { ShowWindow(GetConsoleWindow(), on ? 5 : 0); } catch { } }
  public static void Step(int i) { Do(delegate { one.at = i; one.note = ""; one.Invalidate(); }); }
  public static void Note(string t) { Do(delegate { one.note = t; one.Invalidate(); }); }
  /** 결과(또는 물음)를 보여 주고 누른 단추 번호를 돌려준다. 창을 닫으면 -1 */
  public static int Show(string mood, string title, string body, string[] buttons) {
    if (one == null || dead) return -1; ManualResetEvent h = new ManualResetEvent(false);
    Do(delegate { one.mood = mood; one.head = title; one.body = body; one.note = ""; one.pick = -1; one.hit = h; one.Buttons(buttons); one.CanClose(true); one.Fit(false); if (one.WindowState == FormWindowState.Minimized) one.WindowState = FormWindowState.Normal; one.Activate(); if (one.made.Count > 0) one.made[0].Focus(); });
    h.WaitOne(); return dead ? -1 : one.pick;
  }
  /** 다시 진행 화면으로 */
  public static void Run(string title) { Do(delegate { one.mood = "run"; one.head = title; one.body = ""; one.hit = null; one.Buttons(new string[0]); one.CanClose(false); one.Fit(false); }); }
  public static void Shot(string path) { Do(delegate { one.Refresh(); using (Bitmap b = new Bitmap(one.Width, one.Height)) { one.DrawToBitmap(b, new Rectangle(0, 0, b.Width, b.Height)); b.Save(path); } }); }
  public static void Quit() { Do(delegate { one.can = true; one.Close(); }); }
}
"@
    }
    $script:GmhWin = [GmhSetup]::Start($title, $steps, $icon)
    if ($script:GmhWin) { [GmhSetup]::Console($false) }
  } catch { $script:GmhWin = $false }
}
# 콘솔에 적는 말을 창에도 옮긴다: '[2/5] …' 는 진행 단계, 노란 말은 진행 아래 한 줄. 마지막에 보여 줄 까닭으로도 모아 둔다
$script:GmhSaid = New-Object System.Collections.ArrayList
function Send-GmhWindow([string]$t, [string]$c) {
  if (-not $script:GmhWin) { return }
  $s = $t.Trim()
  if ($s -match '^\[(\d)/\d\]') { $script:GmhSaid.Clear(); [GmhSetup]::Step([int]$matches[1] - 1); return }
  if (-not $s -or $s -match '^[=\-]+$') { return }
  [void]$script:GmhSaid.Add(@($s, $c))
  if ($c -eq 'Yellow') { [GmhSetup]::Note($s) }
}
function Line($t, $c = "Gray") { Write-Host $t -ForegroundColor $c; if (Get-Command Send-GmhWindow -ErrorAction SilentlyContinue) { Send-GmhWindow $t $c } }
$script:Backup = ""
# 저절로 설치하다 실패했다: 넣어 둔 예전 판을 다시 깔고 띄운다(자동 시작 등록은 그대로다)
function Restore-Old([int]$code) {
  if (-not $Auto -or -not $commonOk) { return }
  try {
    if ($script:Backup) {
      [void](Gmh-StopRunning)
      [void](Gmh-RemoveProgramFiles)
      $n = Gmh-CopyTree $script:Backup $GMH_DEST
      Gmh-Log ("저절로 설치 실패(" + $code + ") — 예전 판으로 되돌림: 파일 " + $n + "개")
      if ($n -gt 0 -and (Test-Path -LiteralPath (Join-Path $GMH_DEST "tools\host.ps1"))) { Remove-Item -LiteralPath $script:Backup -Recurse -Force -ErrorAction SilentlyContinue }
    } else { Gmh-Log ("저절로 설치 실패(" + $code + ") — 바꾼 것 없음") }
    if (-not $env:GMH_NOSTART) { [void](Gmh-StartNow) }
  } catch { try { Gmh-Log ("되돌리기 실패: " + $_.Exception.Message) } catch {} }
}
function Done([int]$code) {
  if ($code -ne 0) { Restore-Old $code }
  if ($script:GmhWin) {
    # 창에서 결과를 보여 준다. 실패했으면 까닭과 해 볼 일을 그대로 옮긴다
    if ($code -eq 0) {
      $left = @($script:GmhSaid | Where-Object { $_[1] -eq "Yellow" } | ForEach-Object { $_[0] -replace '^[※·]\s*', '' })
      $ok = ($running -or $env:GMH_NOSTART)
      $k = [GmhSetup]::Show($(if ($ok) { "ok" } else { "warn" }), $(if ($ok) { "공문 도우미 " + $VER + " 설치가 끝났습니다" } else { "설치했지만 아직 실행되지 않았습니다" }), ($left -join "`n"), [string[]]@("공문 도우미 열기", "사용설명서", "닫기"))
      if ($k -eq 0) { try { Start-Process explorer.exe -ArgumentList ('"' + $GMH_MENU_LNK + '"') } catch {} }
      if ($k -eq 1) { try { Start-Process explorer.exe -ArgumentList ('"' + $(if (Test-Path -LiteralPath $GMH_MANUAL_NEW) { $GMH_MANUAL_NEW } else { $GMH_MANUAL }) + '"') } catch {} }
    } else {
      $said = @($script:GmhSaid | Where-Object { $_[1] -ne "Gray" -and $_[1] -ne "Cyan" })
      $title = [string](@($said | Where-Object { $_[1] -eq "Red" } | ForEach-Object { $_[0] -replace '^\[(오류|중지)\]\s*', '' }) | Select-Object -First 1); if (-not $title) { $title = "설치하지 못했습니다" }
      $first = $true; $rest = @($said | ForEach-Object { $q = $_[0] -replace '^\[(오류|중지)\]\s*', ''; if ($first -and $q -eq $title) { $first = $false } else { $q } })
      [void][GmhSetup]::Show("fail", $title, ($rest -join "`n"), [string[]]@("닫기"))
    }
    [GmhSetup]::Quit()
  }
  elseif (-not $Silent -and -not $Check) { Write-Host ""; Read-Host "  엔터를 누르면 닫힙니다" | Out-Null }
  exit $code
}

if (-not $Silent -and -not $Check -and (Get-Command Open-GmhWindow -ErrorAction SilentlyContinue)) {
  Open-GmhWindow ("공문 도우미 " + $VER + " 설치") @("실행 중인 공문 도우미 종료", "파일 설치", "동작 점검", "자동 실행 등록", "공문 도우미 실행") (Join-Path $Source "app.ico")
}
Write-Host ""
Line "  ============================================" "Cyan"
Line ("     공문 도우미 v" + $VER + " 설치") "Cyan"
Line "  ============================================" "Cyan"
Write-Host ""

if (-not $commonOk) {
  Line "  [오류] 설치 파일(gmh-common.ps1)을 읽지 못했습니다." "Red"
  Line "         zip 을 [모두 압축 풀기] 한 폴더 안에서 설치.bat 을 실행해 주세요." "Yellow"
  Done 1
}
Line ("  설치 위치 : " + $GMH_DEST)
Write-Host ""

if (-not (Test-Path -LiteralPath $Source) -or -not (Test-Path -LiteralPath (Join-Path $Source "tools\host.ps1"))) {
  Line "  [오류] 설치 파일(app 폴더)을 찾지 못했습니다." "Red"
  Line ("         찾은 경로: " + $Source) "Red"
  Line "         zip 을 [모두 압축 풀기] 한 폴더 안에서 설치.bat 을 실행해 주세요." "Yellow"
  Line "         (zip 을 연 창에서 바로 실행하면 나머지 파일을 찾지 못합니다)" "Yellow"
  Done 1
}

# 0) 이 PC 에서 도우미가 돌 수 있는지 먼저 본다(지금 도는 도우미를 멈추기 전에).
#    기관 정책(WDAC·AppLocker)이 PowerShell 을 '제한 모드'로 두면 트레이 프로그램이 동작하지 않는다.
$langMode = [string]$ExecutionContext.SessionState.LanguageMode
$sacState = $null
try { $sacState = (Get-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy" -Name VerifiedAndReputablePolicyState -ErrorAction Stop).VerifiedAndReputablePolicyState } catch {}
if ($langMode -ne "FullLanguage") {
  Line ("  [중지] 이 PC 는 보안 정책으로 PowerShell 이 제한 모드(" + $langMode + ")라 공문 도우미가 동작하지 않습니다.") "Red"
  if ($sacState -eq 1) {
    Line "         '스마트 앱 컨트롤'이 켜져 있습니다. 설정 → 개인정보 및 보안 → Windows 보안 →" "Yellow"
    Line "         앱 및 브라우저 컨트롤 → 스마트 앱 컨트롤 설정에서 끈 뒤 다시 설치하세요." "Yellow"
  } else {
    Line "         학교(기관) 정보 담당자에게 PowerShell 스크립트 실행 허용을 문의하세요." "Yellow"
  }
  Line "         (설치된 것은 없고, 이 PC 는 바뀐 것이 없습니다.)" "DarkGray"
  Done 1
}
# 0-1) 누구의 화면에 설치하는가. 도우미는 지금 로그인한 사람의 계정으로 설치하고 띄워야 그 사람의 기안 창에 붙는다.
$who = Gmh-Who
if (Gmh-OtherUser $who) {
  Line ("  [중지] 다른 계정(" + $who.User + ")으로 실행되었습니다. 지금 로그인한 계정은 " + $who.SessionUser + " 입니다.") "Red"
  Line "         이대로 설치하면 그 계정에 설치되어, 이 화면의 기안 창에는 [공문도우미] 탭이 뜨지 않습니다." "Yellow"
  Line "         이 창을 닫고 설치.bat 을 마우스로 그냥 두 번 눌러 실행하세요. 관리자 권한은 필요 없습니다." "Yellow"
  Line "         ([관리자 권한으로 실행] 을 고르거나 관리자 계정 암호를 넣지 마세요.)" "Yellow"
  Line "         트레이의 공문 도우미가 기안 창에 붙지 않던 PC 라면 컴퓨터를 먼저 다시 시작하세요." "Yellow"
  Line ("         (설치 파일: " + $root + ")") "DarkGray"
  Line "         (설치된 것은 없고, 이 PC 는 바뀐 것이 없습니다.)" "DarkGray"
  Gmh-Log ("다른 계정으로 실행되어 설치하지 않음: " + $who.User + " · 로그인 " + $who.SessionUser)
  Done 1
}
if ($Check) {
  Line ("  점검 통과: 이 PC 에 설치할 수 있습니다. (LanguageMode=" + $langMode + ", 스마트 앱 컨트롤=" + $(if ($null -eq $sacState) { "없음" } else { $sacState }) +
        ", 계정=" + $who.User + $(if ($who.Elevated) { ", 관리자 권한" } else { "" }) + ")") "Green"
  exit 0
}

try {
# 1) 실행 중인 공문 도우미 종료
Line "  [1/5] 실행 중인 공문 도우미를 종료합니다..."
if ($who.Elevated) { Line "        (관리자 권한으로 실행됐습니다. 설치는 그대로 하고, 도우미는 일반 권한으로 띄웁니다.)" "DarkGray" }
# 저절로 설치: 부른 도우미가 스스로 끝나기를 기다린다. 예약 작업을 '끝내기' 하면 그 작업이 띄운 이 설치까지 함께 꺼지므로 하지 않는다
$GMH_KEEP_TASK = [bool]$Auto
try { $me = [System.Diagnostics.Process]::GetCurrentProcess(); if ([string]$me.PriorityClass -eq "BelowNormal") { $me.PriorityClass = "Normal" } } catch {}   # 예약 작업에서 이어받은 낮은 우선순위
if ($Auto) { $w = [DateTime]::Now.AddSeconds(20); while (@(Gmh-HostProcesses).Count -gt 0 -and [DateTime]::Now -lt $w) { Start-Sleep -Milliseconds 300 } }
$stillUp = Gmh-StopRunning
if ($stillUp -gt 0) { Line "        [주의] 끝나지 않은 프로세스가 있습니다. 파일을 바꾸지 못할 수 있습니다." "Yellow" }
# 관리자 권한 · 다른 계정으로 떠 있어 여기서는 보이지 않는 도우미(v1.4.1 까지 '실행 중인데 탭이 안 뜬다' 의 원인).
# 그대로 두면 트레이 아이콘이 두 개가 되고, 같은 기안 창을 두고 새 도우미와 엇갈릴 수 있다.
$hidden = Gmh-HiddenHost
$hiddenStop = ""
if ($hidden -and -not $Auto) {
  Line "        관리자 권한으로 떠 있는 예전 공문 도우미가 있어 끕니다." "Yellow"
  Line "        Windows 확인 창이 뜨면 [예] 를 누르세요(관리자 암호를 모르면 [아니요] — 설치는 계속됩니다)." "Yellow"
  $hiddenStop = Gmh-StopElevated
  $hidden = Gmh-HiddenHost
  if ($hidden) { Line "        끄지 못했습니다. 설치가 끝난 뒤 컴퓨터를 다시 시작하면 사라집니다." "Yellow" }
  else { Line "        껐습니다." "DarkGray" }
}

# 2) 파일 설치
Line "  [2/5] 파일을 설치합니다..."
try {
  [void][System.IO.Directory]::CreateDirectory($GMH_DEST)
  Gmh-Log ("설치 시작 v" + $VER + " · 원본 " + $root + " · 계정 " + $who.User + $(if ($who.Elevated) { " · 관리자 권한" } else { "" }) +
           $(if ($hiddenStop) { " · 숨은 도우미 끄기 " + $hiddenStop + $(if ($hidden) { "(남음)" } else { "" }) } else { "" }))
  # 예전 판의 프로그램 파일을 지운다(설정·기록은 그대로). 여러 판이 섞여 오동작하는 것을 막는다.
  if ($Auto -and (Test-Path -LiteralPath (Join-Path $GMH_DEST "tools\host.ps1"))) {
    $script:Backup = Join-Path $env:TEMP ("GongmunHelper-backup-" + [guid]::NewGuid().ToString("N").Substring(0, 8))
    [void](Gmh-CopyTree $GMH_DEST $script:Backup)
  }
  $keepId = ""
  try { $keepId = ([System.IO.File]::ReadAllText((Join-Path $GMH_DEST "install-id.txt"))).Trim() } catch {}
  $leftOld = @(Gmh-RemoveProgramFiles)
  $count = Gmh-CopyTree $Source $GMH_DEST
  # 사용설명서(트레이 메뉴 · 도우미의 [?] 가 연다). 펴 둔 채여서 못 바꾸면 옆에 새 이름으로 둔다
  try {
    $man = Join-Path $root "사용설명서.pdf"
    if (Test-Path -LiteralPath $man) { $put = Gmh-PutManual $man; if ($put -ne $GMH_MANUAL) { Gmh-Log "사용설명서가 열려 있어 새 이름으로 넣음" } }
  } catch { Gmh-Log ("사용설명서를 넣지 못함: " + $_.Exception.Message) }
  # v1.4.3 까지의 자동 로그인 기록에는 비밀번호 글자 수 · 인증서 이름이 적혔다 — 그런 기록이면 지운다(이 판은 적지 않는다)
  try {
    $al = Join-Path $GMH_DEST "autologin.log"
    if ((Test-Path -LiteralPath $al) -and [System.IO.File]::ReadAllText($al, [System.Text.Encoding]::UTF8) -match '비밀번호 \d+자|인증서 선택: 선택됨') { Remove-Item -LiteralPath $al -Force }
  } catch {}
  # v1.1 이 따로 붙이던 서식 모듈 — 이제 본체의 [작성] 탭에 들어 있다
  Remove-Item -LiteralPath (Join-Path $GMH_DEST "dist\gmh-tpl.js") -Force -ErrorAction SilentlyContinue
  # 설치 번호: 호스트가 주입할 때 화면에 알려 주고, 화면은 이 창에 저장된 설정(결재·수신 프리셋 등)의 번호가 다르면
  # 지우고 새로 시작한다. 위에 덮어 설치(업데이트)하면 번호를 이어 써서 프리셋이 남고, 제거한 뒤 설치하면
  # 번호가 새로 생겨 처음 상태로 시작한다.
  $newId = $(if ($keepId -match '^[0-9a-f]{32}$') { $keepId } else { [guid]::NewGuid().ToString("N") })
  try { [System.IO.File]::WriteAllText((Join-Path $GMH_DEST "install-id.txt"), $newId, (New-Object System.Text.UTF8Encoding($false))) } catch {}
  # 시험 설치 표시: 예약 작업으로 뜨는 호스트는 환경 변수를 못 받으므로 파일로 알린다 → 사용자가 쓰는 창에 붙지 않는다
  if ($GMH_SANDBOX) { [System.IO.File]::WriteAllText((Join-Path $GMH_DEST "sandbox.txt"), (Gmh-MutexName)) }
} catch {
  Line ("  [오류] 파일 설치 실패: " + $_.Exception.Message) "Red"
  Line "         · 트레이의 공문 도우미를 [종료] 하고, 기안 창과 브라우저를 닫은 뒤 다시 실행해 보세요." "Yellow"
  Line "         · 백신이 파일을 막았다면 백신 알림을 확인하고 예외로 등록한 뒤 다시 설치하세요." "Yellow"
  Gmh-Log ("파일 설치 실패: " + $_.Exception.Message)
  Done 1
}

# '인터넷에서 받음' 표시가 남았으면 지운다(내용으로 새로 썼으므로 보통은 없다)
$motwLeft = 0
try { $motwLeft = Gmh-ClearMotw $GMH_DEST } catch {}

# 설치된 파일이 온전한지 본다(백신이 지우거나 바꾸지 않았는지)
$bad = @(Gmh-VerifyCopy $Source $GMH_DEST)
if ($bad.Count -gt 0) {
  Line ("  [오류] 설치된 파일 " + $bad.Count + "개가 없거나 다릅니다: " + (($bad | Select-Object -First 4) -join ", ")) "Red"
  Line "         백신(V3 · 알약 · Windows 보안)이 파일을 지웠을 수 있습니다. 백신의 '검역소/차단 기록'을 확인해" "Yellow"
  Line ("         복원하고, " + $GMH_DEST + " 폴더를 예외로 등록한 뒤 설치.bat 을 다시 실행하세요.") "Yellow"
  Gmh-Log ("파일 확인 실패: " + ($bad -join ", "))
  Done 1
}
Line ("        파일 " + $count + "개 설치 · 확인 완료") "DarkGray"
if ($leftOld.Count -gt 0) { Line ("        (예전 파일 일부를 지우지 못해 덮어썼습니다: " + ($leftOld -join ", ") + ")") "DarkGray" }

# 예전(1.0) 시작 방식(바로가기 + run.vbs) 흔적 제거
Gmh-RemoveLegacyStartup
# 시작 메뉴에 [공문 도우미](파일 변환 · 문서 검색 · 제출기한 등 도우미 창)
[void](Gmh-MakeShortcut $GMH_MENU_LNK)
# 탐색기에서 파일을 오른쪽 클릭하고 [보내기] 로 바로 열 수 있게 한다
[void](Gmh-MakeShortcut $GMH_SEND_LNK -Send)

# 예전 판(1.1.1~1.2.0)이 만든 서명 인증서의 키를 조용히 지운다(확인 창 없음)
[void](Gmh-RemoveOldCert)
$oldRoot = Gmh-HasRootCert

# 3) 점검: 이 PC 에서 실제로 뜨는지 한 번 띄워 본다(창·트레이는 만들지 않는다)
Line "  [3/5] 이 PC 에서 동작하는지 점검합니다(10초쯤 걸릴 수 있습니다)..."
$firstHow = if (Gmh-PolicyLocked) { "command" } else { "file" }
$wait = $(if ($Auto) { 180 } else { 60 })          # 저절로 설치할 때는 자리를 비운 때라 넉넉히 기다린다
$test = Gmh-SelfTest $firstHow $wait
if (-not $test.ok -and -not $test.version) {
  # 아예 뜨지 못했다 — 다른 방식으로 한 번 더
  $otherHow = if ($firstHow -eq "file") { "command" } else { "file" }
  $test2 = Gmh-SelfTest $otherHow $wait
  if ($test2.ok -or $test2.version) { $test = $test2 }
}
Gmh-Log ("점검: ok=" + $test.ok + " how=" + $test.how + " engine=" + $test.engine + " error=" + $test.error)
if (-not $test.ok) {
  Write-Host ""
  Line "  [오류] 설치는 했지만 이 PC 에서 공문 도우미가 뜨지 못합니다." "Red"
  Line ("         이유: " + $test.error) "Red"
  foreach ($l in (Gmh-LogTail 3)) { Line ("         기록: " + $l) "DarkGray" }
  Write-Host ""
  Line "         이렇게 해 보세요." "Yellow"
  Line "          1) 백신(V3 · 알약 · Windows 보안) 알림에 '차단'이 떴는지 보고, 떴다면" "Yellow"
  Line ("             " + $GMH_DEST + " 폴더를 예외(검사 제외)로 등록한 뒤 설치.bat 을 다시 실행") "Yellow"
  Line "          2) Windows 11 '스마트 앱 컨트롤'이 켜져 있으면 끈 뒤 다시 설치(사용법.txt 2번)" "Yellow"
  Line "          3) 그래도 안 되면 아래 두 파일을 제작자에게 보내 주세요." "Yellow"
  Line ("             " + (Join-Path $GMH_DEST "host.log")) "Yellow"
  Line ("             " + (Join-Path $GMH_DEST "install.log")) "Yellow"
  Write-Host ""
  Line ("         지우려면 " + (Join-Path $GMH_DEST "제거.bat") + " 를 실행하세요(이 폴더의 제거.bat 도 됩니다).") "DarkGray"
  Done 2
}
Gmh-SetLaunchHow $test.how
Line ("        점검 통과 (v" + $test.version + " · " + $test.engine + ")") "DarkGray"
if ($test.how -eq "command") { Line "        이 PC 는 스크립트 파일 실행이 막혀 있어, 내용을 읽어 실행하는 방식으로 등록합니다." "DarkGray" }
if ($test.engine -like "엔진 적재 실패*") {
  Line "        [주의] 첨부 분석 · 오타 검사 엔진을 불러오지 못했습니다. 나머지 기능은 동작합니다." "Yellow"
}

# 4) 자동 시작 등록(로그온 예약 작업)
Line "  [4/5] 자동 시작을 등록합니다(로그온 예약 작업)..."
$how = Gmh-RegisterTask
switch ($how) {
  "task"     { Line "        예약 작업으로 등록했습니다." "DarkGray" }
  "shortcut" { Line "        예약 작업이 막혀 시작 프로그램(바로가기)으로 등록했습니다." "Yellow" }
  default    { Line "        [경고] 자동 시작 등록에 실패했습니다. 컴퓨터를 켤 때 자동 실행되지 않습니다." "Yellow" }
}
# [설정]에서 '윈도우 시작 시 자동 실행'을 꺼 둔 PC 는 그대로 꺼 둔다
try {
  $sf = Join-Path $GMH_DEST "settings.json"
  if ($how -eq "task" -and (Test-Path -LiteralPath $sf)) {
    $sj = [System.IO.File]::ReadAllText($sf, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
    if ($null -ne $sj.autoStart -and -not [bool]$sj.autoStart) {
      Disable-ScheduledTask -TaskName $GMH_TASK -ErrorAction SilentlyContinue | Out-Null
      Line "        (설정에서 자동 실행을 꺼 두셔서, 예약 작업은 '사용 안 함'으로 둡니다.)" "DarkGray"
    }
  }
} catch {}

# 5) 지금 실행하고, 정말 떴는지 확인한다
# (도우미는 언제나 이 계정의 일반 권한으로 띄운다 — gmh-common.ps1 의 Gmh-StartNow)
Line "  [5/5] 지금 실행합니다..."
$running = $false; $tray = "none"; $started = ""
if ($env:GMH_NOSTART) {
  Line "        (시험 설치: 실행하지 않습니다)" "DarkGray"
} else {
  $logPos = Gmh-LogSize
  $started = Gmh-StartNow
  $tray = Gmh-WaitTray 60 $logPos
  if ($tray -eq "none" -and $started -eq "task") {          # 예약 작업으로 안 뜨면 직접(관리자 권한 창이면 일반 권한 예약 작업으로)
    $started = Gmh-StartNow -SkipTask
    $tray = Gmh-WaitTray 40 $logPos
  }
  if ($tray -eq "busy" -and -not $Auto) {
    # 보이지 않는 도우미가 이 계정의 이름을 잡고 있어 새 도우미가 그냥 끝났다 — 끄고 한 번 더 띄운다
    Line "        관리자 권한으로 떠 있는 공문 도우미가 새 도우미를 막고 있어 끕니다." "Yellow"
    Line "        Windows 확인 창이 뜨면 [예] 를 누르세요." "Yellow"
    $r = Gmh-StopElevated
    Gmh-Log ("막는 도우미 끄기: " + $r)
    if ($r -eq "done") { $logPos = Gmh-LogSize; $started = Gmh-StartNow; $tray = Gmh-WaitTray 60 $logPos }
  }
  $running = ($tray -eq "ok" -or $tray -eq "slow")
}
Gmh-Log ("설치 끝: 자동시작=" + $how + " 실행방식=" + $test.how + " 띄움=" + $started + " 트레이=" + $tray + " 차단표시남음=" + $motwLeft +
         $(if ($hidden) { " 숨은도우미=" + $hidden } else { "" }))

} catch {
  Write-Host ""
  Line ("  [오류] 설치하다 예상하지 못한 오류가 났습니다: " + $_.Exception.Message) "Red"
  Line ("         (" + $_.InvocationInfo.PositionMessage.Split("`n")[0].Trim() + ")") "DarkGray"
  Line "         설치.bat 을 한 번 더 실행해 보고, 같으면 이 화면을 찍어 제작자에게 보내 주세요." "Yellow"
  try { Gmh-Log ("예상 못 한 오류: " + $_.Exception.Message) } catch {}
  Done 3
}

if ($script:Backup) {
  # 새 판이 정말 떴을 때만 예전 판을 버린다
  if (-not $running -and -not $env:GMH_NOSTART) { Done 4 }
  try { Remove-Item -LiteralPath $script:Backup -Recurse -Force -ErrorAction SilentlyContinue } catch {}
}

Write-Host ""
Line "  --------------------------------------------"
if ($running -or $env:GMH_NOSTART) {
  Line ("   설치가 끝났습니다. (공문 도우미 v" + $VER + ")") "Green"
  Write-Host ""
  if ($running) { Line "   · 작업표시줄 오른쪽 아래 트레이에 파란 문서 아이콘이 있습니다(안 보이면 ∧ 를 누르세요)." "Green" }
  if ($hidden) {
    Write-Host ""
    Line "   ※ 관리자 권한으로 떠 있던 예전 공문 도우미 하나가 남아 있습니다(트레이 아이콘이 두 개일 수 있습니다)." "Yellow"
    Line "     새 도우미는 지금 동작합니다. 컴퓨터를 다시 시작하면 남은 것이 사라집니다." "Yellow"
  }
} else {
  Line "   설치는 됐지만 지금 실행되지 않았습니다." "Yellow"
  Write-Host ""
  if ($tray -eq "busy") {
    Line "   · 관리자 권한으로 떠 있는 공문 도우미 때문에 새 도우미가 뜨지 못했습니다." "Yellow"
    Line "   · 컴퓨터를 다시 시작하면 새 도우미가 저절로 뜹니다." "Yellow"
  } else {
    if ($tray -ne "none") { Line ("   · 이유: " + $tray) "Yellow" }
    Line "   · 로그아웃했다가 다시 로그인(또는 재부팅)하면 자동으로 뜹니다." "Yellow"
    Line "   · 그래도 트레이 아이콘이 없으면 사용법.txt 7번 '설치했는데 동작하지 않는다'를 보세요." "Yellow"
  }
  foreach ($l in (Gmh-LogTail 2)) { Line ("     기록: " + $l) "DarkGray" }
}
Line "   · K-에듀파인에서 기안 창을 열면 [공문도우미] 탭이 자동으로 나타납니다."
Line "     [작성] 탭에 하려는 말을 적으면 공문이 되고, [점검·정돈] 탭에서 정돈하고 점검해 마무리합니다."
Line "   · 트레이 아이콘을 두 번 누르거나 시작 메뉴에서 [공문 도우미] 를 고르면 제출기한 관리, 파일 변환,"
Line "     용량 줄이기, 문서 검색 등을 쓸 수 있는 창이 열립니다."
Line "   · 컴퓨터를 켤 때마다 자동으로 실행됩니다."
Line "   · 사용설명서는 트레이 아이콘을 오른쪽 단추로 눌러 [사용설명서] 를 고르면 열립니다."
Write-Host ""
if ($how -eq "none") {
  Line "   ※ 백신·보안 정책이 자동 시작 등록을 막았을 수 있습니다. 사용법.txt 7번을 보세요." "Yellow"
  Write-Host ""
}
if ($oldRoot) {
  Line "   ※ 예전 판이 넣은 인증서 이름이 '신뢰할 수 있는 루트' 목록에 남아 있습니다." "DarkGray"
  Line "     서명 키를 지웠으므로 효력이 없고, 제거.bat 을 쓰면 함께 지웁니다." "DarkGray"
  Write-Host ""
}
if ($who.Elevated) {
  Line "   ※ 다음부터는 설치.bat 을 그냥 두 번 눌러 실행하세요. 관리자 권한은 필요 없습니다." "DarkGray"
  Write-Host ""
}
Line "   브라우저 확장(데이터취합 · 장바구니 품의)은 따로 넣습니다. 사용법.txt 5번을 보세요."
Write-Host ""
Line ("   삭제하려면 " + (Join-Path $GMH_DEST "제거.bat") + " 를 실행하세요.")
Line "  --------------------------------------------"
Done 0
