// A picture of a chapter's map without Roblox Studio: shapes and colours only, no materials.
//   lune run tests/story/draw.luau Fire1
//   THREE=/tmp/three/node_modules/three node tests/story/look.mjs Fire1 out.png [ex,ey,ez tx,ty,tz]
// three.js is not part of the repo: npm i three in any folder outside it, and point THREE there.
// Without a camera it draws four views: from above, two corners, and a player's view at the start.
import fs from "node:fs"
import path from "node:path"
import { createRequire } from "node:module"
const { chromium } = createRequire(import.meta.url)("playwright")
const [id, out, eye, to] = process.argv.slice(2)
const data = fs.readFileSync(`build/places/${id}.json`, "utf8")
const build = path.join(process.env.THREE, "build")
const page = `<body style="margin:0;background:#000"><script type="importmap">{"imports":{"three":"http://t/three.module.js"}}</script><script type="module">
import * as T from "three"
const d = ${data}, W = 960, H = 540
const s = new T.Scene(); s.background = new T.Color(0x9fb6cc)
s.add(new T.HemisphereLight(0xffffff, 0x8a7a6a, 1.6)); const sun = new T.DirectionalLight(0xfff0dd, 2.2); sun.position.set(60, 120, 40); s.add(sun)
const wedge = new T.BufferGeometry() // slopes up toward +z, as in Roblox
wedge.setAttribute("position", new T.BufferAttribute(new Float32Array([[-1,-1,-1],[1,-1,-1],[1,-1,1],[-1,-1,1],[-1,1,1],[1,1,1]].flat().map(v => v / 2)), 3))
wedge.setIndex([0,1,2,0,2,3, 3,2,5,3,5,4, 0,4,5,0,5,1, 0,3,4, 1,5,2])
const geo = { Block: new T.BoxGeometry(1,1,1), Ball: new T.SphereGeometry(.5,20,12), Cylinder: new T.CylinderGeometry(.5,.5,1,20).rotateZ(Math.PI/2), Wedge: wedge.toNonIndexed() }
geo.Wedge.computeVertexNormals()
const box = new T.Box3()
for (const p of d.parts) {
  const m = new T.Mesh(geo[p.shape] || geo.Block, new (p.neon ? T.MeshBasicMaterial : T.MeshLambertMaterial)({ color: new T.Color().setRGB(...p.color, T.SRGBColorSpace), transparent: p.clear > 0, opacity: 1 - p.clear, side: T.DoubleSide }))
  const c = p.cf; m.matrixAutoUpdate = false
  m.matrix.set(c[3],c[4],c[5],c[0], c[6],c[7],c[8],c[1], c[9],c[10],c[11],c[2], 0,0,0,1).scale(new T.Vector3(...p.size))
  s.add(m); box.expandByPoint(new T.Vector3(c[0],c[1],c[2]))
}
const G = { Grass: 0x688e48, Stone: 0xb0a490, Sand: 0xccb280, Wood: 0xac7e54, Pool: 0x1868a0 }
if (d.ground) d.ground.forEach((g, i) => { const m = new T.Mesh(geo.Block, new T.MeshLambertMaterial({ color: G[g] })); m.scale.set(4, 1, 4); m.position.set((i % 30 + .5 - 15) * 4, -.5, (Math.floor(i / 30) + .5 - 15) * 4); s.add(m); box.expandByPoint(m.position) })
const spots = Array.isArray(d.spots) ? d.spots : []
const start = spots.find(p => p.name == "start") || { x: 0, y: 0, z: 20 }
for (const p of spots) { const m = new T.Mesh(new T.CapsuleGeometry(1, 3), new T.MeshBasicMaterial({ color: p.name == "start" ? 0x00ff66 : 0xff00ff })); m.position.set(p.x, p.y + 2.5, p.z); s.add(m) }
const mid = box.getCenter(new T.Vector3()), r = box.getSize(new T.Vector3()).length() * .5
const views = ${eye ? JSON.stringify([[eye.split(",").map(Number), to.split(",").map(Number)]]) : "null"} || [[[mid.x, mid.y + r * 1.7, mid.z + 1], mid.toArray()], [[mid.x + r * .8, mid.y + r * .7, mid.z + r * .8], mid.toArray()], [[mid.x - r * .8, mid.y + r * .5, mid.z - r * .8], mid.toArray()], [[start.x, start.y + 9, start.z + 16], [start.x, start.y + 3, start.z - 20]]]
for (const [e, t] of views) { const g = new T.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true }); g.setSize(W, H); g.domElement.style.float = "left"; document.body.append(g.domElement); const c = new T.PerspectiveCamera(65, W / H, .5, 4000); c.position.set(...e); c.lookAt(...t); g.render(s, c) }
document.title = "done"
</script>`
const b = await chromium.launch({ args: ["--use-gl=swiftshader", "--enable-unsafe-swiftshader"] })
const p = await b.newPage({ viewport: { width: eye ? 960 : 1920, height: eye ? 540 : 1080 } })
await p.route("http://t/**", (q) => {
  const f = path.basename(new URL(q.request().url()).pathname)
  return f == "page" ? q.fulfill({ contentType: "text/html", body: page }) : q.fulfill({ contentType: "text/javascript", body: fs.readFileSync(path.join(build, f)) })
})
p.on("pageerror", (e) => { console.log(String(e)); process.exit(1) })
await p.goto("http://t/page")
await p.waitForFunction(() => document.title == "done", null, { timeout: 60000 })
await p.screenshot({ path: out })
await b.close()
