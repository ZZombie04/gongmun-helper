
(function () {
'use strict'
const VS = `#version 300 es
precision highp float;
layout(location=0) in vec4 aC;            // 모서리 xyz · 면(0 위 1 왼 2 오른)
layout(location=1) in vec4 aA; layout(location=2) in vec4 aB;   // xyz · 크기
layout(location=3) in vec4 aA0; layout(location=4) in vec4 aA1; layout(location=5) in vec4 aA2;
layout(location=6) in vec4 aB0; layout(location=7) in vec4 aB1; layout(location=8) in vec4 aB2;
layout(location=9) in vec3 aR;            // 늦게 떠나는 정도(옆으로) · (높이로) · 무작위
uniform float uT,uTime,uArc,uUp,uYaw,uDrop; uniform vec4 uView; uniform vec3 uM; uniform vec2 uRes; uniform float uPop;
out vec3 vC;
float ease(float t){return t*t*t*(t*(t*6.-15.)+10.);}
float back(float t){float s=1.3;t-=1.;return t*t*((s+1.)*t+s)+1.;}
void main(){
float d=mix(aR.x,aR.y,uUp), t=clamp(uT*1.9-d*.9,0.,1.), e=ease(t);
vec3 p=mix(aA.xyz,aB.xyz,mix(e,back(t),uUp*.6)); float s=mix(aA.w,aB.w,e), fly=sin(3.14159*t);
p.z+=fly*uArc*(.45+.9*aR.z); p.xy+=fly*(vec2(fract(aR.z*7.3),fract(aR.z*13.7))-.5)*uArc*.55;
p.z+=(1.-e)*uDrop*(18.+22.*aR.z);
float fa=floor(aA0.a*255.+.5), fb=floor(aB0.a*255.+.5), w=mix(step(1.5,fa)*(1.-step(3.5,fa)),step(1.5,fb)*(1.-step(3.5,fb)),e), air=mix(mod(fa,2.),mod(fb,2.),e);
p.z+=w*sin(uTime*1.5+p.x*.55+p.y*.32)*.16; p.x+=air*sin(uTime*.22+p.y*.1)*1.1; p.y-=air*sin(uTime*.17)*.8;
float q=length(p.xy-uM.xy); p.z+=uM.z*exp(-q*q/15.)*(1.5+.5*sin(uTime*4.-q)); p.z+=uPop*exp(-pow(length(p.xy-21.)-uPop*0.-30.*(1.-uPop),2.)/18.)*2.2;
s*=1.-.26*fly; vec3 c=p+.5+(aC.xyz-.5)*s*1.004;
c.xy-=21.; float a=.785398+uYaw, x=c.x*cos(a)-c.y*sin(a), y=c.x*sin(a)+c.y*cos(a);
vec2 o=vec2(x, -y*.5+c.z*.8);
gl_Position=vec4((uView.xy+o*uView.z)/uRes*2.-1.,-(y*.866+c.z*.5)/120.,1.); gl_Position.y=gl_Position.y;
vec3 ca=aC.w<.5?aA0.rgb:aC.w<1.5?aA1.rgb:aA2.rgb, cb=aC.w<.5?aB0.rgb:aC.w<1.5?aB1.rgb:aB2.rgb; vC=mix(ca,cb,e);
}`
const FS = `#version 300 es
precision highp float; in vec3 vC; out vec4 o; uniform float uA; void main(){o=vec4(vC*uA,uA);}`
const rnd = (i) => { const x = Math.sin(i * 127.1 + 11.7) * 43758.5453; return x - Math.floor(x) }
class World {
constructor(cv, o) {
o = o || {}; this.cv = cv; const gl = this.gl = cv.getContext('webgl2', { alpha: true, antialias: true, premultipliedAlpha: true, preserveDrawingBuffer: !!o.keep, powerPreference: 'low-power' }); this.ok = !!gl; if (!gl) return
const sh = (k, s) => { const x = gl.createShader(k); gl.shaderSource(x, s); gl.compileShader(x); if (!gl.getShaderParameter(x, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(x)); return x }
const p = this.p = gl.createProgram(); gl.attachShader(p, sh(gl.VERTEX_SHADER, VS)); gl.attachShader(p, sh(gl.FRAGMENT_SHADER, FS)); gl.linkProgram(p); if (!gl.getProgramParameter(p, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(p))
this.u = {}; for (const n of ['uT', 'uTime', 'uArc', 'uUp', 'uYaw', 'uDrop', 'uView', 'uM', 'uRes', 'uPop', 'uA']) this.u[n] = gl.getUniformLocation(p, n)
const q = (f, l) => [0, 1, 2, 0, 2, 3].flatMap((i) => [...l[i], f]); const c = new Float32Array([...q(0, [[0, 0, 1], [1, 0, 1], [1, 1, 1], [0, 1, 1]]), ...q(1, [[0, 1, 1], [1, 1, 1], [1, 1, 0], [0, 1, 0]]), ...q(2, [[1, 0, 1], [1, 1, 1], [1, 1, 0], [1, 0, 0]])])
this.cube = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, this.cube); gl.bufferData(gl.ARRAY_BUFFER, c, gl.STATIC_DRAW); this.sc = {}; this.max = 0
}
static async read(url) { const r = await fetch(url); if (!r.ok) throw new Error(url); let b = await r.arrayBuffer(); if (new Uint8Array(b, 0, 2)[0] === 31) b = await new Response(new Blob([b]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer(); return new Uint8Array(b) }
async load(base, names) { const l = await Promise.all(names.map((n) => World.read(base + n + '.vox'))); names.forEach((n, i) => { this.sc[n] = { b: l[i], n: l[i][0] | l[i][1] << 8 } }); this.max = Math.max(this.max, ...names.map((n) => this.sc[n].n)); for (const n in this.sc) this.up(this.sc[n]); this.none() }
up(s) {
const gl = this.gl, M = this.max, f = new Float32Array(M * 4), c = new Uint8Array(M * 12), r = new Float32Array(M * 3), used = new Uint8Array(M); let H = 1; for (let i = 0; i < s.n; i++) H = Math.max(H, s.b[2 + i * 13 + 2])
const put = (at, i, k) => { const o = 2 + i * 13, x = s.b[o], y = s.b[o + 1], z = s.b[o + 2], g = s.b[o + 3]; f.set([x, y, z, k], at * 4); for (let j = 0; j < 3; j++) { c.set(s.b.subarray(o + 4 + j * 3, o + 7 + j * 3), at * 12 + j * 4); c[at * 12 + j * 4 + 3] = j ? 255 : g } r.set([(x - y + 42) / 84, z / H * .8 + rnd(i) * .2, rnd(i + 5)], at * 3) }
for (let i = 0; i < s.n; i++) { const at = Math.floor(i * M / s.n); used[at] = 1; put(at, i, 1) } let last = 0; for (let a = 0; a < M; a++) { if (used[a]) { last = Math.floor(a * s.n / M); continue } put(a, last, 0) }
const mk = (o, d) => { o = o || gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, o); gl.bufferData(gl.ARRAY_BUFFER, d, gl.STATIC_DRAW); return o }; s.pos = mk(s.pos, f); s.col = mk(s.col, c); s.rnd = mk(s.rnd, r); s.f = f
}
none() { const s = this.sc; for (const n in s) { const f = s[n].f.slice(); for (let i = 3; i < f.length; i += 4) f[i] = 0; const gl = this.gl; s[n].nil = s[n].nil || gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, s[n].nil); gl.bufferData(gl.ARRAY_BUFFER, f, gl.STATIC_DRAW) } }
size(w, h, d) { const W = Math.round(w * d), H = Math.round(h * d); if (this.cv.width !== W || this.cv.height !== H) { this.cv.width = W; this.cv.height = H } this.d = d; this.w = w; this.h = h }
draw(o) {
const gl = this.gl, B = this.sc[o.b], A = o.a ? this.sc[o.a] : B; if (!A || !B) return; const d = this.d, H = this.h, u = this.u; gl.viewport(0, 0, this.cv.width, this.cv.height); gl.clearColor(0, 0, 0, 0); gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT); if (o.alpha === 0) return
gl.enable(gl.DEPTH_TEST); gl.useProgram(this.p); const at = (i, b, n, t, s, p) => { gl.bindBuffer(gl.ARRAY_BUFFER, b); gl.enableVertexAttribArray(i); gl.vertexAttribPointer(i, n, t, t !== gl.FLOAT, s, p); gl.vertexAttribDivisor(i, i ? 1 : 0) }, F = gl.FLOAT, U = gl.UNSIGNED_BYTE
at(0, this.cube, 4, F, 0, 0); at(1, o.a ? A.pos : B.nil, 4, F, 0, 0); at(2, o.out ? B.nil : B.pos, 4, F, 0, 0); for (let j = 0; j < 3; j++) { at(3 + j, A.col, 4, U, 12, j * 4); at(6 + j, B.col, 4, U, 12, j * 4) } at(9, B.rnd, 3, F, 0, 0)
gl.uniform1f(u.uT, o.a || o.t < 1 ? o.t : 1); gl.uniform1f(u.uTime, o.time || 0); gl.uniform1f(u.uArc, o.a ? (o.arc == null ? 9 : o.arc) : 0); gl.uniform1f(u.uUp, o.a ? 0 : 1); gl.uniform1f(u.uDrop, o.a ? 0 : 1); gl.uniform1f(u.uYaw, o.yaw || 0); gl.uniform1f(u.uPop, o.pop || 0); gl.uniform1f(u.uA, o.alpha == null ? 1 : o.alpha)
gl.uniform4f(u.uView, o.x * d, (H - o.y) * d, o.k * d, 0); gl.uniform2f(u.uRes, this.cv.width, this.cv.height); const m = o.mouse || [0, 0, 0]; gl.uniform3f(u.uM, m[0], m[1], m[2]); gl.drawArraysInstanced(gl.TRIANGLES, 0, 18, this.max)
}
pick(px, py, o) { const a = .785398 + (o.yaw || 0), X = (px - o.x) / o.k, Y = -(o.y - py - 3 * o.k) / o.k * -1 * 2 * -1, y = -((o.y - py) / o.k - 3) * 2, c = Math.cos(a), s = Math.sin(a); return [X * c + y * s + 21, -X * s + y * c + 21] }
}
window.World = World
})()
