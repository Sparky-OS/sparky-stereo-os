// recorder.js: put into the page's own world by a <script> element (the page's CSP allows inline scripts), it counts the
// 4x4 matrices the page hands WebGL (uniformMatrix4fv) and the uniform-buffer uploads that hold one, by kind: a
// perspective projection (last row 0,0,+-1,0), an affine matrix (last row 0,0,0,1), other. Results in
// document.documentElement.dataset.rec (the DOM is shared by the page's world and the test's). Row 1207.
(function () {
  const P = WebGL2RenderingContext.prototype;
  const names = new WeakMap();
  const rec = { m4: {}, ex: {}, uboUploads: 0, uboPersp: 0, uboAffine: 0, uboEx: null, draws: 0, t0: Date.now() };
  const kind = a => (Math.abs(Math.abs(a[11]) - 1) < 1e-4 && Math.abs(a[15]) < 1e-6) ? "persp"
                 : (Math.abs(a[3]) < 1e-6 && Math.abs(a[7]) < 1e-6 && Math.abs(a[11]) < 1e-6 && Math.abs(a[15] - 1) < 1e-6) ? "affine" : "other";
  const gul = P.getUniformLocation;
  P.getUniformLocation = function (p, n) { const l = gul.call(this, p, n); if (l) names.set(l, n); return l; };
  const um = P.uniformMatrix4fv;
  P.uniformMatrix4fv = function (l, t, v, ...rest) {
    try { const a = Array.from(v).slice(0, 16); const k = (names.get(l) || "?") + "|" + kind(a);
      rec.m4[k] = (rec.m4[k] || 0) + 1; if (!rec.ex[k]) rec.ex[k] = a.map(x => +x.toFixed(5)); } catch (e) {}
    return um.call(this, l, t, v, ...rest);
  };
  const bsd = P.bufferSubData;
  P.bufferSubData = function (target, off, data, ...rest) {
    try { if (target === this.UNIFORM_BUFFER && data && data.buffer) {
        rec.uboUploads++;
        const f = new Float32Array(data.buffer, data.byteOffset, Math.floor(data.byteLength / 4));
        for (let i = 0; i + 16 <= f.length; i += 4) { const a = f.subarray(i, i + 16); const k = kind(a);
          if (k === "persp") { rec.uboPersp++; if (!rec.uboEx) rec.uboEx = Array.from(a).map(x => +x.toFixed(5)); break; } } } } catch (e) {}
    return bsd.call(this, target, off, data, ...rest);
  };
  for (const f of ["drawElements", "drawArrays", "drawElementsInstanced", "drawArraysInstanced", "drawRangeElements"]) {
    const o = P[f]; if (o) P[f] = function (...a) { rec.draws++; return o.apply(this, a); };
  }
  setInterval(() => { document.documentElement.dataset.rec = JSON.stringify(rec); }, 400);
})();
