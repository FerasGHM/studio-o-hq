// Draws what tests/story/shots.luau kept: one .png beside each .json.
import fs from "node:fs"
import path from "node:path"
import { createRequire } from "node:module"
const { chromium } = createRequire(import.meta.url)("playwright")
const folder = process.argv[2], build = path.join(process.env.THREE, "build")
const page = `<body style="margin:0;background:#000"><script type="importmap">{"imports":{"three":"http://t/three.module.js"}}</script><script type="module">
import * as T from "three"
const wedge = new T.BufferGeometry()
wedge.setAttribute("position", new T.BufferAttribute(new Float32Array([[-1,-1,-1],[1,-1,-1],[1,-1,1],[-1,-1,1],[-1,1,1],[1,1,1]].flat().map(v => v / 2)), 3))
wedge.setIndex([0,1,2,0,2,3, 3,2,5,3,5,4, 0,4,5,0,5,1, 0,3,4, 1,5,2])
const geo = { Block: new T.BoxGeometry(1,1,1), Ball: new T.SphereGeometry(.5,20,12), Cylinder: new T.CylinderGeometry(.5,.5,1,24).rotateZ(Math.PI/2), Wedge: wedge.toNonIndexed() }
geo.Wedge.computeVertexNormals()
const G = { Grass: 0x688e48, Stone: 0xb0a490, Sand: 0xccb280, Wood: 0xac7e54, Pool: 0x1868a0 }
const g = new T.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true })
window.show = (d) => {
  document.body.replaceChildren(g.domElement)
  g.setSize(d.wide, d.high)
  const s = new T.Scene(); s.background = new T.Color(0x9fb6cc)
  s.add(new T.HemisphereLight(0xffffff, 0x8a7a6a, 1.6)); const sun = new T.DirectionalLight(0xfff0dd, 2.2); sun.position.set(60, 120, 40); s.add(sun)
  const put = (geom, color, clear, neon, c, size) => { const m = new T.Mesh(geom, new (neon ? T.MeshBasicMaterial : T.MeshLambertMaterial)({ color, transparent: clear > 0, opacity: 1 - clear, depthWrite: clear < .3, side: T.DoubleSide })); m.matrixAutoUpdate = false
    m.matrix.set(c[3],c[4],c[5],c[0], c[6],c[7],c[8],c[1], c[9],c[10],c[11],c[2], 0,0,0,1).scale(new T.Vector3(...size)); s.add(m) }
  for (const p of d.parts) put(geo[p.shape] || geo.Block, new T.Color().setRGB(...p.color, T.SRGBColorSpace), p.clear, p.neon, p.cf, p.size)
  if (d.ground) d.ground.forEach((k, i) => put(geo.Block, new T.Color(G[k]), 0, false, [(i % 30 + .5 - 15) * 4, -.5, (Math.floor(i / 30) + .5 - 15) * 4, 1,0,0, 0,1,0, 0,0,1], [4, 1, 4]))
  const c = new T.PerspectiveCamera(61, d.wide / d.high, .3, 5000), k = d.camera
  c.matrixAutoUpdate = false
  c.matrix.set(k[3],k[4],k[5],k[0], k[6],k[7],k[8],k[1], k[9],k[10],k[11],k[2], 0,0,0,1); c.updateMatrixWorld(true)
  g.render(s, c)
  const f = document.createElement("iframe")
  f.style.cssText = "position:absolute;left:0;top:0;border:0;width:" + d.wide + "px;height:" + d.high + "px"
  f.srcdoc = d.html.replace("background:linear-gradient(#a9cbe6 0 45%,#7f9a5e 45%)", "background:transparent")
  document.body.append(f)
  return new Promise((done) => { f.onload = () => done() })
}
document.title = "ready"
</script>`
const b = await chromium.launch({ args: ["--use-gl=swiftshader", "--enable-unsafe-swiftshader"] })
const p = await b.newPage()
await p.route("http://t/**", (q) => {
  const f = path.basename(new URL(q.request().url()).pathname)
  return f == "page" ? q.fulfill({ contentType: "text/html", body: page }) : q.fulfill({ contentType: "text/javascript", body: fs.readFileSync(path.join(build, f)) })
})
p.on("pageerror", (e) => { console.log(String(e)); process.exit(1) })
await p.goto("http://t/page")
await p.waitForFunction(() => document.title == "ready")
for (const f of fs.readdirSync(folder).filter((f) => f.endsWith(".json"))) {
  const d = JSON.parse(fs.readFileSync(path.join(folder, f), "utf8"))
  await p.setViewportSize({ width: d.wide, height: d.high })
  await p.evaluate((d) => window.show(d), d)
  await p.screenshot({ path: path.join(folder, f.replace(".json", ".png")) })
}
await b.close()
