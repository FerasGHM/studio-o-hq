// Draws a sheet written by tests/shop/stand.luau:
//   THREE=<folder with npm three>/node_modules/three node tests/shop/look.mjs sheet.json sheet.png
// Shapes, colours, light and rough particles; Roblox's materials and textures look different in the game.
import fs from "node:fs"
import path from "node:path"
import { createRequire } from "node:module"
const { chromium } = createRequire(import.meta.url)("playwright")
const [file, out] = process.argv.slice(2)
const sheet = JSON.parse(fs.readFileSync(file, "utf8")), build = path.join(process.env.THREE, "build")
const page = `<body style="margin:0;background:#1a1722;font:600 15px sans-serif;color:#fff"><div id="all" style="display:grid;grid-template-columns:repeat(${sheet.across},${sheet.wide}px)"></div>
<script type="importmap">{"imports":{"three":"http://t/three.module.js"}}</script><script type="module">
import * as T from "three"
const S = ${JSON.stringify(sheet)}
const wedge = new T.BufferGeometry()
wedge.setAttribute("position", new T.BufferAttribute(new Float32Array([[-1,-1,-1],[1,-1,-1],[1,-1,1],[-1,-1,1],[-1,1,1],[1,1,1]].flat().map(v => v / 2)), 3))
wedge.setIndex([0,1,2,0,2,3, 3,2,5,3,5,4, 0,4,5,0,5,1, 0,3,4, 1,5,2])
const geo = { Block: new T.BoxGeometry(1,1,1), Ball: new T.SphereGeometry(.5,20,12), Cylinder: new T.CylinderGeometry(.5,.5,1,20).rotateZ(Math.PI/2), Wedge: wedge.toNonIndexed() }
geo.Wedge.computeVertexNormals()
const paint = (f) => { const c = document.createElement("canvas"); c.width = c.height = 64; const x = c.getContext("2d"); f(x); return new T.CanvasTexture(c) }
const soft = (a, b) => paint((x) => { const g = x.createRadialGradient(32, 32, a, 32, 32, b); g.addColorStop(0, "#fff"); g.addColorStop(.5, "rgba(255,255,255,.45)"); g.addColorStop(1, "rgba(255,255,255,0)"); x.fillStyle = g; x.fillRect(0, 0, 64, 64) })
const blobs = paint((x) => { for (let i = 0; i < 14; i++) { const a = i * 2.4, r = 4 + i * 1.1, g = x.createRadialGradient(32 + Math.cos(a) * r, 32 + Math.sin(a) * r, 0, 32 + Math.cos(a) * r, 32 + Math.sin(a) * r, 13); g.addColorStop(0, "rgba(255,255,255,.5)"); g.addColorStop(1, "rgba(255,255,255,0)"); x.fillStyle = g; x.fillRect(0, 0, 64, 64) } })
const tex = { SquareParticle: paint((x) => { x.fillStyle = "#fff"; x.fillRect(2, 2, 60, 60) }), smoke_main: blobs, fire_main: blobs, explosion01_core_main: blobs, explosion01_implosion_main: soft(0, 32),
  explosion01_shockwave_main: paint((x) => { x.strokeStyle = "#fff"; x.lineWidth = 5; x.beginPath(); x.arc(32, 32, 27, 0, 7); x.stroke() }), sparkles_main: paint((x) => { x.fillStyle = "#fff"; x.beginPath(); for (let i = 0; i < 8; i++) { const a = i * Math.PI / 4, r = i % 2 ? 5 : 31; x.lineTo(32 + Math.cos(a) * r, 32 + Math.sin(a) * r) } x.fill() }) }
const g = new T.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true }); g.setSize(S.wide, S.high)
const V = (a) => new T.Vector3(...a)
for (const [name, d] of S.list) {
  const s = new T.Scene(); s.background = new T.Color(S.back || 0x8fa3b4)
  s.add(new T.HemisphereLight(0xffffff, 0x8a7a6a, 1.5)); const sun = new T.DirectionalLight(0xfff0dd, 2); sun.position.set(-30, 90, -60); s.add(sun)
  const floor = new T.Mesh(new T.PlaneGeometry(400, 400).rotateX(-Math.PI / 2), new T.MeshLambertMaterial({ color: 0x7d8a72 })); s.add(floor)
  const c = new T.PerspectiveCamera(50, S.wide / S.high, .1, 900); c.position.copy(V(d.eye)); c.lookAt(V(d.to)); c.updateMatrixWorld()
  for (const p of [].concat(d.parts).filter((x) => x.cf)) {
    const m = new T.Mesh(geo[p.shape] || geo.Block, new (p.neon ? T.MeshBasicMaterial : T.MeshLambertMaterial)({ color: new T.Color().setRGB(...p.color, T.SRGBColorSpace), transparent: p.clear > 0, opacity: 1 - p.clear, side: T.DoubleSide }))
    const k = p.cf; m.matrixAutoUpdate = false; m.matrix.set(k[3],k[4],k[5],k[0], k[6],k[7],k[8],k[1], k[9],k[10],k[11],k[2], 0,0,0,1).scale(V(p.size)); s.add(m)
  }
  for (const p of [].concat(d.dots).filter((x) => x.at)) {
    if (p.clear >= .99 || p.size <= .01) continue
    const col = new T.Color().setRGB(...p.color, T.SRGBColorSpace).multiplyScalar(Math.min(1.6, Math.max(1, p.bright * .7)))
    const mat = new T.MeshBasicMaterial({ map: tex[p.tex] || tex.explosion01_implosion_main, color: col, transparent: true, opacity: 1 - p.clear, depthWrite: false, side: T.DoubleSide, blending: p.glow > .7 ? T.AdditiveBlending : T.NormalBlending })
    const m = new T.Mesh(new T.PlaneGeometry(1, 1), mat); m.position.copy(V(p.at))
    const q = Math.pow(2, p.squash || 0), sx = p.size * 2 / Math.max(1, 1), long = p.squash > 0 ? 1 + p.squash : 1, thin = p.squash > 0 ? 1 / (1 + p.squash) : p.squash < 0 ? 1 : 1
    if (p.flat) { m.lookAt(V(p.at).add(V(p.way).lengthSq() > 1e-9 ? V(p.way) : new T.Vector3(0, 1, 0))); m.scale.set(p.size, p.size, 1) }
    else if (p.along) { const up = V(p.along).normalize(), look = V(d.eye).sub(m.position).normalize(), side = up.clone().cross(look).normalize(); m.matrixAutoUpdate = false; m.matrix.makeBasis(side.multiplyScalar(p.size * thin), up.multiplyScalar(p.size * long), look).setPosition(m.position) }
    else { m.quaternion.copy(c.quaternion); m.rotateZ(p.turn); m.scale.set(p.size * thin, p.size * long, 1) }
    s.add(m)
  }
  for (const b of [].concat(d.bands).filter((x) => x.rows)) {
    const pos = [], col = [], idx = []
    b.rows.forEach((r, i) => { for (const k of ["a", "b"]) { pos.push(...r[k]); const c = new T.Color().setRGB(...r.color, T.SRGBColorSpace); col.push(c.r, c.g, c.b, 1 - r.clear) } if (i) { const n = i * 2; idx.push(n - 2, n - 1, n, n - 1, n + 1, n) } })
    const q = new T.BufferGeometry(); q.setAttribute("position", new T.Float32BufferAttribute(pos, 3)); q.setAttribute("color", new T.Float32BufferAttribute(col, 4)); q.setIndex(idx)
    s.add(new T.Mesh(q, new T.MeshBasicMaterial({ vertexColors: true, transparent: true, side: T.DoubleSide, depthWrite: false, blending: b.glow > .6 ? T.AdditiveBlending : T.NormalBlending })))
  }
  g.render(s, c)
  const box = document.createElement("div"); box.style.cssText = "position:relative;width:" + S.wide + "px;height:" + S.high + "px"
  const i = new Image(); i.src = g.domElement.toDataURL("image/jpeg", .92); await i.decode(); box.append(i)
  const t = document.createElement("div"); t.textContent = name; t.style.cssText = "position:absolute;left:8px;top:6px;text-shadow:0 1px 3px #000"; box.append(t)
  document.getElementById("all").append(box)
}
document.title = "done"
</script>`
const b = await chromium.launch({ args: ["--use-gl=swiftshader", "--enable-unsafe-swiftshader"] })
const p = await b.newPage({ viewport: { width: sheet.across * sheet.wide, height: Math.ceil(sheet.list.length / sheet.across) * sheet.high } })
await p.route("http://t/**", (q) => {
  const f = path.basename(new URL(q.request().url()).pathname)
  return f == "page" ? q.fulfill({ contentType: "text/html", body: page }) : q.fulfill({ contentType: "text/javascript", body: fs.readFileSync(path.join(build, f)) })
})
p.on("pageerror", (e) => { console.log(String(e)); process.exit(1) })
await p.goto("http://t/page")
await p.waitForFunction(() => document.title == "done", null, { timeout: 90000 })
await p.screenshot({ path: out })
await b.close()
