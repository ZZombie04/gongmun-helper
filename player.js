window.FILM_V="e68663be";

(function () {
'use strict'
var $ = function (i) { return document.getElementById(i) }, V = window.FILM_V || '', fr = $('fr'), film = $('film'), stage = $('stage'), po = $('po'), P, N, ci = 0, st = 'idle', want = false, silent = false, rate = 1, vt = 0, last = 0, seekTo = null, drag = false, hideT = 0, au = [], cur = null, tok = 0, ready = false
var fmt = function (s) { s = Math.max(0, Math.floor(s + .02)); return Math.floor(s / 60) + ':' + ('0' + s % 60).slice(-2) }
function fit() { var r = fr.getBoundingClientRect(), k = Math.min(r.width / 1920, r.height / 1080); film.style.transform = 'translate(' + ((r.width - 1920 * k) / 2).toFixed(1) + 'px,' + ((r.height - 1080 * k) / 2).toFixed(1) + 'px) scale(' + k + ')' }
function a(i) { if (!P.chapters[i]) return null; if (!au[i]) { var x = new Audio(); x.preload = 'auto'; x.src = 'a/' + ('0' + i).slice(-2) + '.mp3?v=' + V; x.preservesPitch = true; x.onended = function () { if (i === ci && !silent) next(true) }; x.onwaiting = function () { if (i === ci && want && !silent) ld(true) }; x.onplaying = function () { ld(false) }; au[i] = x } return au[i] }
var ldT = 0; function ld(on) { clearTimeout(ldT); if (on) ldT = setTimeout(function () { $('ld').hidden = false }, 350); else $('ld').hidden = true }
function here() { if (seekTo !== null && cur && cur.readyState >= 1 && !cur.seeking && cur.currentTime >= seekTo - .3) seekTo = null; return seekTo === null }   // 옮길 자리까지 소리가 준비됐는지
function now() { return silent ? vt : !cur ? 0 : here() ? cur.currentTime : seekTo }
function mark() { fr.classList.toggle('pn', want); $('pl').setAttribute('aria-label', want ? '일시 정지' : '재생') }
function load(i, t, play) {
if (cur) cur.pause(); ci = Math.max(0, Math.min(P.chapters.length - 1, i)); var c = P.chapters[ci], n = ++tok; t = Math.max(0, Math.min(c.dur - .05, t || 0)); vt = t
cur = a(ci); cur.playbackRate = rate; cur.muted = fr.classList.contains('mt'); var set = function () { if (n === tok) try { cur.currentTime = t } catch (e) {} }
if (cur.readyState >= 1) set(); else cur.addEventListener('loadedmetadata', set, { once: true })
seekTo = t; for (var k in au) if (Math.abs(k - ci) > 1) { au[k].removeAttribute('src'); au[k].load(); delete au[k] }
want = !!play; mark(); if (play) go(); draw(t, true); setTimeout(function () { if (n === tok && !silent) a(ci + 1); warm(ci, FILM.at(ci, t)) }, 900); hash(t)
}
function go() {
fr.classList.add('go'); fr.classList.remove('wait'); want = true; mark(); last = performance.now(); if (silent) return Promise.resolve(true)
var n = tok; ld(cur.readyState < 3); return cur.play().then(function () { ld(false); return true }, function (e) { if (n !== tok || (e && e.name === 'AbortError')) return false; ld(false); want = false; mark(); return false })
}
function pause() { want = false; if (cur) cur.pause(); mark(); show() }
function next(auto) { if (ci + 1 < P.chapters.length) load(ci + 1, 0, want || auto); else { pause(); draw(P.chapters[ci].dur - .4, true) } }
function sound() { if (!silent) return; silent = false; $('son').hidden = true; fr.classList.remove('mt') }
function seek(g, play) { var i = P.chapters.length - 1; while (i && g < P.chapters[i].start) i--; var t = g - P.chapters[i].start, p = play === undefined ? want : play; if (i !== ci) load(i, t, p); else { vt = t; seekTo = t; try { cur.currentTime = t } catch (e) {} if (p && !want) go(); draw(t, true); hash(t) } }
var seg, lt = -1, lsc = ''
function draw(t, force) {
var c = P.chapters[ci]; t = Math.max(0, Math.min(c.dur - .02, t)); if (!force && Math.abs(t - lt) < .001) return; lt = t
try { FILM.render(ci, t) } catch (e) { console.error(e) }
var i = FILM.at(ci, t), id = c.scenes[i].id, g = c.start + t; warm(ci, i)
if (seg) for (var k = 0; k < seg.length; k++) { var w = k < ci ? 100 : k > ci ? 0 : t / c.dur * 100; if (seg[k].__w !== w) { seg[k].__w = w; seg[k].style.width = w.toFixed(2) + '%' } }
var s = fmt(g); if ($('t0').textContent !== s) { $('t0').textContent = s; $('bar').setAttribute('aria-valuenow', Math.floor(g)); $('bar').setAttribute('aria-valuetext', s) }
if (lsc !== id) { lsc = id; $('nw').textContent = (c.n ? c.n + '. ' : '') + c.title + (N[id] && N[id] !== c.title ? '  ·  ' + N[id] : ''); document.querySelectorAll('#chs .on').forEach(function (x) { x.classList.remove('on') }); var li = document.querySelector('[data-s="' + id + '"]'); if (li) li.classList.add('on'); var h = document.querySelector('[data-c="' + ci + '"]'); if (h) h.classList.add('on') }
}
var wk = '', idle = window.requestIdleCallback || function (f) { return setTimeout(f, 60) }
function warm(c, i) { var k = c + '.' + i; if (wk === k) return; wk = k; idle(function () { if (wk !== k) return; var C = P.chapters[c], q = C.scenes[i + 1] ? [c, i + 1] : P.chapters[c + 1] ? [c + 1, 0] : null, keep = [C.scenes[i].id]; if (q) { FILM.mount(q[0], q[1]); keep.push(P.chapters[q[0]].scenes[q[1]].id) } if (FILM.cur) keep.push(FILM.cur); FILM.drop(keep) }, { timeout: 1500 }) }
function loop(n) {
if (want) { if (silent) { vt += Math.min(.1, (n - last) / 1000) * rate; if (vt >= P.chapters[ci].dur) next(true); else draw(vt) } else if (cur && here() && !cur.seeking) { var x = cur.currentTime; if (!cur.paused && lt >= 0 && x < lt && lt - x < .06) x = lt; draw(x) } } last = n; requestAnimationFrame(loop)
}
function hash(t) { var c = P.chapters[ci], i = FILM.at(ci, t); history.replaceState(null, '', ci || i ? '#' + c.scenes[i].id : location.pathname + location.search) }
function fromHash() { var h = decodeURIComponent(location.hash.slice(1)); for (var i = 0; i < P.chapters.length; i++) for (var j = 0; j < P.chapters[i].scenes.length; j++) if (P.chapters[i].scenes[j].id === h || (P.chapters[i].id === h && !j)) return [i, P.chapters[i].scenes[j].start + (j ? .02 : 0)]; return null }
function list() {
var o = '', e = function (s) { return String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;') }
P.chapters.forEach(function (c, i) {
o += '<li class="ch" data-c="' + i + '"><div class="n">' + (c.n || '') + '</div><div><h2><a href="#' + c.id + '" data-g="' + c.start + '">' + e(c.title) + '</a></h2><div class="d">' + Math.max(1, Math.round(c.dur / 60)) + '분</div></div><ul>' + c.scenes.map(function (s, j) { return '<li data-s="' + s.id + '" data-q="' + e((N[s.id] || c.title) + ' ' + c.title + ' ' + s.caps.map(function (x) { return x[1] }).join(' ')).replace(/"/g, '') .toLowerCase() + '"><a href="#' + s.id + '" data-g="' + (c.start + s.start + (j ? .02 : 0)) + '"><time>' + fmt(c.start + s.start) + '</time>' + e(N[s.id] || c.title) + '<em>' + fmt(s.dur) + '</em></a></li>' }).join('') + '</ul></li>'
})
$('chs').innerHTML = o
$('chs').addEventListener('click', function (v) { var x = v.target.closest('[data-g]'); if (!x || v.ctrlKey || v.metaKey) return; v.preventDefault(); sound(); seek(+x.dataset.g, true); $('top').scrollIntoView() })
$('q').addEventListener('input', function () { var w = this.value.toLowerCase().split(/\s+/).filter(Boolean), n = 0; document.querySelectorAll('#chs .ch').forEach(function (c) { var m = 0; c.querySelectorAll('li').forEach(function (l) { var ok = w.every(function (x) { return l.dataset.q.indexOf(x) >= 0 }); l.hidden = !ok; if (ok) m++ }); c.hidden = !m; n += m }); $('no').hidden = !!n })
}
function show() { fr.classList.remove('idle'); clearTimeout(hideT); hideT = setTimeout(function () { if (want && !drag) fr.classList.add('idle') }, 2600) }
function toggle() { if (silent) { sound(); load(0, 0, true) } else if (want) pause(); else { if (ci === P.chapters.length - 1 && now() > P.chapters[ci].dur - .6) load(0, 0, true); else go() } show() }
function bars() {
$('sg').innerHTML = P.chapters.map(function (c) { return '<i style="flex:' + c.dur + '"><b></b></i>' }).join(''); seg = $('sg').querySelectorAll('b'); $('t1').textContent = fmt(P.dur); var b = $('bar'); b.setAttribute('aria-valuemax', Math.floor(P.dur))
var at = function (v) { var r = b.getBoundingClientRect(); return Math.max(0, Math.min(1, (v.clientX - r.left) / r.width)) * P.dur }
var tip = function (v) { var g = at(v), i = P.chapters.length - 1; while (i && g < P.chapters[i].start) i--; var c = P.chapters[i], s = c.scenes[FILM.at(i, g - c.start)], r = b.getBoundingClientRect(), t = $('tip'); t.textContent = fmt(g) + '  ' + (N[s.id] || c.title); t.classList.add('on'); var h = t.offsetWidth / 2; t.style.left = Math.max(h, Math.min(r.width - h, v.clientX - r.left)) + 'px' }
b.addEventListener('pointermove', function (v) { tip(v); if (drag) seek(at(v), false) }); b.addEventListener('pointerleave', function () { $('tip').classList.remove('on') })
b.addEventListener('pointerdown', function (v) { b.setPointerCapture(v.pointerId); drag = want ? 2 : 1; sound(); if (cur) cur.pause(); want = false; seek(at(v), false) })
b.addEventListener('pointerup', function (v) { if (!drag) return; var p = drag === 2; drag = false; seek(at(v), p); show() })
}
function start() {
P = window.FILM_PLAN; N = FILM.names || {}; bars(); list(); fit(); ready = true
if (window.ResizeObserver) new ResizeObserver(fit).observe(fr); else addEventListener('resize', fit)
$('pl').onclick = toggle; $('big').onclick = toggle; stage.onclick = toggle; po.onclick = toggle
$('son').onclick = function () { sound(); load(0, 0, true); show() }
$('nx').onclick = function () { sound(); if (ci + 1 < P.chapters.length) load(ci + 1, 0, true) }; $('pv').onclick = function () { sound(); load(now() > 4 ? ci : ci - 1, 0, true) }
$('mu').onclick = function () { if (silent) { sound(); seek(P.chapters[ci].start + vt, true); return } var m = fr.classList.toggle('mt'); if (cur) cur.muted = m; this.setAttribute('aria-label', m ? '소리 켜기' : '소리 끄기') }
var R = [1, 1.25, 1.5, 1.75, 2, .75]; $('sp').onclick = function () { rate = R[(R.indexOf(rate) + 1) % R.length]; if (cur) cur.playbackRate = rate; this.textContent = rate + '배속' }
$('cc').onclick = function () { FILM.nocap = !FILM.nocap; this.setAttribute('aria-pressed', String(!FILM.nocap)); FILM.capEl.__v = null; draw(now(), true) }
$('fs').onclick = function () { if (document.fullscreenElement) document.exitFullscreen(); else if (fr.requestFullscreen) fr.requestFullscreen().then(function () { if (screen.orientation && screen.orientation.lock) screen.orientation.lock('landscape').catch(function () {}) }, function () {}) }
fr.addEventListener('pointermove', show); fr.addEventListener('pointerleave', function () { if (want) fr.classList.add('idle') })
addEventListener('keydown', function (v) {
if (v.ctrlKey || v.altKey || v.metaKey || /^(INPUT|TEXTAREA)$/.test(v.target.tagName)) return; var g = P.chapters[ci].start + now(), k = v.key
if (k === ' ' && v.target.tagName === 'BUTTON') return
if (k === ' ' || k === 'k') toggle(); else if (k === 'ArrowRight') { sound(); seek(Math.min(P.dur - .1, g + 5)) } else if (k === 'ArrowLeft') { sound(); seek(Math.max(0, g - 5)) } else if (k === 'f') $('fs').click(); else if (k === 'm') $('mu').click(); else if (k === 'c') $('cc').click(); else if (k === 'Home' && v.target.id === 'bar') seek(0); else return
v.preventDefault(); show()
})
addEventListener('hashchange', function () { var h = fromHash(); if (h) { sound(); load(h[0], h[1], true) } })
document.addEventListener('visibilitychange', function () { last = performance.now() })
$('cp').onclick = function () { var b = this, ok = function () { b.textContent = '복사됨'; setTimeout(function () { b.textContent = '복사' }, 1600) }, t = $('cmd').textContent; if (navigator.clipboard) navigator.clipboard.writeText(t).then(ok); else { var r = document.createRange(); r.selectNodeContents($('cmd')); getSelection().removeAllRanges(); getSelection().addRange(r); document.execCommand('copy'); ok() } }
fr.classList.add('wait'); var h = fromHash(), i = h ? h[0] : 0, t = h ? h[1] : 0; requestAnimationFrame(loop)
var fonts = document.fonts ? Promise.race([Promise.all(['400 20px FilmSans', '600 20px FilmSans', '700 20px FilmSans', '800 20px FilmTitle'].map(function (f) { return document.fonts.load(f, '가나') })), new Promise(function (r) { setTimeout(r, 2500) })]) : Promise.resolve()
fonts.then(function () {
load(i, t, false); return go()   // 소리까지 바로 나면 그대로, 브라우저가 막으면 소리 없이 시작한다
}).then(function (ok) { if (ok) { show(); return } if (matchMedia('(prefers-reduced-motion:reduce)').matches) { fr.classList.remove('go', 'wait'); return } silent = true; fr.classList.add('mt'); $('son').hidden = false; if (h) $('son').lastChild.textContent = '소리 켜고 보기', $('son').onclick = function () { sound(); load(h[0], h[1], true); show() }; vt = t; go(); show() })
}
window.GMP = { seek: function (g, p) { seek(g, p) }, state: function () { return { ci: ci, t: now(), want: want, silent: silent, paused: cur && cur.paused, id: lsc, ready: ready } } }
if (window.FILM_PLAN) start(); else window.addEventListener('load', start)
})()
