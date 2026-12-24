/* =============================================================================
 * 공문 도우미 — 데이터취합 제출기관(수신자) 자동추가
 *
 *  기관 이름을 목록으로 넣으면 검색 → 선택 → 추가까지 자동으로 처리한다.
 *
 *  ※ 이 화면은 eXBuilder6 로 만들어져 있고 스크립트가 만든 마우스 이벤트를
 *    무시한다. 그래서 백그라운드가 디버거 프로토콜로 '진짜' 입력을 보낸다.
 *    작업하는 동안 브라우저 위쪽에 디버깅 안내 띠가 뜨는데, 끝나면 사라진다.
 *
 *  제작 · 평택교육지원청 장학사 강주원  ·  https://joo.is/ai리치쌤
 * ========================================================================== */
(function () {
  'use strict';

  if (window.__GMD_LOADED__) return;
  window.__GMD_LOADED__ = true;

  var AUTHOR = '평택교육지원청 장학사 강주원';
  var AUTHOR_URL = 'https://joo.is/ai리치쌤';
  var MODAL_TEXT = '제출기관(수신자) 지정';

  var S = { names: [], results: [], running: false, cancel: false };
  var el = {};

  /* ─────────────────────────────────────────── 기본 도구 */

  function vis(e) {
    if (!e) return false;
    var r = e.getBoundingClientRect();
    if (r.width <= 0 || r.height <= 0) return false;
    var cs = getComputedStyle(e);
    return cs.visibility !== 'hidden' && cs.display !== 'none';
  }
  function txt(e) { return ((e && (e.innerText || e.textContent)) || '').replace(/\s+/g, ' ').trim(); }
  function clean(s) {
    return String(s).replace(/해제|선택|트리항목 체크상자|\d+단계/g, '').replace(/\s+/g, ' ').trim();
  }
  function esc(s) {
    return String(s == null ? '' : s)
      .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
  }
  var sleep = function (ms) { return new Promise(function (r) { setTimeout(r, ms); }); };

  function send(msg) {
    return new Promise(function (resolve) {
      try {
        chrome.runtime.sendMessage(msg, function (res) {
          if (chrome.runtime.lastError) resolve({ ok: false, error: chrome.runtime.lastError.message });
          else resolve(res || { ok: false, error: '응답 없음' });
        });
      } catch (e) { resolve({ ok: false, error: String(e.message || e) }); }
    });
  }

  /** 누를 수 있는 자리로 올리고 가운데 좌표를 구한다. */
  async function spotOf(e) {
    var r = e.getBoundingClientRect();
    var out = r.top < 0 || r.left < 0 ||
              r.bottom > (window.innerHeight || 0) || r.right > (window.innerWidth || 0);
    if (out) {
      try { e.scrollIntoView({ block: 'center', inline: 'center' }); } catch (x) {
        try { e.scrollIntoView(); } catch (x2) {}
      }
      await sleep(120);
      r = e.getBoundingClientRect();
    }
    if (r.width <= 0 || r.height <= 0) return null;
    var x = r.left + r.width / 2, y = r.top + r.height / 2;
    if (x < 0 || y < 0 || x > (window.innerWidth || 0) || y > (window.innerHeight || 0)) return null;
    return { x: x, y: y };
  }

  /** 요소 한가운데를 진짜로 클릭한다. */
  async function clickEl(e) {
    var s = await spotOf(e);
    if (!s) return { ok: false, error: '단추가 화면 밖에 있습니다.' };
    return send({ cmd: 'click', x: s.x, y: s.y });
  }
  async function typeInto(e, text) {
    var s = await spotOf(e);
    if (!s) return { ok: false, error: '검색 칸이 화면 밖에 있습니다.' };
    return send({ cmd: 'type', x: s.x, y: s.y, text: text });
  }

  /* ─────────────────────────────────────────── 화면 요소 */

  function findModal() {
    var d = document.querySelector('.cl-dialog-wrapper');
    if (d && vis(d) && txt(d).indexOf(MODAL_TEXT) >= 0) return d;
    var all = document.querySelectorAll('[class*="cl-dialog"],[role=dialog]');
    for (var i = 0; i < all.length; i++) {
      if (vis(all[i]) && txt(all[i]).indexOf(MODAL_TEXT) >= 0) return all[i];
    }
    return null;
  }

  function searchInput(m) {
    var els = m.querySelectorAll('input[type=text],input:not([type])');
    for (var i = 0; i < els.length; i++) if (vis(els[i])) return els[i];
    return null;
  }

  function button(m, texts, exact) {
    var els = m.querySelectorAll('[class*="cl-button"],button,a,[role=button]');
    for (var i = 0; i < els.length; i++) {
      var e = els[i];
      if (!vis(e)) continue;
      var t = txt(e);
      for (var k = 0; k < texts.length; k++) {
        if (exact ? (t === texts[k]) : (t.indexOf(texts[k]) >= 0)) return e;
      }
    }
    return null;
  }

  /* ─────────────────────────────────────────── 소속 거르기 */

  /** 먼저 볼 지역(쉼표로 여러 곳). 1.3 에서 고른 소속은 짧은 이름으로 옮긴다. */
  function firstRegions() {
    var v = null;
    try {
      v = localStorage.getItem('GMD_FIRST');
      if (v == null) {
        var old = JSON.parse(localStorage.getItem('GMD_REGIONS_SEL') || '[]');
        v = old.length > 8 ? '' : old.map(function (n) { return n === '경기도교육청' ? '도교육청' : String(n).replace(/^경기도|교육지원청$/g, ''); }).join(', ');
      }
    } catch (e) {}
    return v || '';
  }
  function saveFirst(v) { try { localStorage.setItem('GMD_FIRST', v); } catch (e) {} }

  /** '경기도평택교육지원청 평택초등학교' 가 적어 둔 지역의 것인가 */
  function inRegion(text, word) {
    var org = norm(text).split(' ')[0];
    if (/^(도|시|본)?\s*교육청$/.test(word)) return /교육청$/.test(org) && !/지원청$/.test(org);
    word = word.replace(/교육지원청$/, '');
    return !!word && org.indexOf(word) >= 0;
  }

  /** 글자를 비교하기 좋게 다듬는다. */
  function norm(t) { return String(t || '').replace(/\s+/g, ' ').trim(); }

  /** 이름만 떼어낸다 (소속을 떼고 마지막 덩어리). */
  function lastWord(t) {
    var a = norm(t).split(' ');
    return a[a.length - 1];
  }

  /** 여러 건이 나왔을 때 하나를 고른다.
   *  @returns {object} { one: 항목|null, left: 남은 후보들, why: 설명 }
   */
  function chooseOne(hit, name) {
    var picked = firstRegions().split(/[,\s\/]+/).filter(Boolean), i, j;

    // 1) 고른 소속이 있으면 그쪽만 남긴다.
    //    하나도 맞지 않으면 거르지 않는다(찾은 것을 버리지 않는다).
    if (picked.length) {
      var keep = [];
      for (i = 0; i < hit.length; i++) {
        for (j = 0; j < picked.length; j++) {
          if (inRegion(hit[i].text, picked[j])) { keep.push(hit[i]); break; }
        }
      }
      if (keep.length) hit = keep;
    }

    if (hit.length === 1) return { one: hit[0], left: hit };

    // 2) 글자가 모두 같으면 같은 기관이다. 맨 위에 있는 것을 고른다.
    var seen = [], first = norm(hit[0].text);
    var allSame = true;
    for (i = 0; i < hit.length; i++) {
      var t = norm(hit[i].text);
      if (t !== first) allSame = false;
      if (seen.indexOf(t) < 0) seen.push(t);
    }
    if (allSame) {
      /* 목록이 가끔 같은 줄을 여러 번 그린다. 같은 기관이니 하나만 넣으면 된다.
         다만 체크상자가 달린 줄이 진짜 항목이므로 그쪽을 먼저 고른다. */
      var withBox = null;
      for (i = 0; i < hit.length; i++) { if (hit[i].cb) { withBox = hit[i]; break; } }
      return { one: withBox || hit[0], left: hit };
    }

    // 3) 서로 다른 것들 중 이름이 정확히 같은 것이 하나뿐이면 그것.
    var exact = [];
    for (i = 0; i < hit.length; i++) if (lastWord(hit[i].text) === name) exact.push(hit[i]);
    var exactTexts = [];
    for (i = 0; i < exact.length; i++) {
      var et = norm(exact[i].text);
      if (exactTexts.indexOf(et) < 0) exactTexts.push(et);
    }
    if (exact.length && exactTexts.length === 1) {
      return { one: exact[0], left: exact };
    }

    return { one: null, left: hit, texts: seen };
  }

  /** 왼쪽 트리 항목들.
      화면 부품 이름이 판마다 조금씩 달라서 차례로 찾는다. */
  var TREE_SELECTORS = [
    '.cl-tree-list .cl-tree-item, .cl-tree .cl-tree-item',
    '[class*="cl-tree"] [class*="tree-item"]',
    '[class*="cl-tree"] [role="treeitem"]',
    '[role="treeitem"]'
  ];

  function treeItems(m) {
    for (var s = 0; s < TREE_SELECTORS.length; s++) {
      var out = [];
      var list = m.querySelectorAll(TREE_SELECTORS[s]);
      for (var i = 0; i < list.length; i++) {
        var n = list[i];
        if (!vis(n)) continue;
        var t = clean(txt(n));
        if (!t) continue;
        out.push({
          el: n, text: t,
          cb: n.querySelector('[class*="checkbox"],input[type=checkbox]')
        });
      }
      if (out.length) return out;
    }
    return [];
  }

  /** 오른쪽 '선택 수신자 목록' 행 수 (머리글 제외) */
  function recvCount(m) {
    var rows = m.querySelectorAll('[class*="cl-grid-row"]');
    var n = 0;
    for (var i = 0; i < rows.length; i++) if (vis(rows[i])) n++;
    return Math.max(0, n - 1);
  }

  /* ─────────────────────────────────────────── 한 건 처리 */

  /** @param {string} [want] 여러 곳 가운데 사용자가 고른 기관(목록에 보이는 글 그대로) */
  async function processOne(m, name, want) {
    var inp = searchInput(m);
    var btnSearch = button(m, ['조회', '검색']);
    var btnAdd = button(m, ['추가']);
    if (!inp) return { name: name, status: 'error', detail: '검색 칸을 찾지 못했습니다. 조직도 탭을 눌러 주세요.' };
    if (!btnSearch) return { name: name, status: 'error', detail: '[조회] 단추를 찾지 못했습니다. 조직도 탭을 눌러 주세요.' };
    if (!btnAdd) return { name: name, status: 'error', detail: '[추가] 단추를 찾지 못했습니다. 조직도 탭을 눌러 주세요.' };

    var before = treeItems(m).map(function (t) { return t.text; }).join('|');

    var r1 = await typeInto(inp, name);
    if (!r1.ok) return { name: name, status: 'error', detail: '입력 실패: ' + r1.error };
    await sleep(80);

    var r2 = await clickEl(btnSearch);
    if (!r2.ok) return { name: name, status: 'error', detail: '조회 실패: ' + r2.error };

    // 결과가 바뀔 때까지 기다린다
    var t0 = Date.now(), items = [];
    while (Date.now() - t0 < 9000) {
      await sleep(180);
      items = treeItems(m);
      var now = items.map(function (t) { return t.text; }).join('|');
      if (now !== before && items.length) break;
      if (items.some(function (t) { return t.text.indexOf(name) >= 0; })) break;
    }

    var hit = items.filter(function (t) { return t.text.indexOf(name) >= 0; });
    if (hit.length === 0) return { name: name, status: 'none', detail: '검색 결과 없음' };

    if (want) hit = hit.filter(function (t) { return norm(t.text) === want; });
    if (hit.length === 0) return { name: name, status: 'none', detail: '검색 결과 없음' };
    var ch = chooseOne(hit, name);
    if (!ch.one) {
      return {
        name: name, status: 'many',
        detail: '',
        candidates: ch.texts.slice(0, 12)
      };
    }

    var target = ch.one;
    var cnt0 = recvCount(m);

    var r3 = await clickEl(target.cb || target.el);
    if (!r3.ok) return { name: name, status: 'error', detail: '선택 실패: ' + r3.error };
    await sleep(140);

    var r4 = await clickEl(btnAdd);
    if (!r4.ok) return { name: name, status: 'error', detail: '추가 실패: ' + r4.error };

    var t1 = Date.now();
    while (Date.now() - t1 < 5000) {
      await sleep(160);
      if (recvCount(m) > cnt0) {
        return { name: name, status: 'added',
                 detail: norm(target.text).slice(0, 80) };
      }
    }
    return { name: name, status: 'dup', detail: norm(target.text).slice(0, 80) };
  }

  /* ─────────────────────────────────────────── 실행 */

  function readNames() {
    var seen = {}, names = [];
    (el.names ? el.names.value : '').split(/[\r\n,;\t]+/).forEach(function (v) {
      v = v.replace(/\s+/g, ' ').trim();
      if (!v || seen[v]) return;
      seen[v] = true;
      names.push(v);
    });
    return names;
  }

  /** 기관들을 차례로 넣는다. jobs: [{ name, want, at }] (at = 고쳐 쓸 결과 줄) */
  async function work(jobs) {
    if (S.running || !jobs.length) return;
    var m = findModal();
    if (!m) { say('제출기관 지정 창을 열어 주세요.', 'bad'); return; }
    S.running = true; S.cancel = false; lock(true);
    say('준비하는 중');
    var at = await send({ cmd: 'attach' });
    if (!at.ok) {
      S.running = false; lock(false);
      say('개발자 도구(F12)를 닫고 다시 시도해 주세요.', 'bad'); el.stat.title = at.error || '';
      return;
    }
    for (var i = 0; i < jobs.length && !S.cancel; i++) {
      var j = jobs[i], r;
      say('추가 중 ' + (i + 1) + ' / ' + jobs.length + ', 화면을 누르지 마세요');
      el.barIn.style.width = Math.round((i / jobs.length) * 100) + '%';
      try { r = await processOne(findModal() || m, j.name, j.want); }
      catch (e) { r = { name: j.name, status: 'error', detail: String(e.message || e) }; }
      if (j.at != null) S.results[j.at] = r; else S.results.push(r);
      renderResults();
      await sleep(120);
    }
    await send({ cmd: 'detach' });
    S.running = false; lock(false); renderResults();
    var n = count();
    say((S.cancel ? '중지했습니다. ' : '') + '추가 ' + (n.added || 0) + '곳' + (n.dup ? ', 이미 있음 ' + n.dup + '곳' : '') + (n.todo ? ', 확인 필요 ' + n.todo + '곳' : ''), n.todo ? 'warn' : 'good');
  }

  function run() {
    var names = readNames();
    if (!names.length) { say('기관명을 입력해 주세요.', 'bad'); el.names.focus(); return; }
    S.results = []; renderResults();
    work(names.map(function (n) { return { name: n }; }));
  }
  function count() {
    var o = { todo: 0 };
    S.results.forEach(function (r) { o[r.status] = (o[r.status] || 0) + 1; if (r.status !== 'added' && r.status !== 'dup') o.todo++; });
    return o;
  }

  /* ─────────────────────────────────────────── 화면 */

  function build() {
    if (document.getElementById('gmd-panel')) return;
    var tab = document.createElement('div');
    tab.id = 'gmd-tab'; tab.title = '제출기관 추가'; tab.textContent = '기관 추가';
    document.body.appendChild(tab);

    var p = document.createElement('div');
    p.id = 'gmd-panel'; p.setAttribute('role', 'dialog'); p.setAttribute('aria-label', '제출기관 추가');
    p.innerHTML =
      '<div class="gmd-head" id="gmd-head"><b>제출기관 추가</b><button type="button" class="gmd-x" id="gmd-close" title="닫기" aria-label="닫기">' +
        '<svg viewBox="0 0 24 24"><path d="M6 6l12 12M18 6 6 18"/></svg></button></div>' +
      '<div class="gmd-body" id="gmd-body">' +
        '<label class="gmd-lb" for="gmd-names">기관명<span id="gmd-n"></span></label>' +
        '<textarea class="gmd-in" id="gmd-names" spellcheck="false" placeholder="평택초등학교&#10;평택지산초등학교"></textarea>' +
        '<label class="gmd-lb" for="gmd-first">우선 지역<i>선택</i></label>' +
        '<input class="gmd-in" id="gmd-first" spellcheck="false" placeholder="예: 평택, 도교육청" title="같은 이름의 기관이 여러 곳일 때 먼저 선택할 지역">' +
        '<div id="gmd-res"></div>' +
      '</div>' +
      '<div class="gmd-foot"><div class="gmd-bar" id="gmd-bar"><i id="gmd-barin"></i></div>' +
        '<div class="gmd-stat" id="gmd-stat" role="status"></div>' +
        '<button type="button" class="gmd-btn" id="gmd-cancel" style="display:none">중지</button>' +
        '<button type="button" class="gmd-btn pri" id="gmd-run">추가 시작</button></div>' +
      '<div class="gmd-credit" id="gmd-credit">제작 · <a href="' + AUTHOR_URL + '" target="_blank" rel="noopener">' + AUTHOR + '</a></div>';
    document.body.appendChild(p);

    el.tab = tab; el.panel = p;
    ['names', 'first', 'n', 'res', 'stat', 'bar', 'run', 'cancel', 'body'].forEach(function (k) { el[k] = document.getElementById('gmd-' + k); });
    el.barIn = document.getElementById('gmd-barin');
    el.first.value = firstRegions();

    tab.addEventListener('click', function () { open(true); });
    document.getElementById('gmd-close').addEventListener('click', function () { if (!S.running) open(false); });
    el.run.addEventListener('click', run);
    el.cancel.addEventListener('click', function () { S.cancel = true; say('중지하는 중'); });
    el.names.addEventListener('input', function () { var n = readNames().length; el.n.textContent = n ? n + '곳' : ''; if (!S.running) say(''); });
    el.first.addEventListener('input', function () { saveFirst(el.first.value); });
    // 이 창에서 누른 글쇠가 데이터취합 화면의 바로 가기로 넘어가지 않게 한다
    ['keydown', 'keyup', 'keypress'].forEach(function (k) { p.addEventListener(k, function (e) { e.stopPropagation(); }); });
    drag(document.getElementById('gmd-head'), p);

    var pos = null;
    try { pos = JSON.parse(localStorage.getItem('GMD_POS') || 'null'); } catch (e) {}
    place(pos && pos.x != null ? pos.x : innerWidth - 360 - 24, pos && pos.y != null ? pos.y : 70);
    addEventListener('resize', function () { place(parseInt(p.style.left, 10), parseInt(p.style.top, 10)); });
  }

  /** 창 밖으로 나가지 않게 놓는다. */
  function place(x, y) {
    el.panel.style.left = Math.max(8, Math.min(x, innerWidth - 368)) + 'px';
    el.panel.style.top = Math.max(8, Math.min(y, Math.max(8, innerHeight - 320))) + 'px';
    el.body.style.maxHeight = Math.max(160, innerHeight - parseInt(el.panel.style.top, 10) - 146) + 'px';
  }

  function drag(handle, target) {
    var on = false, sx = 0, sy = 0, ox = 0, oy = 0;
    handle.addEventListener('mousedown', function (e) {
      if (e.target.closest && e.target.closest('#gmd-close')) return;
      on = true; sx = e.clientX; sy = e.clientY;
      ox = parseInt(target.style.left, 10) || 0; oy = parseInt(target.style.top, 10) || 0;
      e.preventDefault();
    });
    document.addEventListener('mousemove', function (e) { if (on) place(ox + e.clientX - sx, oy + e.clientY - sy); });
    document.addEventListener('mouseup', function () {
      if (!on) return;
      on = false;
      try { localStorage.setItem('GMD_POS', JSON.stringify({ x: parseInt(target.style.left, 10), y: parseInt(target.style.top, 10) })); } catch (e) {}
    });
  }

  function open(v) {
    S.open = v; el.panel.style.display = v ? 'block' : 'none'; look();
    if (v) { place(parseInt(el.panel.style.left, 10), parseInt(el.panel.style.top, 10)); renderResults(); el.names.focus(); }
  }
  function lock(x) {
    el.run.style.display = x ? 'none' : ''; el.cancel.style.display = x ? '' : 'none';
    el.bar.style.display = x ? 'block' : 'none'; el.barIn.style.width = '0'; el.names.disabled = el.first.disabled = x;
    el.panel.className = x ? 'busy' : '';
  }
  function say(t, kind) { el.stat.textContent = t || ''; el.stat.title = t || ''; el.stat.className = 'gmd-stat' + (kind ? ' ' + kind : ''); }

  /** 제출기관 지정 창이 있을 때만 단추를 보이고, 실행 단추를 켠다. */
  function look() {
    var m = !!findModal();
    el.tab.style.display = m && !S.open ? 'block' : 'none';
    if (S.running) return;
    el.run.disabled = !m;
    if (!m) say('제출기관 지정 창을 열어 주세요.'); else if (el.stat.textContent === '제출기관 지정 창을 열어 주세요.') say('');
  }

  function renderResults() {
    var L = { added: '추가함', dup: '이미 있음', many: '선택 필요', none: '없음', error: '실패' }, n = count(), h = [];
    if (S.results.length) {
      h.push('<div class="gmd-lb">결과' + (n.todo && !S.running ? '<a href="#" id="gmd-copy">확인할 기관 복사</a>' : '') + '</div><div class="gmd-list">');
      S.results.forEach(function (r, i) {
        h.push('<div class="gmd-row"><span class="gmd-st ' + r.status + '">' + L[r.status] + '</span><b>' + esc(r.name) + '</b>');
        if (r.detail && r.status !== 'none') h.push('<div class="gmd-dt">' + esc(r.detail) + '</div>');
        (r.candidates || []).forEach(function (c) { h.push('<div class="gmd-pick"><span title="' + esc(c) + '">' + esc(c) + '</span><button type="button" class="gmd-btn sm" data-i="' + i + '" data-c="' + esc(c) + '"' + (S.running ? ' disabled' : '') + '>추가</button></div>'); });
        h.push('</div>');
      });
      h.push('</div>');
    }
    el.res.innerHTML = h.join('');
    [].forEach.call(el.res.querySelectorAll('.gmd-pick button'), function (b) {
      b.addEventListener('click', function () { var i = +b.getAttribute('data-i'); work([{ name: S.results[i].name, want: b.getAttribute('data-c'), at: i }]); });
    });
    var cp = document.getElementById('gmd-copy');
    if (cp) cp.addEventListener('click', function (e) {
      e.preventDefault();
      var t = S.results.filter(function (r) { return r.status !== 'added' && r.status !== 'dup'; }).map(function (r) { return r.name; }).join('\n');
      navigator.clipboard.writeText(t).then(function () { say('복사했습니다.', 'good'); }, function () { say('복사하지 못했습니다.', 'bad'); });
    });
    if (S.running) el.body.scrollTop = el.body.scrollHeight;
  }

  function creditOk() {
    var c = document.getElementById('gmd-credit');
    return !!c && c.innerHTML.indexOf('강주원') >= 0 && c.innerHTML.indexOf('joo.is') >= 0;
  }

  function boot() {
    if (!document.body) { setTimeout(boot, 400); return; }
    build();
    if (!creditOk()) {
      ['gmd-panel', 'gmd-tab'].forEach(function (i) {
        var e = document.getElementById(i);
        if (e && e.parentNode) e.parentNode.removeChild(e);
      });
      return;
    }
    open(false);
    setInterval(function () { if (!document.hidden) look(); }, 1000);
  }

  boot();
})();
