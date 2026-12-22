// The shop interior, in 3D: Vektor DJs at the counter in front of shelves stocked with
// the review covers. Toon-shaded, looping a 16-beat routine, drawn through a CRT shader
// (curved glass, scanlines, colour fringing). Follows the shop radio's tempo while it plays.
// Boxes on the shelves can be clicked to open their review.
{
  const cv = document.getElementById("dj");
  const fail = msg => { cv.replaceWith(Object.assign(document.createElement("div"), { className: "nosignal", textContent: msg })); };
  if (!window.THREE) { fail("The shop camera needs WebGL, and this browser has it turned off. Everything else works."); } else {
  try {
  const T = THREE;
  const reduce = matchMedia("(prefers-reduced-motion: reduce)").matches;
  const renderer = new T.WebGLRenderer({ canvas: cv, antialias: false, alpha: false });
  renderer.setPixelRatio(1);

  // drawn small, then stretched by the CRT pass
  const rt = new T.WebGLRenderTarget(16, 16, { minFilter: T.LinearFilter, magFilter: T.LinearFilter });
  const scene = new T.Scene();
  const cam = new T.PerspectiveCamera(30, 2, 0.1, 100);

  // ---------- toon materials ----------
  const grad = new T.DataTexture(new Uint8Array([70, 70, 70, 255, 150, 150, 150, 255, 255, 255, 255, 255]), 3, 1, T.RGBAFormat);
  grad.minFilter = grad.magFilter = T.NearestFilter; grad.generateMipmaps = false; grad.needsUpdate = true;
  const toon = c => new T.MeshToonMaterial({ color: c, gradientMap: grad });
  const glow = c => new T.MeshBasicMaterial({ color: c });
  const ink = new T.MeshBasicMaterial({ color: 0x000000, side: T.BackSide });

  const M = {
    metal: toon(0xc9d3df), dark: toon(0x2b3040), desk: toon(0x1e2230), vinyl: toon(0x0c0c0e),
    pri: glow(0xfff200), sec: glow(0x006eb8), hi: glow(0xfdbf68), visor: glow(0x05060a), label: toon(0xfff200)
  };

  // mesh with an inverted-hull outline, for the cel look
  function part(geo, mat, parent, x = 0, y = 0, z = 0, outline = 0.045) {
    const m = new T.Mesh(geo, mat); m.position.set(x, y, z); parent.add(m);
    if (outline) { const o = new T.Mesh(geo, ink); o.scale.setScalar(1 + outline); m.add(o); }
    return m;
  }
  const box = (w, h, d) => new T.BoxGeometry(w, h, d);
  const cyl = (rt, rb, h, s = 24) => new T.CylinderGeometry(rt, rb, h, s);
  const sph = (r, s = 20) => new T.SphereGeometry(r, s, s * 0.75);

  // ---------- lights ----------
  scene.add(new T.AmbientLight(0xffffff, 0.5));
  const key = new T.DirectionalLight(0xffffff, 0.75); key.position.set(-3, 6, 5); scene.add(key);
  const rimA = new T.PointLight(0xfff200, 0.6, 9); rimA.position.set(-3, 3, 0); scene.add(rimA);
  const rimB = new T.PointLight(0x006eb8, 0.6, 9); rimB.position.set(3, 2.5, 0); scene.add(rimB);

  // ---------- the room ----------
  const canvasTex = (w, h, paint) => {
    const c = document.createElement("canvas"); c.width = w; c.height = h;
    const x = new T.CanvasTexture(c); x.repaint = p => { paint(c.getContext("2d"), p, w, h); x.needsUpdate = true; }; return x;
  };
  const flat = map => new T.MeshBasicMaterial({ map });
  const BACK = -3.1;
  const wallMat = glow(0x006eb8);
  const back = new T.Mesh(new T.PlaneGeometry(30, 9), wallMat); back.position.set(0, 4.5, BACK - 0.3); scene.add(back);
  const floorTex = canvasTex(128, 128, (g, p) => { g.fillStyle = p.paper; g.fillRect(0, 0, 128, 128); g.fillStyle = p.hi; g.fillRect(0, 0, 64, 64); g.fillRect(64, 64, 64, 64); });
  floorTex.wrapS = floorTex.wrapT = T.RepeatWrapping; floorTex.repeat.set(15, 7);
  const floor = new T.Mesh(new T.PlaneGeometry(30, 14), flat(floorTex)); floor.rotation.x = -Math.PI / 2; floor.position.z = 3.6; scene.add(floor);
  // ceiling with fluorescent tubes running away from the camera
  const ceil = new T.Mesh(new T.PlaneGeometry(30, 14), glow(0x0f2238)); ceil.rotation.x = Math.PI / 2; ceil.position.set(0, 4.75, 3.6); scene.add(ceil);
  const tubes = [-7.5, -2.5, 2.5, 7.5].map(x => { const m = new T.Mesh(box(0.34, 0.08, 5), glow(0xffffff)); m.position.set(x, 4.66, 0); scene.add(m); return m; });

  // the big round sign behind the counter
  const signTex = canvasTex(1024, 1024, (g, p) => {
    g.clearRect(0, 0, 1024, 1024); g.fillStyle = p.pri; g.beginPath(); g.arc(512, 512, 508, 0, 7); g.fill();
    g.fillStyle = p.onPri; g.textAlign = "center"; g.textBaseline = "middle"; g.font = '150px "Dela Gothic One", "Arial Black", sans-serif';
    const text = "2AM ORBIT", step = 0.232;
    [...text].forEach((ch, i) => { g.save(); g.translate(512, 512); g.rotate((i - (text.length - 1) / 2) * step); g.fillText(ch, 0, -400); g.restore(); });
  });
  const disc = new T.Mesh(new T.CircleGeometry(1.72, 64), new T.MeshBasicMaterial({ map: signTex, transparent: true })); disc.position.set(0, 2.55, BACK + 0.1); scene.add(disc);

  // shelving, left and right of the sign; boxes arrive once the covers are painted
  const boardMat = glow(0xfdf3d8), edgeMat = glow(0xfff200), innerMat = glow(0x1e0e3f);
  const boxes = [];
  const shelfUnit = (parent, w, rows, base) => {
    const g = new T.Group(); parent.add(g);
    const H = rows * 0.98;
    const bk = new T.Mesh(box(w, H, 0.06), innerMat); bk.position.set(0, base + H / 2, -0.16); g.add(bk);
    for (let r = 0; r <= rows; r++) {
      const b = new T.Mesh(box(w + 0.1, 0.05, 0.44), boardMat); b.position.set(0, base + r * 0.98, 0.06); g.add(b);
      const e = new T.Mesh(box(w + 0.1, 0.11, 0.02), edgeMat); e.position.set(0, base + r * 0.98, 0.3); if (r < rows) g.add(e);
    }
    for (const s of [-1, 1]) { const u = new T.Mesh(box(0.08, H + 0.05, 0.46), boardMat); u.position.set(s * (w / 2 + 0.05), base + H / 2, 0.06); g.add(u); }
    const n = Math.floor(w / 0.6), slots = [];
    for (let r = 0; r < rows; r++) for (let k = 0; k < n; k++) slots.push([(k - (n - 1) / 2) * (w / n), base + r * 0.98 + 0.45]);
    return { g, slots };
  };
  const units = [[-4.4, 4.7], [4.4, 4.7], [-9.6, 4.7], [9.6, 4.7]].map(([x, w]) => { const u = shelfUnit(scene, w, 4, 0.2); u.g.position.set(x, 0, BACK); return u; });
  // low islands in the aisle, turned toward the door
  for (const [x, z, ry] of [[-4.7, 0.5, 0.42], [4.7, 0.5, -0.42]]) { const u = shelfUnit(scene, 2.5, 1, 0.42); u.g.position.set(x, 0, z); u.g.rotation.y = ry; units.push(u);
    const plinth = new T.Mesh(box(2.6, 0.42, 0.44), innerMat); plinth.position.set(0, 0.21, 0.06); u.g.add(plinth); }
  window.orbitCovers?.then(({ canvas }) => {
    const face = canvas.map(c => { const t = new T.CanvasTexture(c); t.anisotropy = 4; return new T.MeshBasicMaterial({ map: t }); });
    const side = innerMat, geo = box(0.5, 0.75, 0.09);
    const kinds = ["game", "anime"].map(q => window.ORBIT.reviews.map((r, i) => r.kind === q ? i : -1).filter(i => i >= 0));
    let k = 0;
    units.forEach((u, ui) => u.slots.forEach(([x, y]) => {
      const list = kinds[ui % 2], i = list[(k++ * 5 + ui) % list.length]; // games left, anime right
      if (k % 17 === 0) return; // one's out on rental
      const m = new T.Mesh(geo, [side, side, side, side, face[i], side]);
      m.position.set(x, y - 0.045, 0.1); m.rotation.set(-0.08, ((k * 7) % 5 - 2) * 0.02, 0); m.userData = { i, z: 0.1 };
      u.g.add(m); boxes.push(m);
    }));
    if (reduce) frame();
  });

  // two hanging signs over the aisles
  const hang = [["ゲーム", "Games", -4.4], ["アニメ", "Anime", 4.4]].map(([jp, en, x]) => {
    const t = canvasTex(512, 128, (g, p) => { g.fillStyle = p.night; g.fillRect(0, 0, 512, 128); g.fillStyle = "#fff"; g.textBaseline = "middle"; g.textAlign = "center"; g.font = '66px "Dela Gothic One", sans-serif'; g.fillText(jp + " " + en, 256, 68, 480); });
    const m = new T.Mesh(new T.PlaneGeometry(2.3, 0.575), flat(t)); m.position.set(x, 4.2, BACK + 1.1); scene.add(m); return t;
  });

  // ---------- the booth ----------
  const booth = new T.Group(); booth.position.set(0, 0, 1.05); scene.add(booth);
  part(box(4.2, 1.0, 1.2), M.desk, booth, 0, 0.5, 0, 0.015);
  // front panel with the station name painted on
  const frontTex = canvasTex(1024, 256, (g, p) => {
    g.fillStyle = p.night; g.fillRect(0, 0, 1024, 256); g.fillStyle = p.hi; g.fillRect(0, 0, 1024, 14); g.fillRect(0, 232, 1024, 24);
    for (let x = -200; x < 1024; x += 128) { g.fillStyle = p.wall; g.beginPath(); g.moveTo(x, 232); g.lineTo(x + 218, 14); g.lineTo(x + 250, 14); g.lineTo(x + 32, 232); g.fill(); }
  });
  const front = new T.Mesh(new T.PlaneGeometry(4.2, 0.98), flat(frontTex)); front.position.set(0, 0.5, 0.62); booth.add(front);
  // things left on the counter
  const pile = new T.Group(); pile.position.set(-1.92, 1.0, 0.15); booth.add(pile);
  ["#cc1236", "#f8ed43", "#00b49b", "#fdf3d8"].forEach((c, i) => { const m = part(box(0.3, 0.075, 0.46), toon(c), pile, 0, 0.04 + i * 0.08, 0, 0.03); m.rotation.y = [0.1, -0.12, 0.2, -0.04][i]; });

  const decks = [-1, 1].map(side => {
    const g = new T.Group(); g.position.set(side * 1.08, 1.0, 0.02); booth.add(g);
    part(box(1.25, 0.08, 1.0), M.dark, g, 0, 0.04, 0, 0.02);
    const plat = new T.Group(); plat.position.set(-0.08 * side, 0.1, 0); g.add(plat);
    part(cyl(0.44, 0.44, 0.04, 32), M.metal, plat, 0, 0, 0, 0.02);
    const rec = part(cyl(0.42, 0.42, 0.02, 32), M.vinyl, plat, 0, 0.03, 0, 0);
    const lab = part(cyl(0.13, 0.13, 0.025, 20), side < 0 ? M.label : M.sec, rec, 0, 0.004, 0, 0);
    part(box(0.05, 0.03, 0.09), M.hi, lab, 0.08, 0.016, 0, 0); // a mark so the spin reads
    const arm = new T.Group(); arm.position.set(0.48 * side, 0.12, -0.36); g.add(arm);
    part(cyl(0.05, 0.05, 0.08, 10), M.metal, arm, 0, 0, 0, 0.02);
    const stick = part(box(0.035, 0.035, 0.62), M.metal, arm, -0.12 * side, 0.03, 0.27, 0.03);
    stick.rotation.y = 0.35 * side;
    return { g, rec };
  });
  // mixer
  const mixer = new T.Group(); mixer.position.set(0, 1.04, 0.05); booth.add(mixer);
  part(box(0.62, 0.1, 0.9), M.dark, mixer, 0, 0, 0, 0.02);
  const faders = [-0.18, -0.06, 0.06, 0.18].map((x, i) => part(box(0.06, 0.05, 0.1), i % 2 ? M.sec : M.pri, mixer, x, 0.07, 0.1, 0));
  const xfade = part(box(0.14, 0.05, 0.06), M.hi, mixer, 0, 0.07, 0.34, 0);
  const vu = [0, 1, 2, 3, 4].map(i => part(box(0.05, 0.02, 0.05), glow(0x222222), mixer, -0.12 + i * 0.06, 0.06, -0.3, 0));

  // ---------- VEKTOR ----------
  const bot = new T.Group(); scene.add(bot);
  const hips = new T.Group(); hips.position.y = 0.2; bot.add(hips);
  const torso = new T.Group(); torso.position.y = 0.9; hips.add(torso);
  part(cyl(0.58, 0.46, 1.0, 20), M.metal, torso, 0, 0, 0);
  part(box(0.66, 0.36, 0.1), M.visor, torso, 0, 0.12, 0.52, 0.03);
  const chest = [0, 1, 2, 3, 4].map(i => part(box(0.09, 0.26, 0.04), i % 2 ? M.sec : M.pri, torso, -0.24 + i * 0.12, 0.12, 0.58, 0));
  part(cyl(0.6, 0.6, 0.12, 20), M.dark, torso, 0, 0.5, 0, 0.03);
  part(cyl(0.12, 0.14, 0.22, 12), M.dark, torso, 0, 0.66, 0, 0.03);

  const head = new T.Group(); head.position.y = 0.95; torso.add(head);
  part(box(1.12, 0.78, 0.82), M.metal, head, 0, 0.2, 0);
  part(box(1.0, 0.1, 0.84), M.dark, head, 0, 0.62, 0, 0.03);
  const visor = part(box(0.92, 0.32, 0.06), M.visor, head, 0, 0.22, 0.42, 0.03);
  const eyes = [-0.22, 0.22].map(x => part(box(0.22, 0.12, 0.03), M.pri, visor, x, 0, 0.035, 0));
  const mouth = part(box(0.36, 0.04, 0.03), M.sec, head, 0, -0.05, 0.42, 0);
  // headphones
  const band = new T.Mesh(new T.TorusGeometry(0.64, 0.055, 8, 32, Math.PI), M.dark);
  band.position.y = 0.22; head.add(band);
  const bo = new T.Mesh(band.geometry, ink); bo.scale.setScalar(1.06); band.add(bo);
  [-1, 1].forEach(s => {
    const cup = part(cyl(0.22, 0.22, 0.16, 20), M.dark, head, s * 0.64, 0.2, 0);
    cup.rotation.z = Math.PI / 2;
    part(cyl(0.14, 0.14, 0.02, 16), M.sec, cup, 0, s * 0.09, 0, 0);
  });
  part(cyl(0.025, 0.025, 0.4, 8), M.metal, head, 0.32, 0.8, -0.1, 0.05);
  const beacon = part(sph(0.07, 12), M.sec, head, 0.32, 1.02, -0.1, 0.06);

  function makeArm(s) {
    const sh = new T.Group(); sh.position.set(s * 0.72, 0.32, 0); torso.add(sh);
    part(sph(0.17, 14), M.dark, sh, 0, 0, 0);
    part(cyl(0.09, 0.08, 0.5, 12), M.metal, sh, 0, -0.27, 0);
    const el = new T.Group(); el.position.y = -0.52; sh.add(el);
    part(sph(0.11, 12), M.dark, el, 0, 0, 0);
    part(cyl(0.08, 0.07, 0.45, 12), M.metal, el, 0, -0.24, 0);
    const hand = part(sph(0.14, 14), s < 0 ? toon(0xfff200) : toon(0x006eb8), el, 0, -0.5, 0);
    return { sh, el, hand };
  }
  const L = makeArm(-1), R = makeArm(1);

  // ---------- CRT pass ----------
  const crt = new T.ShaderMaterial({
    uniforms: { tex: { value: rt.texture }, time: { value: 0 }, lines: { value: 240 }, slip: { value: 0 } },
    vertexShader: "varying vec2 vUv;void main(){vUv=uv;gl_Position=vec4(position.xy,0.,1.);}",
    fragmentShader: `
      uniform sampler2D tex; uniform float time; uniform float lines; uniform float slip; varying vec2 vUv;
      vec2 bend(vec2 uv){ uv=uv*2.-1.; vec2 o=abs(uv.yx)/vec2(6.2,3.9); uv+=uv*o*o; return uv*.5+.5; }
      float rnd(vec2 p){ return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453); }
      void main(){
        vec2 uv=bend(vUv);
        if(uv.x<0.||uv.x>1.||uv.y<0.||uv.y>1.){ gl_FragColor=vec4(0.,0.,0.,1.); return; }
        float band=floor(uv.y*22.); float wob=sin(uv.y*90.+time*3.)*.0004 + step(.997,rnd(vec2(floor(time*14.),floor(uv.y*40.))))*.006 + slip*(rnd(vec2(band,floor(time*24.)))-.5)*.16*step(.45,rnd(vec2(band,3.+floor(time*9.))));
        uv.x+=wob;
        float ab=.0011+slip*.012;
        vec3 c=vec3(texture2D(tex,uv+vec2(ab,0.)).r, texture2D(tex,uv).g, texture2D(tex,uv-vec2(ab,0.)).b);
        vec3 bl=(texture2D(tex,uv+vec2(.006,0.)).rgb+texture2D(tex,uv-vec2(.006,0.)).rgb+texture2D(tex,uv+vec2(0.,.008)).rgb)/3.;
        c=c*.9+bl*.16;
        c*=.9+.1*sin(uv.y*lines*6.28318);
        float roll=smoothstep(.0,.08,fract(uv.y*.6-time*.12))*smoothstep(.16,.08,fract(uv.y*.6-time*.12));
        c+=roll*.045;
        c+=(rnd(uv*time)-.5)*.07;
        float v=pow(16.*uv.x*uv.y*(1.-uv.x)*(1.-uv.y),.14); c*=v;
        c+=smoothstep(.5,.0,distance(vUv,vec2(.2,1.02)))*.07;
        gl_FragColor=vec4(c,1.);
      }`
  });
  const post = new T.Scene(); const pcam = new T.OrthographicCamera(-1, 1, 1, -1, 0, 1);
  post.add(new T.Mesh(new T.PlaneGeometry(2, 2), crt));

  // ---------- palette ----------
  function setPalette(p) {
    const c = x => new T.Color(x);
    M.pri.color = c(p.pri); M.sec.color = c(p.wall); M.hi.color = c(p.hi); M.label.color = c(p.pri);
    L.hand.material.color = c(p.pri); R.hand.material.color = c(p.wall);
    rimA.color = c(p.pri); rimB.color = c(p.hi);
    M.desk.color = c(p.night); M.dark.color = c(p.night).lerp(c("#30303a"), 0.55);
    wallMat.color = c(p.wall); innerMat.color = c(p.night); boardMat.color = c(p.paper); edgeMat.color = c(p.hi);
    ceil.material.color = c(p.wall).lerp(c(p.night), 0.6);
    pal = p; repaint();
  }
  let pal = null;
  function repaint() { if (pal) [floorTex, signTex, frontTex, ...hang].forEach(t => t.repaint(pal)); }
  Promise.resolve(window.orbitCovers).then(() => { repaint(); if (reduce) frame(); }); // again once the lettering font is in

  // ---------- the loop ----------
  let camX = 0;
  function size() {
    const w = cv.clientWidth, h = cv.clientHeight; if (!w || !h) return;
    const k = Math.min(2, devicePixelRatio || 1), a = w / h;
    renderer.setSize(Math.round(w * k), Math.round(h * k), false);
    const rh = Math.min(540, Math.round(h * k)); rt.setSize(Math.round(rh * a), rh);
    crt.uniforms.lines.value = Math.min(240, h / 2.4);
    cam.aspect = a; cam.fov = a < 1.25 ? 37 : 30; cam.updateProjectionMatrix();
    if (reduce) frame();
  }
  const ro = new ResizeObserver(size); ro.observe(cv);

  const ease = x => x * x * (3 - 2 * x);
  const clock = new T.Clock();
  let seen = true; new IntersectionObserver(([e]) => { seen = e.isIntersecting; }).observe(cv);

  // ---------- picking up a box from the shelf ----------
  const ray = new T.Raycaster(), mouse = new T.Vector2(), win = cv.parentElement, tag = document.getElementById("pick");
  let hot = null;
  function aim(e) {
    const r = cv.getBoundingClientRect();
    let x = (e.clientX - r.left) / r.width * 2 - 1, y = 1 - (e.clientY - r.top) / r.height * 2;
    const ox = Math.abs(y) / 6.2, oy = Math.abs(x) / 3.9; x += x * ox * ox; y += y * oy * oy; // same curve as the glass
    ray.setFromCamera(mouse.set(x, y), cam);
    hot = ray.intersectObjects(boxes)[0]?.object || null;
    win.classList.toggle("hot", !!hot);
    if (hot) { tag.textContent = window.ORBIT.reviews[hot.userData.i].title; tag.style.left = Math.min(e.clientX - r.left + 14, r.width - tag.offsetWidth - 30) + "px"; tag.style.top = e.clientY - r.top + 18 + "px"; }
  }
  cv.addEventListener("pointermove", aim);
  cv.addEventListener("pointerleave", () => { hot = null; win.classList.remove("hot"); });
  cv.addEventListener("click", e => { aim(e); if (hot) window.orbitOpenCase?.(hot.userData.i); });

  let ownBeat = 0, lastT = 0, scratchDir = 1;
  const reach = (arm, x, y, z) => { arm.sh.rotation.x = x; arm.sh.rotation.z = y; arm.el.rotation.x = z; };

  function frame() {
    if (!reduce) requestAnimationFrame(frame);
    if (!pal || !seen || document.hidden || !cv.clientWidth) return;
    const t = clock.getElapsedTime(), dt = Math.min(0.05, t - lastT); lastT = t;
    const radio = window.orbitRadio;
    const live = radio && radio.on();
    const bpm = live ? radio.bpm() : 88;
    let beat;
    if (live) beat = radio.beat(); else { ownBeat += dt * bpm / 60; beat = ownBeat; }
    const level = live ? radio.level() : 0.35 + 0.25 * Math.max(0, Math.sin(beat * Math.PI * 2));
    const ph = beat % 16;                 // 16-beat routine
    const b = beat % 1;
    const hit = Math.pow(1 - b, 3);       // spikes on each beat

    // whole-body groove
    bot.position.y = -0.04 * Math.abs(Math.sin(beat * Math.PI));
    hips.rotation.y = 0.12 * Math.sin(beat * Math.PI * 0.5);
    torso.rotation.z = 0.05 * Math.sin(beat * Math.PI);
    head.rotation.x = 0.06 - 0.18 * Math.abs(Math.sin(beat * Math.PI));
    head.rotation.z = 0.08 * Math.sin(beat * Math.PI * 0.5);

    // right hand: scratching for beats 0-7, then riding the crossfader
    let recSpeed = 3.5;
    if (ph < 8) {
      const s = Math.sin(beat * Math.PI * 4);
      reach(R, -1.15, 0.22 + 0.05 * s, -0.55 + 0.12 * s);
      recSpeed = s * 9;
    } else if (ph < 12) {
      const s = Math.sin(beat * Math.PI * 2);
      reach(R, -1.05, 0.55 + 0.08 * s, -0.75);
      xfade.position.x = 0.12 * s;
    } else {
      // both hands up for the drop
      const u = ease(Math.min(1, (ph - 12) * 2));
      reach(R, -1.05 - 1.6 * u, 0.5 - 0.3 * u, -0.6 + 0.3 * u + 0.25 * hit);
    }
    decks[1].rec.rotation.y -= recSpeed * dt;
    decks[0].rec.rotation.y -= 3.5 * dt;

    // left hand: faders, a headphone check, then the drop
    if (ph < 6) {
      reach(L, -1.12, -0.5, -0.6);
      faders[1].position.z = 0.1 + 0.12 * Math.sin(beat * Math.PI);
    } else if (ph < 12) {
      const u = ease(Math.min(1, (ph - 6) * 1.5)) * (ph < 11 ? 1 : 1 - (ph - 11));
      reach(L, -1.12 - 1.2 * u, -0.5 + 0.1 * u, -0.6 - 1.4 * u);
      head.rotation.z += 0.18 * u;
    } else {
      const u = ease(Math.min(1, (ph - 12) * 2));
      reach(L, -1.1 - 1.6 * u, -0.5 + 0.3 * u, -0.6 + 0.3 * u + 0.25 * hit);
    }

    // lights and screens follow the music
    const blink = (t % 3.1) < 0.12;
    eyes.forEach(e => (e.scale.y = blink ? 0.1 : 1 + 0.25 * hit));
    mouth.scale.x = 0.6 + level * 1.2;
    beacon.visible = (beat % 2) < 1;
    chest.forEach((m, i) => (m.scale.y = 0.3 + 0.7 * Math.abs(Math.sin(beat * Math.PI + i))));
    vu.forEach((m, i) => (m.material.color.set(i < 1 + level * 5 ? (i > 3 ? pal.hi : pal.pri) : "#222")));
    rimA.intensity = 0.4 + 0.6 * hit; rimB.intensity = 0.4 + 0.6 * (ph >= 12 ? hit : 0.4);
    disc.scale.setScalar(1 + 0.018 * hit);
    tubes[2].material.color.setScalar(Math.sin(t * 0.7) > 0.985 && Math.sin(t * 60) > 0 ? 0.55 : 1); // that one tube
    for (const m of boxes) m.position.z += ((m === hot ? 0.34 : m.userData.z) - m.position.z) * 0.25;
    camX = Math.sin(t * 0.22) * 0.45;
    cam.position.set(camX, 2.35, cam.aspect < 1.25 ? 8.4 : 8.2); cam.lookAt(camX * 0.3, 2.02, 0);
    crt.uniforms.slip.value = Math.max(0, 1 - (performance.now() - (window.orbitSlip ?? -1e4)) / 380);

    crt.uniforms.time.value = t;
    renderer.setRenderTarget(rt); renderer.render(scene, cam);
    renderer.setRenderTarget(null); renderer.render(post, pcam);
  }

  window.orbitDJ = { setPalette: p => { setPalette(p); if (reduce) frame(); } };
  if (window.orbitPalette) setPalette(window.orbitPalette);
  size();
  frame();
  } catch (e) { fail("The shop camera needs WebGL, and this browser has it turned off. Everything else works."); }
  }
}
