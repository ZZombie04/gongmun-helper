# 공문 도우미 제거
#  · 이 파일 하나로 끝까지 지운다(다른 파일에 기대지 않는다). 설치가 반쯤 되다 만 PC, 파일이 일부 없어진 PC,
#    예전 판(1.0~1.3)이 깔린 PC 에서도 그대로 쓸 수 있다. 받은 설치 폴더의 제거.bat 으로도 실행된다.
#  · 하는 일: 실행 중인 도우미 종료 → 자동 시작(예약 작업·시작 바로가기) 삭제 → 예전 인증서 정리 →
#            설치 폴더 삭제 → 업데이트 때 내려받은 임시 폴더 삭제 → 남은 것이 있으면 알려 줌
#  · 관리자 권한 · 다른 계정으로 떠 있어 여기서 보이지 않는 도우미는 이름(뮤텍스)으로 알아내고,
#    Windows 확인 창을 거쳐 끈다. 못 끄면 컴퓨터를 다시 시작하라고 알린다.
#  · 시험용 환경 변수: GMH_DEST(설치 폴더) · GMH_TASK(예약 작업 이름) · GMH_MUTEX · GMH_LEGACY_MUTEX(도우미 이름) ·
#    GMH_NO_ELEVATE(확인 창을 띄우지 않음)
param([switch]$Silent, [switch]$Yes)
$ErrorActionPreference = "Continue"
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}
try { chcp 65001 > $null } catch {}

# 제거.bat 이 '제거 스크립트가 실제로 시작됐는지' 알 수 있게 표시를 남긴다
if ($env:GMH_MARK) { try { [System.IO.File]::WriteAllText($env:GMH_MARK, "started") } catch {} }

$TASK    = if ($env:GMH_TASK) { $env:GMH_TASK } else { "공문도우미" }
$TASKS   = @($TASK, ($TASK + "-시작"))      # 로그온 예약 작업 · 관리자 권한 창에서 일반 권한으로 띄울 때 잠깐 쓰는 작업
$DEST    = if ($env:GMH_DEST) { $env:GMH_DEST } else { Join-Path $env:LOCALAPPDATA "GongmunHelper" }
$SANDBOX = [bool]($env:GMH_TASK -or $env:GMH_DEST)
$LNK     = Join-Path (Join-Path $env:APPDATA "Microsoft\Windows\Start Menu\Programs\Startup") ($TASK + ".lnk")
$CERT    = "CN=Gongmun Helper Self-Signed"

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
function Done([int]$code) {
  if ($script:GmhWin) {
    if (-not $script:Cancelled) {
      $left = @($script:GmhSaid | Where-Object { $_[1] -eq "Yellow" } | ForEach-Object { $_[0] -replace '^[※·]\s*', '' })
      [void][GmhSetup]::Show($(if ($code -eq 0) { "ok" } else { "warn" }), $(if ($code -eq 0) { "공문 도우미를 제거했습니다" } else { "일부를 지우지 못했습니다" }), ($left -join "`n"), [string[]]@("닫기"))
    }
    [GmhSetup]::Quit()
  }
  elseif (-not $Silent) { Write-Host ""; Read-Host "  엔터를 누르면 닫힙니다" | Out-Null }
  exit $code
}

$SESS = -1
try { $SESS = (Get-Process -Id $PID).SessionId } catch {}
# 이 화면(세션)의 도우미만 센다(관리자 권한 창에서는 다른 사람 로그인의 도우미도 보이는데, 그것은 끄지 않는다)
function HostProcesses {
  try {
    return @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe' OR Name='conhost.exe' OR Name='wscript.exe'" -ErrorAction Stop |
      Where-Object {
        $c = [string]$_.CommandLine
        if (-not $c -or $_.ProcessId -eq $PID) { return $false }
        if ($SESS -ge 0 -and $_.SessionId -ne $SESS) { return $false }
        if (-not ($c -like '*host.ps1*-Tray*' -or ($c -like '*GMH_HOME*' -and $c -like '*-Tray*') -or ($c -like '*GMH_HOME*' -and $c -like '*desk.ps1*') -or $c -like '*GongmunHelper*run.vbs*')) { return $false }
        if ($SANDBOX) { return ($c -like ('*' + $DEST + '*')) }
        return $true
      })
  } catch { return @() }
}

# 일반 권한으로는 보이지 않는(관리자 권한 · 다른 계정으로 뜬) 도우미가 이 화면에 있는가 — 이름(뮤텍스)으로 본다.
#   v1.4.2 부터: 이 세션 · 이 계정마다 하나 · v1.4.1 까지: PC 전체에서 하나(다른 사람 로그인의 것일 수도 있어,
#   이 세션에 명령줄을 읽을 수 없는 PowerShell 이 있을 때만 이 화면의 것으로 본다)
function MutexExists([string]$Name) {
  if (-not $Name) { return $false }
  $m = $null
  try { $ok = [System.Threading.Mutex]::TryOpenExisting($Name, [ref]$m); if ($m) { $m.Dispose() }; return [bool]$ok }
  catch [System.UnauthorizedAccessException] { return $true }
  catch { return $false }
}
function HiddenHost {
  $ours = if ($env:GMH_MUTEX) { $env:GMH_MUTEX } elseif ($SANDBOX) { "Local\GongmunHelperTest-" + $TASK } else { "Local\GongmunHelperTray-" + [Security.Principal.WindowsIdentity]::GetCurrent().User.Value }
  if (MutexExists $ours) { return "ours" }
  $legacy = if ($env:GMH_LEGACY_MUTEX) { $env:GMH_LEGACY_MUTEX } elseif ($SANDBOX) { "" } else { "Global\GongmunHelperTray" }
  if ($legacy -and (MutexExists $legacy)) {
    if ($env:GMH_LEGACY_MUTEX) { return "legacy" }
    try {
      $n = @(Get-CimInstance Win32_Process -Filter ("Name='powershell.exe' AND SessionId=" + $SESS) -ErrorAction Stop |
             Where-Object { $_.ProcessId -ne $PID -and -not $_.CommandLine }).Count
      if ($n -gt 0) { return "legacy" }
    } catch {}
  }
  return ""
}
# Windows 확인 창(UAC)을 거쳐, 이 화면(세션)에 관리자 권한 · 다른 계정으로 떠 있는 도우미를 끈다
# 확인 창 뒤에서 도는 PowerShell 에 넘길 인자(설치의 gmh-common.ps1 Gmh-StopArgs 와 같다). 시험 제거에서는 그 폴더의 도우미만.
function StopArgs {
  $only = $(if ($SANDBOX) { " -and [string]`$_.CommandLine -like '*" + $DEST.Replace("'", "''") + "*'" } else { "" })
  $cmd = "Get-CimInstance Win32_Process -Filter 'SessionId=" + [Math]::Max(0, $SESS) + "' | " +
         'Where-Object { $_.ProcessId -ne $PID -and @(''powershell.exe'',''conhost.exe'',''wscript.exe'') -contains $_.Name -and ' +
         '[string]$_.CommandLine -match ''host\.ps1.*-Tray|GMH_HOME.*-Tray|GongmunHelper.*run\.vbs''' + $only + ' } | ' +
         'ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }'
  return ('-NoProfile -WindowStyle Hidden -Command "' + $cmd + '"')
}
function StopElevated {
  if ($SANDBOX -or $env:GMH_NO_ELEVATE) { return "skip" }
  $ps = Join-Path $env:WINDIR "System32\WindowsPowerShell\v1.0\powershell.exe"
  try {
    $p = Start-Process -FilePath $ps -ArgumentList (StopArgs) -Verb RunAs -WindowStyle Hidden -PassThru -ErrorAction Stop
    [void]$p.WaitForExit(30000)
    Start-Sleep -Milliseconds 800
    return "done"
  } catch { return "cancel" }
}

# 열려 있는 K-에듀파인 기안 창에서, 그 사이트에 저장해 둔 도우미 설정(결재·수신 프리셋·패널 위치)과 화면을 지운다.
# 창을 닫아 두었으면 지울 창이 없지만, 다음에 설치할 때 '설치 번호'가 달라 자동으로 새로 시작하므로 어차피 깨끗하다.
# 지운 창 수를 돌려준다. 어떤 오류도 제거를 막지 않는다(전부 try/catch).
$GMH_WIPE_JS = "try{var g=window.__GMH__;if(g){if(g._ui)g._ui.boot=function(){};if(g.wipe)g.wipe();else if(g.teardown)g.teardown();}}catch(e){}" +
  "try{window.__RCVR__&&window.__RCVR__.teardown&&window.__RCVR__.teardown();}catch(e){}" +
  "try{window.localStorage.removeItem('GMH_SETTINGS_V1');window.localStorage.removeItem('GMH_SETTINGS_V1_probe');window.localStorage.removeItem('GMH_RCVR_V1');}catch(e){}" +
  "try{document.cookie='GMH_SETTINGS_V1=;expires=Thu, 01 Jan 1970 00:00:00 GMT;path=/';}catch(e){}" +
  "try{var h=document.documentElement;h.removeAttribute('data-gmh-installed');h.removeAttribute('data-gmh-build');h.removeAttribute('data-gmh-install');h.removeAttribute('data-rcver-installed');}catch(e){}" +
  "try{window.__GMH_INSTALLED__=false;window.__RCVR_INSTALLED__=false;}catch(e){}"
function ClearPageData {
  $n = 0
  try {
    if (-not ("GmhUninIE" -as [type])) {
      Add-Type -TypeDefinition @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public class GmhUninIE {
  public delegate bool EnumProc(IntPtr h, IntPtr p);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr p);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr h, EnumProc cb, IntPtr p);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern uint RegisterWindowMessage(string s);
  [DllImport("user32.dll")] public static extern IntPtr SendMessageTimeout(IntPtr h, uint msg, IntPtr wp, IntPtr lp, uint flags, uint timeout, out IntPtr res);
  [DllImport("oleacc.dll", PreserveSig=false)]
  [return: MarshalAs(UnmanagedType.Interface)]
  public static extern object ObjectFromLresult(IntPtr lResult, ref Guid riid, IntPtr wParam);
  [DllImport("user32.dll")] static extern int GetWindowLong(IntPtr h, int i);
  static string ClassOf(IntPtr h){ var sb=new StringBuilder(256); GetClassName(h,sb,256); return sb.ToString(); }
  public static List<IntPtr> FindServers(){
    var tops=new List<IntPtr>(); EnumWindows(delegate(IntPtr h, IntPtr p){ tops.Add(h); return true; }, IntPtr.Zero);
    var res=new List<IntPtr>();
    // 맨 위에 뜬 "Internet Explorer_Server" 는 펼친 선택 목록이다. 손대면 그 창이 꺼진다(host.ps1 IsDocumentHost)
    foreach(var t in tops){
      var local=new List<IntPtr>(); EnumChildWindows(t, delegate(IntPtr c, IntPtr p){ local.Add(c); return true; }, IntPtr.Zero);
      foreach(var k in local){ if(ClassOf(k)=="Internet Explorer_Server" && (GetWindowLong(k,-16) & 0x40000000)!=0 && !res.Contains(k)) res.Add(k); }
    }
    return res;
  }
  public static object GetDocument(IntPtr h){
    uint msg=RegisterWindowMessage("WM_HTML_GETOBJECT"); IntPtr r;
    SendMessageTimeout(h, msg, IntPtr.Zero, IntPtr.Zero, 2, 4000, out r);
    if(r==IntPtr.Zero) return null;
    Guid iid=new Guid("332C4425-26CB-11D0-B483-00C04FD90119");
    return ObjectFromLresult(r, ref iid, IntPtr.Zero);
  }
}
"@
    }
    foreach ($h in [GmhUninIE]::FindServers()) {
      $doc = $null
      try { $doc = [GmhUninIE]::GetDocument($h) } catch { continue }
      if ($null -eq $doc) { continue }
      $url = ""
      try { $url = [string]$doc.url } catch { continue }
      if ($url -notlike "*klef.goe.go.kr*") { continue }
      try { $doc.parentWindow.execScript($GMH_WIPE_JS, "JavaScript") | Out-Null; $n++ } catch {}
    }
  } catch {}
  return $n
}

Write-Host ""
Line "  ============================================" "Cyan"
Line "     공문 도우미 제거" "Cyan"
Line "  ============================================" "Cyan"
Write-Host ""
Line ("  " + $DEST + " 를 삭제하고")
Line "  자동 시작(예약 작업)을 지웁니다. 설정(자동 로그인용 인증서 암호 포함)과 저장한 제출기한 · 수신자 그룹 ·"
Line "  문서 검색 목록 · 캘린더 연결 정보도 함께 지워집니다. (캘린더로 이미 보낸 일정은 그 캘린더에 남습니다)"
Write-Host ""
if (-not $Silent -and (Get-Command Open-GmhWindow -ErrorAction SilentlyContinue)) {
  Open-GmhWindow "공문 도우미 제거" @("실행 중인 공문 도우미 종료", "자동 실행 해제", "예전 인증서 정리", "설치 폴더 삭제", "임시 파일 삭제") (Join-Path $DEST "app.ico")
}
$ans = if ($Yes) { "Y" }
  elseif ($script:GmhWin) {
    $k = [GmhSetup]::Show("ask", "공문 도우미를 제거할까요?", "환경설정(인증서 암호 포함), 제출기한, 수신자 그룹, 검색 목록, 캘린더 연결 정보도 함께 삭제됩니다.`n캘린더로 이미 보낸 일정은 해당 캘린더에 남습니다.", [string[]]@("제거", "취소"))
    if ($k -eq 0) { [GmhSetup]::Run("공문 도우미 제거"); "Y" } else { $script:Cancelled = $true; "N" }
  }
  else { Read-Host "  정말 제거할까요? (Y/N)" }
if ($ans -notmatch '^[Yy]') {
  Write-Host ""
  Line "  취소했습니다."
  Done 0
}

# 이 창(과 이 창을 띄운 창)이 설치 폴더 안에 서 있으면 폴더를 지울 수 없다. 임시 폴더로 옮겨 선다.
try { Set-Location -LiteralPath $env:TEMP } catch {}
try { [Environment]::CurrentDirectory = $env:TEMP } catch {}

Write-Host ""
Line "  [1/5] 실행 중인 프로그램을 종료합니다..."
try { if (-not $SANDBOX -and (Get-Command Stop-ScheduledTask -ErrorAction SilentlyContinue)) { Stop-ScheduledTask -TaskName $TASK -ErrorAction SilentlyContinue } } catch {}
foreach ($p in (HostProcesses)) { try { Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue } catch {} }
$until = (Get-Date).AddSeconds(8)
while ((Get-Date) -lt $until -and @(HostProcesses).Count -gt 0) { Start-Sleep -Milliseconds 250 }
$up = @(HostProcesses).Count
if ($up -gt 0) { Line ("        [주의] 끝나지 않은 프로세스 " + $up + "개가 있습니다.") "Yellow" }
# 열려 있는 K-에듀파인 창에서 도우미와 저장된 설정(프리셋·패널 위치)을 지운다(설치하기 전으로 되돌리기)
# (시험 설치는 사용자가 쓰는 창을 건드리지 않는다)
$pageWiped = $(if ($SANDBOX) { 0 } else { ClearPageData })
if ($pageWiped -gt 0) { Line ("        열려 있는 K-에듀파인 창 " + $pageWiped + "개의 저장된 설정을 지웠습니다.") "DarkGray" }
$hidden = HiddenHost
if ($hidden) {
  Line "        관리자 권한으로 떠 있는 공문 도우미가 있어 끕니다." "Yellow"
  Line "        Windows 확인 창이 뜨면 [예] 를 누르세요(관리자 암호를 모르면 [아니요])." "Yellow"
  [void](StopElevated)
  $hidden = HiddenHost
  if (-not $hidden) { Line "        껐습니다." "DarkGray" }
}

Line "  [2/5] 자동 시작 등록을 지웁니다..."
foreach ($t in $TASKS) {
  try {
    if (Get-Command Unregister-ScheduledTask -ErrorAction SilentlyContinue) {
      Unregister-ScheduledTask -TaskName $t -Confirm:$false -ErrorAction SilentlyContinue
    }
  } catch {}
  try { & schtasks.exe /Delete /TN $t /F 2>$null | Out-Null } catch {}
}
$links = @($LNK); if (-not $SANDBOX) { $links += @((Join-Path ([Environment]::GetFolderPath("Programs")) "공문 도우미.lnk"), (Join-Path ([Environment]::GetFolderPath("Desktop")) "공문 도우미.lnk"), (Join-Path ([Environment]::GetFolderPath("SendTo")) "공문 도우미.lnk")) }
foreach ($l in $links) { try { if (Test-Path -LiteralPath $l) { Remove-Item -LiteralPath $l -Force -ErrorAction SilentlyContinue } } catch {} }
$taskLeft = $false
try { if (Get-Command Get-ScheduledTask -ErrorAction SilentlyContinue) { $taskLeft = [bool](Get-ScheduledTask -TaskName $TASK -ErrorAction SilentlyContinue) } } catch {}

Line "  [3/5] 예전 판이 만든 인증서를 정리합니다..."
$hasRoot = $false
try { $hasRoot = [bool](Get-ChildItem Cert:\CurrentUser\Root -ErrorAction SilentlyContinue | Where-Object { $_.Subject -eq $CERT }) } catch {}
if ($hasRoot -and -not $SANDBOX) { Line "        '신뢰할 수 있는 루트'에서 지울 때 Windows 확인 창이 뜹니다. [예] 를 누르세요." "Yellow" }
# 인증서 저장소는 PC 의 것이라 시험 제거(GMH_DEST · GMH_TASK)에서는 건드리지 않는다
foreach ($store in $(if ($SANDBOX) { @() } else { @("My", "TrustedPublisher", "Root") })) {
  try {
    Get-ChildItem ("Cert:\CurrentUser\" + $store) -ErrorAction SilentlyContinue | Where-Object { $_.Subject -eq $CERT } | ForEach-Object {
      try {
        if ($store -eq "My") { Remove-Item $_.PSPath -DeleteKey -Force -ErrorAction Stop }
        else { Remove-Item $_.PSPath -Force -ErrorAction Stop }
      } catch {}
    }
  } catch {}
}

Line "  [4/5] 설치 폴더를 지웁니다..."
$left = @()
if (Test-Path -LiteralPath $DEST) {
  for ($try = 0; $try -lt 5; $try++) {
    try { Remove-Item -LiteralPath $DEST -Recurse -Force -ErrorAction SilentlyContinue } catch {}
    if (-not (Test-Path -LiteralPath $DEST)) { break }
    # 읽기 전용·숨김 표시나 잠깐의 잠금 때문에 남았으면 cmd 로 한 번 더
    try { & cmd.exe /d /c ('rd /s /q "' + $DEST + '"') 2>$null | Out-Null } catch {}
    if (-not (Test-Path -LiteralPath $DEST)) { break }
    Start-Sleep -Milliseconds 700
  }
  if (Test-Path -LiteralPath $DEST) {
    try { $left = @(Get-ChildItem -LiteralPath $DEST -Recurse -File -Force -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName.Substring($DEST.Length + 1) }) } catch {}
  }
}

Line "  [5/5] 내려받아 둔 임시 파일을 지웁니다..."
if (-not $SANDBOX) {
  try {
    Get-ChildItem -LiteralPath $env:TEMP -Directory -Filter "GongmunHelper-update-*" -ErrorAction SilentlyContinue |
      ForEach-Object { try { Remove-Item -LiteralPath $_.FullName -Recurse -Force -ErrorAction SilentlyContinue } catch {} }
  } catch {}
}

Write-Host ""
$code = 0
if (Test-Path -LiteralPath $DEST) {
  $code = 1
  if ($left.Count -eq 0) {
    Line "  프로그램 파일은 모두 지웠고, 빈 폴더만 남았습니다(다른 창이 그 폴더를 열고 있습니다)." "Yellow"
    Line ("  탐색기에서 " + $DEST + " 폴더를 닫은 뒤 직접 지우면 됩니다.") "Yellow"
  } else {
    Line ("  파일 " + $left.Count + "개를 지우지 못했습니다: " + (($left | Select-Object -First 4) -join ", ")) "Yellow"
    Line "  · 엣지·크롬에 넣은 확장 '공문 도우미'가 이 폴더(edge-ext)를 쓰고 있으면 브라우저를 닫고 다시 실행하세요." "Yellow"
    Line "  · 그래도 남으면 컴퓨터를 다시 켠 뒤 이 제거.bat 을 한 번 더 실행하세요." "Yellow"
    Line ("    남은 폴더: " + $DEST) "Yellow"
  }
} else {
  Line "  제거가 끝났습니다. 설치하기 전으로 되돌렸습니다." "Green"
  if ($pageWiped -gt 0) {
    Line "  열려 있던 K-에듀파인 창의 저장된 설정(프리셋·패널 위치)도 지웠습니다."
  } else {
    Line "  (K-에듀파인 창을 닫아 두셨다면, 저장된 설정은 다음에 설치할 때 자동으로 새로 시작됩니다.)"
  }
}
if ($taskLeft) {
  $code = 1
  Line "  [주의] 예약 작업 '공문도우미'를 지우지 못했습니다. 작업 스케줄러에서 직접 지워 주세요." "Yellow"
}
if ($hidden) {
  Line "  [주의] 관리자 권한으로 떠 있는 공문 도우미를 끄지 못했습니다. 컴퓨터를 다시 시작하면 사라집니다." "Yellow"
}
Write-Host ""
Line "  브라우저 확장 '공문 도우미'를 넣으셨다면 edge://extensions (크롬은 chrome://extensions) 에서 직접 제거해 주세요."
Done $code
