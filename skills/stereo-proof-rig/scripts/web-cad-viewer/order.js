// order.js: put into the page's own world by a <script> element, it records the order of one frame's WebGL work after
// window.__orderArm is set: framebuffer bindings, clears (with their mask), depth test and depth mask changes, the
// 4x4 projection-like matrices (name and m0, m10, m14) and runs of draws, until the next animation frame. The result is
// in document.documentElement.dataset.order (the DOM is shared by the page's world and the test's). Row 1207.
(function () {
  const P = WebGL2RenderingContext.prototype;
  const names = new WeakMap(); const fbIds = new WeakMap(); let nextFb = 1;
  const progIds = new WeakMap(); let nextProg = 1; let prog = 0; let depthTest = 0; const progNames = {};
  let rec = null, drawRun = null;
  const push = (e) => { if (!rec) return; if (drawRun) { rec.push(drawRun); drawRun = null; } rec.push(e); };
  const id = (fb) => fb ? (fbIds.get(fb) || (fbIds.set(fb, nextFb++), fbIds.get(fb))) : 0;
  const gul = P.getUniformLocation;
  P.getUniformLocation = function (p, n) { const l = gul.call(this, p, n); if (l) { names.set(l, n);
    const i = progIds.get(p) || (progIds.set(p, nextProg++), progIds.get(p)); (progNames[i] = progNames[i] || []).includes(n) || progNames[i].push(n); } return l; };
  const wrap = (f, fn) => { const o = P[f]; if (o) P[f] = function (...a) { try { fn.apply(this, a); } catch (e) {} return o.apply(this, a); }; };
  wrap("bindFramebuffer", function (t, fb) { if (t !== this.READ_FRAMEBUFFER) push(["fb", id(fb)]); });
  wrap("clear", function (m) { push(["clear", (m & this.COLOR_BUFFER_BIT ? "C" : "") + (m & this.DEPTH_BUFFER_BIT ? "D" : "") + (m & this.STENCIL_BUFFER_BIT ? "S" : "")]); });
  wrap("enable", function (c) { if (c === this.DEPTH_TEST) { depthTest = 1; push(["depthtest", 1]); } });
  wrap("disable", function (c) { if (c === this.DEPTH_TEST) { depthTest = 0; push(["depthtest", 0]); } });
  wrap("useProgram", function (p) { prog = p ? (progIds.get(p) || (progIds.set(p, nextProg++), progIds.get(p))) : 0; });
  wrap("depthMask", function (m) { push(["depthmask", m ? 1 : 0]); });
  wrap("uniformMatrix4fv", function (l, t, v) { const n = names.get(l) || "?"; if (/proj|PMatrix/i.test(n)) { const a = Array.from(v).slice(0, 16); push(["mat", n, +a[0].toFixed(4), +a[10].toFixed(4), +a[14].toFixed(4), +a[15].toFixed(1)]); } });
  for (const f of ["drawElements", "drawArrays", "drawElementsInstanced", "drawArraysInstanced", "drawRangeElements"]) {
    wrap(f, function (mode, a1, a2) { if (!rec) return;
      const key = "p" + prog + (depthTest ? "" : " nodepth");
      if (!drawRun || drawRun[2] !== key) { if (drawRun) rec.push(drawRun); drawRun = ["draws", 0, key, mode, f === "drawArrays" ? a2 : a1]; }
      drawRun[1]++; });
  }
  const tick = () => {
    if (rec && rec.length) { if (drawRun) { rec.push(drawRun); drawRun = null; } document.documentElement.dataset.order = JSON.stringify({seq: rec.slice(0, 4000), programs: progNames}); rec = null; }
    if (document.documentElement.dataset.orderArm === "1") { document.documentElement.dataset.orderArm = "0"; rec = []; }
    requestAnimationFrame(tick);
  };
  requestAnimationFrame(tick);
})();
