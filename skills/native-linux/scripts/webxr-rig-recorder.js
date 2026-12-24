// The rig's recorder, put into a page by the rig's driver as a <script> element (not a change of the
// page's own files; Marionette's sandbox cannot reach the page's objects, see the skill's wrappedJSObject trap): it wraps
// XRFrame.prototype.getViewerPose to keep the pose and the views the page was given (projection, view matrix,
// transform, viewport, canvas), every distinct pair of views with its frame number, and the events the page received, read at
// the window in the bubbling phase, so after the page's own listeners (defaultPrevented is the page's), and before the
// browser's system group. It adds no gamepad listener: one would count as the page reading gamepads.
(() => {
  if (window.__rigSnap) return;
  const rig = { frames: 0, first: null, last: null, hist: [], events: [], moves: 0, scrollY: [] };
  const vec = (p) => [p.x, p.y, p.z, p.w];
  const arr = (m) => Array.from(m);
  const orig = XRFrame.prototype.getViewerPose;
  XRFrame.prototype.getViewerPose = function (space) {
    const pose = orig.call(this, space);
    rig.frames++;
    // The page's clock at each frame and the viewer's z (gaps between frames, against the gamepad's steps).
    rig.ft = rig.ft || [];
    rig.ft.push([Math.round(performance.now()), pose ? Math.round(pose.transform.position.z * 1000) / 1000 : null]);
    if (rig.ft.length > 600) rig.ft.shift();
    if (pose) {
      const layer = this.session.renderState.baseLayer;
      const canvas = document.querySelector('canvas');
      const r = canvas && canvas.getBoundingClientRect ? canvas.getBoundingClientRect() : null;
      const rec = {
        frame: rig.frames, t: performance.now(),
        position: vec(pose.transform.position), orientation: vec(pose.transform.orientation),
        views: pose.views.map((v) => {
          const vp = layer ? layer.getViewport(v) : null;
          return { eye: v.eye, P: arr(v.projectionMatrix), V: arr(v.transform.inverse.matrix), T: arr(v.transform.matrix),
                   vp: vp ? [vp.x, vp.y, vp.width, vp.height] : null };
        }),
        fb: layer ? [layer.framebufferWidth, layer.framebufferHeight] : null,
        canvas: canvas ? { attr: [canvas.width, canvas.height], rect: r ? [r.x, r.y, r.width, r.height] : null } : null,
        dpr: devicePixelRatio, inner: [innerWidth, innerHeight], screen: [window.mozInnerScreenX, window.mozInnerScreenY],
        features: this.session.enabledFeatures ? Array.from(this.session.enabledFeatures) : null,
        ivfov: this.session.renderState.inlineVerticalFieldOfView,
      };
      if (!rig.first) rig.first = rec;
      rig.last = rec;
      const key = rec.views.map((v) => v.P[8].toFixed(6) + '/' + v.V[12].toFixed(6) + '/' + v.P[0].toFixed(6)).join(' ');
      if (!rig.hist.length || rig.hist[rig.hist.length - 1][1] != key) {
        rig.hist.push([rig.frames, key]);
        if (rig.hist.length > 60) rig.hist.shift();
      }
    }
    return pose;
  };
  const name = (t) => !t ? null : (t.id ? '#' + t.id : (t.nodeName || String(t)));
  // keypress (a canceled keydown dispatches none, UI Events), each wheel's deltaMode and deltaY, whether the event is
  // cancelable as the page's script reads it, and the event's own timeStamp.
  for (const type of ['keydown', 'keyup', 'keypress', 'wheel', 'mousedown', 'mouseup', 'click']) {
    window.addEventListener(type, (e) => {
      rig.events.push({ type, key: e.key, code: e.code, button: e.button, target: name(e.target),
                        active: name(document.activeElement), prevented: e.defaultPrevented, t: Math.round(performance.now()),
                        deltaMode: e.deltaMode, deltaY: e.deltaY, scrollY: Math.round(scrollY),
                        cancelable: e.cancelable, ts: Math.round(e.timeStamp) });
      if (rig.events.length > 400) rig.events.shift();
    }, false);
  }
  // Each mousemove's movement as the page sees it (the drag row's turn is checked against it).
  rig.mm = [];
  window.addEventListener('mousemove', (e) => { rig.moves++; rig.mm.push([Math.round(performance.now()), e.movementX, e.movementY, e.screenX, e.screenY, e.buttons]);
    if (rig.mm.length > 100) rig.mm.shift(); }, false);
  window.addEventListener('scroll', () => { rig.scrollY.push(Math.round(scrollY)); if (rig.scrollY.length > 200) rig.scrollY.shift(); }, false);
  window.__rigFrames = () => rig.frames;
  window.__rigSnap = () => JSON.stringify({ frames: rig.frames, first: rig.first, last: rig.last, hist: rig.hist,
                                            events: rig.events, moves: rig.moves, mm: rig.mm, ft: rig.ft, scrollY: rig.scrollY, nowScrollY: scrollY,
                                            hasFocus: document.hasFocus(), hidden: document.hidden,
                                            canvasInDocument: !!document.querySelector('canvas'),
                                            centres: document.documentElement.dataset.centres ? JSON.parse(document.documentElement.dataset.centres) : null,
                                            page: Object.assign({}, document.documentElement.dataset, { rigValue: undefined }),
                                            overlays: Array.from(document.querySelectorAll('header, #bar, details, .overlay')).map((e) => {
                                              const r = e.getBoundingClientRect(); return [r.x, r.y, r.width, r.height]; }) });
  // Gecko's test gamepad (automation only): STEPS is a list of [axis, value, milliseconds held]; the pad is the standard layout.
  // MAPPING 'none' adds a pad without the standard layout.
  window.__rigPad = async (steps, mapping) => {
    const gs = navigator.requestGamepadServiceTest();
    const pad = await gs.addGamepad(mapping === 'none' ? 'Sparky rig pad without mapping' : 'Sparky rig pad',
                                     mapping === 'none' ? gs.noMapping : gs.standardMapping, gs.noHand, 17, 4, 0, 0, 0);
    const log = [];
    for (const [axis, value, ms] of steps) {
      await gs.newAxisMoveEvent(pad, axis, value);
      log.push([Math.round(performance.now()), axis, value]);
      await new Promise((r) => setTimeout(r, ms));
    }
    return JSON.stringify({ pad, log });
  };
})();
