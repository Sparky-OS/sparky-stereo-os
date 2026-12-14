#!/usr/bin/env python3
# make-pages.py OUTDIR: the engine matrix's four-box pages (skill stereo-two-cameras, web3d-engines-in-the-browser.md):
# three.js, A-Frame, Babylon.js, PlayCanvas, X_ITE, X3DOM, each from its npm tarball under OUTDIR/../lib.
import math, os, sys
out = sys.argv[1]
SHELL = """<!DOCTYPE html><html><head><meta charset="utf-8"><title>{e} four boxes</title>
<style>body{{margin:12px;font:15px sans-serif;background:#f4f4f4;color:#222}}#cde{{display:inline-block;border:6px solid rgb(255,128,0)}}canvas{{display:block}}table{{border-collapse:collapse}}td{{border:1px solid #888;padding:2px 8px}}</style>
{head}</head><body><h2>{e}: four boxes at 2, 5, 12 and 30 m</h2><p>The page around the canvas must be identical in both eyes.</p>
<button>A button</button><table><tr><td>near</td><td>2 m</td></tr><tr><td>far</td><td>30 m</td></tr></table>
<div id="cde">{canvas}</div>
{body}</body></html>
"""
boxes = []
for i, d in enumerate([2, 5, 12, 30]):
    w = 0.08 * d; ndc = [-0.6, -0.2, 0.2, 0.6][i]; zc = d + w / 2
    boxes.append(dict(d=d, w=w, x=ndc * zc * math.tan(math.pi / 8) * (800 / 450), z=10 - zc,
                      c=[(1, 1, 0), (0, 1, 1), (1, 0, 1), (0, 1, 0)][i]))
js_boxes = "const BOXES=" + str([[b["w"], b["x"], b["z"], list(b["c"])] for b in boxes]) + ";"
pages = {}
pages["three"] = dict(head="", canvas='<canvas id="c" width="800" height="450"></canvas>', body="""<script type="module">
import * as T from "../lib/three-0.187.0/package/build/three.module.js";
""" + js_boxes + """
const r=new T.WebGLRenderer({canvas:document.getElementById("c"),antialias:false});r.setPixelRatio(1);r.setSize(800,450,false);
const s=new T.Scene();s.background=new T.Color(0x000000);const c=new T.PerspectiveCamera(45,800/450,0.1,1000);c.position.set(0,0,10);
for(const [w,x,z,col] of BOXES){const m=new T.Mesh(new T.BoxGeometry(w,w,w),new T.MeshBasicMaterial({color:new T.Color(...col)}));m.position.set(x,0,z);s.add(m);}
r.setAnimationLoop(()=>r.render(s,c));
</script>""")
# The same boxes with a drawn background and a screen-space overlay (row 1207 continuation 2): a cube background (three.js
# draws it with a box around the camera, depth test and writes off, z at the far plane) and a second scene, an
# orthographic camera's overlay drawn over the first without depth: white frames and pale blue squares at the canvas's
# corners, which must be identical in both eyes.
pages["three-bg"] = dict(head="", canvas='<canvas id="c" width="800" height="450"></canvas>', body="""<script type="module">
import * as T from "../lib/three-0.187.0/package/build/three.module.js";
""" + js_boxes + """
const r=new T.WebGLRenderer({canvas:document.getElementById("c"),antialias:false});r.setPixelRatio(1);r.setSize(800,450,false);r.autoClear=false;
const face=(k)=>{const cv=document.createElement("canvas");cv.width=cv.height=256;const g=cv.getContext("2d");
 const cols=["#28408c","#965a28","#6e6e6e","#8c1e1e","#3c3c78","#784628"];for(let y=0;y<16;y++)for(let x=0;x<16;x++){
 g.fillStyle=cols[(x+y+k+((x*7+y*3+k)%5))%6];g.fillRect(x*16,y*16,16,16);}return cv;};
const cube=new T.CubeTexture([0,1,2,3,4,5].map(face));cube.needsUpdate=true;
const s=new T.Scene();s.background=cube;const c=new T.PerspectiveCamera(45,800/450,0.1,1000);c.position.set(0,0,10);
for(const [w,x,z,col] of BOXES){const m=new T.Mesh(new T.BoxGeometry(w,w,w),new T.MeshBasicMaterial({color:new T.Color(...col)}));m.position.set(x,0,z);s.add(m);}
const hud=new T.Scene();const oc=new T.OrthographicCamera(-400,400,225,-225,-10,10);
const flat=(col)=>new T.MeshBasicMaterial({color:col,depthTest:false,depthWrite:false});
for(const [x,y] of [[-330,165],[330,165],[-330,-165],[330,-165]]){const f=new T.Mesh(new T.PlaneGeometry(90,70),flat(0xffffff));f.position.set(x,y,0);hud.add(f);
 const q=new T.Mesh(new T.PlaneGeometry(60,40),flat(0x78b4ff));q.position.set(x,y,1);hud.add(q);}
r.setAnimationLoop(()=>{r.clear();r.render(s,c);r.render(hud,oc);});
</script>""")
# The boxes drawn only on a change (no animation loop): the camera starts 30 m back, redraw() draws the same view again,
# jump(z) moves the camera in one frame and draws once; the rig captures what stays on screen after the jump.
pages["three-jump"] = dict(head="", canvas='<canvas id="c" width="800" height="450"></canvas>', body="""<script type="module">
import * as T from "../lib/three-0.187.0/package/build/three.module.js";
""" + js_boxes + """
const r=new T.WebGLRenderer({canvas:document.getElementById("c"),antialias:false});r.setPixelRatio(1);r.setSize(800,450,false);
const s=new T.Scene();s.background=new T.Color(0x000000);const c=new T.PerspectiveCamera(45,800/450,0.1,1000);c.position.set(0,0,30);
for(const [w,x,z,col] of BOXES){const m=new T.Mesh(new T.BoxGeometry(w,w,w),new T.MeshBasicMaterial({color:new T.Color(...col)}));m.position.set(x,0,z);s.add(m);}
window.draws=0;window.redraw=()=>{r.render(s,c);window.draws++;};
window.jump=(z)=>{c.position.set(0,0,z);c.updateMatrixWorld();window.redraw();};
window.redraw();
</script>""")
# Continuation 3: the same on-demand page with the handler such pages have for a change of their window (three.js's
# manual-rendering examples: the size set again, the camera's aspect, one draw). Its window gets the signal the browser
# gives a frame left on screen with an old fit; window.resizes counts the events it saw. three-jump above is the same page
# with the handler removed.
pages["three-jump-resize"] = dict(head="", canvas='<canvas id="c" width="800" height="450"></canvas>', body="""<script type="module">
import * as T from "../lib/three-0.187.0/package/build/three.module.js";
""" + js_boxes + """
const r=new T.WebGLRenderer({canvas:document.getElementById("c"),antialias:false});r.setPixelRatio(1);r.setSize(800,450,false);
const s=new T.Scene();s.background=new T.Color(0x000000);const c=new T.PerspectiveCamera(45,800/450,0.1,1000);c.position.set(0,0,30);
for(const [w,x,z,col] of BOXES){const m=new T.Mesh(new T.BoxGeometry(w,w,w),new T.MeshBasicMaterial({color:new T.Color(...col)}));m.position.set(x,0,z);s.add(m);}
window.draws=0;window.resizes=0;window.redraw=()=>{r.render(s,c);window.draws++;};
window.jump=(z)=>{c.position.set(0,0,z);c.updateMatrixWorld();window.redraw();};
window.addEventListener("resize",()=>{window.resizes++;r.setSize(800,450,false);c.aspect=800/450;c.updateProjectionMatrix();window.redraw();});
window.redraw();
</script>""")
# The boxes on a canvas made without a depth buffer: the route recognises the camera but has no depth to fit to, and the
# 3D Canvas menu says so (row 1207: the menu's flat line seen in two languages).
pages["three-nodepth"] = dict(head="", canvas='<canvas id="c" width="800" height="450"></canvas>', body="""<script type="module">
import * as T from "../lib/three-0.187.0/package/build/three.module.js";
""" + js_boxes + """
const r=new T.WebGLRenderer({canvas:document.getElementById("c"),antialias:false,depth:false});r.setPixelRatio(1);r.setSize(800,450,false);
const s=new T.Scene();s.background=new T.Color(0x000000);const c=new T.PerspectiveCamera(45,800/450,0.1,1000);c.position.set(0,0,10);
for(const [w,x,z,col] of BOXES){const m=new T.Mesh(new T.BoxGeometry(w,w,w),new T.MeshBasicMaterial({color:new T.Color(...col)}));m.position.set(x,0,z);s.add(m);}
r.setAnimationLoop(()=>r.render(s,c));
</script>""")
pages["aframe"] = dict(head='<script src="../lib/aframe-1.8.0/package/dist/aframe-v1.8.0.min.js"></script>',
    canvas='<a-scene embedded style="width:800px;height:450px" renderer="antialias:false" vr-mode-ui="enabled:false" background="color:black"><a-entity camera="fov:45;active:true" position="0 0 10" look-controls="enabled:false" wasd-controls="enabled:false"></a-entity>'
    + "".join('<a-box width="%f" height="%f" depth="%f" position="%f 0 %f" material="shader:flat;color:rgb(%d,%d,%d)"></a-box>' % (b["w"], b["w"], b["w"], b["x"], b["z"], *[int(v * 255) for v in b["c"]]) for b in boxes)
    + '</a-scene>', body="")
pages["babylon"] = dict(head='<script src="../lib/babylonjs-9.35.0/package/babylon.js"></script>', canvas='<canvas id="c" width="800" height="450"></canvas>', body="""<script>
""" + js_boxes + """
const cv=document.getElementById("c");const en=new BABYLON.Engine(cv,false,{},false);en.setHardwareScalingLevel(1);
const s=new BABYLON.Scene(en);s.clearColor=new BABYLON.Color4(0,0,0,1);s.useRightHandedSystem=true;
const c=new BABYLON.FreeCamera("c",new BABYLON.Vector3(0,0,10),s);c.setTarget(new BABYLON.Vector3(0,0,0));c.fov=Math.PI/4;c.fovMode=BABYLON.Camera.FOVMODE_VERTICAL_FIXED;
for(const [w,x,z,col] of BOXES){const m=BABYLON.MeshBuilder.CreateBox("b",{size:w},s);m.position.set(x,0,z);const mat=new BABYLON.StandardMaterial("m",s);mat.disableLighting=true;mat.emissiveColor=new BABYLON.Color3(...col);m.material=mat;}
en.runRenderLoop(()=>s.render());
</script>""")
pages["playcanvas"] = dict(head='<script src="../lib/playcanvas-2.23.3/package/build/playcanvas.min.js"></script>', canvas='<canvas id="c" width="800" height="450"></canvas>', body="""<script>
""" + js_boxes + """
const cv=document.getElementById("c");const app=new pc.Application(cv,{graphicsDeviceOptions:{antialias:false}});
app.setCanvasFillMode(pc.FILLMODE_NONE);app.setCanvasResolution(pc.RESOLUTION_FIXED,800,450);
const cam=new pc.Entity();cam.addComponent("camera",{clearColor:new pc.Color(0,0,0),fov:45});cam.setPosition(0,0,10);app.root.addChild(cam);
for(const [w,x,z,col] of BOXES){const e=new pc.Entity();const m=new pc.StandardMaterial();m.useLighting=false;m.diffuse=new pc.Color(0,0,0);m.emissive=new pc.Color(...col);m.update();e.addComponent("render",{type:"box",material:m});e.setLocalScale(w,w,w);e.setPosition(x,0,z);app.root.addChild(e);}
app.start();
</script>""")
shapes = "".join('<Transform translation="%f 0 %f"><Shape><Appearance><Material diffuseColor="0 0 0" emissiveColor="%g %g %g"></Material></Appearance><Box size="%f %f %f"></Box></Shape></Transform>' % (b["x"], b["z"], *b["c"], b["w"], b["w"], b["w"]) for b in boxes)
scene = '<Scene><Background skyColor="0 0 0"></Background><NavigationInfo type=\'"NONE"\' headlight="false"></NavigationInfo><Viewpoint position="0 0 10" fieldOfView="0.7854"></Viewpoint>' + shapes + '</Scene>'
pages["x_ite"] = dict(head='<script src="../lib/x_ite-16.7.1/package/dist/x_ite.min.js"></script>', canvas='<x3d-canvas style="width:800px;height:450px" contextMenu="false" antialiased="false"><X3D>' + scene + '</X3D></x3d-canvas>', body="")
pages["x3dom"] = dict(head='<link rel="stylesheet" href="../lib/x3dom-1.8.3/package/x3dom.css"><script src="../lib/x3dom-1.8.3/package/x3dom.js"></script>', canvas='<x3d width="800px" height="450px" showStat="false" showLog="false">' + scene + '</x3d>', body="")
os.makedirs(out, exist_ok=True)
for name, p in pages.items():
    open(os.path.join(out, name + ".html"), "w").write(SHELL.format(e=name, **p))
print(" ".join(sorted(pages)))
