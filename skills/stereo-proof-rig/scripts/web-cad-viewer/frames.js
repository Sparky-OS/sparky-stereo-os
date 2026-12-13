// frames.js: put into the page's own world by a <script> element, it counts the animation frames in which the page drew
// with WebGL 1 or 2 (any draw call since the frame before) and the times of the pointer's presses and releases, so the frames a
// page draws per second during a held turn can be read for any browser build. Results in
// document.documentElement.dataset.frames (the DOM is shared by the page's world and the test's). Row 1207.
(function () {
  let drew = false;
  for (const P of [WebGL2RenderingContext.prototype, WebGLRenderingContext.prototype]) {
    for (const f of ["drawElements", "drawArrays", "drawElementsInstanced", "drawArraysInstanced", "drawRangeElements"]) {
      const o = P[f]; if (o) P[f] = function (...a) { drew = true; return o.apply(this, a); };
    }
  }
  const rec = { frames: [], downs: [], ups: [] };
  const tick = (t) => { if (drew) { rec.frames.push(Math.round(t)); drew = false; } requestAnimationFrame(tick); };
  requestAnimationFrame(tick);
  document.addEventListener("pointerdown", (e) => rec.downs.push([Math.round(performance.now()), e.button]), true);
  document.addEventListener("pointerup", (e) => rec.ups.push([Math.round(performance.now()), e.button]), true);
  setInterval(() => { rec.frames = rec.frames.slice(-3000); document.documentElement.dataset.frames = JSON.stringify(rec); }, 300);
})();
