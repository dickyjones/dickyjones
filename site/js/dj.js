// VEKTOR, the station's robot DJ, in 3D. Toon-shaded, looping a 16-beat routine,
// and rendered through a CRT shader (barrel curve, scanlines, colour fringing).
// Syncs to ORBIT FM's tempo while the radio plays.
{
  const cv = document.getElementById("dj");
  const fail = msg => { cv.replaceWith(Object.assign(document.createElement("div"), { className: "nosignal", textContent: msg })); };
  if (!window.THREE) { fail("NO SIGNAL"); } else {
  try {
  const T = THREE;
  const reduce = matchMedia("(prefers-reduced-motion: reduce)").matches;
  const renderer = new T.WebGLRenderer({ canvas: cv, antialias: false, alpha: false });
  renderer.setPixelRatio(1);

  // low-res buffer = chunky broadcast pixels, then the CRT pass stretches it
  const LW = 360, LH = 270;
  const rt = new T.WebGLRenderTarget(LW, LH, { minFilter: T.LinearFilter, magFilter: T.LinearFilter });

  const scene = new T.Scene();
  const cam = new T.PerspectiveCamera(33, 4 / 3, 0.1, 100);
  cam.position.set(0, 2.5, 5.9);
  cam.lookAt(0, 1.45, 0);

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
  scene.add(new T.AmbientLight(0xffffff, 0.35));
  const key = new T.DirectionalLight(0xffffff, 0.9); key.position.set(3, 5, 4); scene.add(key);
  const rimA = new T.PointLight(0xfff200, 1.4, 12); rimA.position.set(-3, 3, -1); scene.add(rimA);
  const rimB = new T.PointLight(0x006eb8, 1.6, 12); rimB.position.set(3, 2.5, -1); scene.add(rimB);

  // ---------- backdrop: stars, planet, LED wall ----------
  scene.background = new T.Color(0x05060a);
  const sg = new T.BufferGeometry(); const sp = [];
  for (let i = 0; i < 400; i++) sp.push((Math.random() - 0.5) * 40, Math.random() * 18 - 3, -12 - Math.random() * 10);
  sg.setAttribute("position", new T.Float32BufferAttribute(sp, 3));
  const stars = new T.Points(sg, new T.PointsMaterial({ color: 0xffffff, size: 0.08 }));
  scene.add(stars);

  const planet = part(sph(1.6, 28), toon(0xcc1236), scene, 4.6, 4.2, -9, 0);
  const ring = new T.Mesh(new T.TorusGeometry(2.5, 0.06, 6, 60), M.hi);
  ring.rotation.set(1.25, 0.2, 0.3); planet.add(ring);

  const wall = new T.Group(); wall.position.set(0, 1.9, -2.6); scene.add(wall);
  const COLS = 16, ROWS = 7, leds = [];
  for (let c = 0; c < COLS; c++) for (let r = 0; r < ROWS; r++) {
    const m = new T.Mesh(box(0.26, 0.17, 0.05), new T.MeshBasicMaterial({ color: 0x111111 }));
    m.position.set((c - (COLS - 1) / 2) * 0.32, (r - (ROWS - 1) / 2) * 0.23, 0);
    wall.add(m); leds.push({ m, c, r });
  }
  const wallFrame = part(box(5.4, 1.85, 0.08), M.dark, wall, 0, 0, -0.06, 0.02);

  // ---------- the booth ----------
  const booth = new T.Group(); booth.position.set(0, 0, 1.05); scene.add(booth);
  part(box(3.6, 1.0, 1.2), M.desk, booth, 0, 0.5, 0);
  // front panel with the station name painted on
  const fc = document.createElement("canvas"); fc.width = 512; fc.height = 128;
  const fg = fc.getContext("2d");
  const frontTex = new T.CanvasTexture(fc);
  const front = new T.Mesh(new T.PlaneGeometry(3.4, 0.85), new T.MeshBasicMaterial({ map: frontTex }));
  front.position.set(0, 0.5, 0.61); booth.add(front);
  function paintFront(p) {
    fg.fillStyle = p.panel; fg.fillRect(0, 0, 512, 128);
    for (let i = 0; i < 512; i += 16) { fg.fillStyle = i % 32 ? p.void : p.line; fg.fillRect(i, 104, 16, 24); }
    fg.font = "900 58px Orbitron, sans-serif"; fg.textAlign = "center"; fg.textBaseline = "middle";
    fg.fillStyle = p.sec; fg.fillText("2AM ORBIT", 259, 54);
    fg.fillStyle = p.pri; fg.fillText("2AM ORBIT", 256, 52);
    frontTex.needsUpdate = true;
  }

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

  // floor glow
  const floor = new T.Mesh(new T.CircleGeometry(3.2, 40), new T.MeshBasicMaterial({ color: 0x006eb8, transparent: true, opacity: 0.25 }));
  floor.rotation.x = -Math.PI / 2; floor.position.y = 0.01; scene.add(floor);

  // ---------- CRT pass ----------
  const crt = new T.ShaderMaterial({
    uniforms: { tex: { value: rt.texture }, time: { value: 0 }, lines: { value: LH }, tint: { value: new T.Color(0xfff200) } },
    vertexShader: "varying vec2 vUv;void main(){vUv=uv;gl_Position=vec4(position.xy,0.,1.);}",
    fragmentShader: `
      uniform sampler2D tex; uniform float time; uniform float lines; uniform vec3 tint; varying vec2 vUv;
      vec2 bend(vec2 uv){ uv=uv*2.-1.; vec2 o=abs(uv.yx)/vec2(4.2,3.4); uv+=uv*o*o; return uv*.5+.5; }
      float rnd(vec2 p){ return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453); }
      void main(){
        vec2 uv=bend(vUv);
        if(uv.x<0.||uv.x>1.||uv.y<0.||uv.y>1.){ gl_FragColor=vec4(0.,0.,0.,1.); return; }
        float wob=sin(uv.y*90.+time*3.)*.0008 + step(.995,rnd(vec2(floor(time*14.),floor(uv.y*40.))))*.012;
        uv.x+=wob;
        float ab=.0025+.0015*sin(time*.7);
        vec3 c=vec3(texture2D(tex,uv+vec2(ab,0.)).r, texture2D(tex,uv).g, texture2D(tex,uv-vec2(ab,0.)).b);
        vec3 bl=(texture2D(tex,uv+vec2(.006,0.)).rgb+texture2D(tex,uv-vec2(.006,0.)).rgb+texture2D(tex,uv+vec2(0.,.008)).rgb)/3.;
        c+=bl*.35;
        c*=.78+.22*sin(uv.y*lines*3.14159);
        c*=.92+.08*sin(uv.x*lines*4.18879);
        float roll=smoothstep(.0,.08,fract(uv.y*.6-time*.12))*smoothstep(.16,.08,fract(uv.y*.6-time*.12));
        c+=roll*.06;
        c+=(rnd(uv*time)-.5)*.09;
        float v=pow(16.*uv.x*uv.y*(1.-uv.x)*(1.-uv.y),.3); c*=v;
        c=mix(c,c*tint*1.3,.06);
        c*=.97+.03*sin(time*55.);
        gl_FragColor=vec4(c,1.);
      }`
  });
  const post = new T.Scene(); const pcam = new T.OrthographicCamera(-1, 1, 1, -1, 0, 1);
  post.add(new T.Mesh(new T.PlaneGeometry(2, 2), crt));

  // ---------- palette ----------
  function setPalette(p) {
    const c = x => new T.Color(x);
    M.pri.color = c(p.pri); M.sec.color = c(p.sec); M.hi.color = c(p.hi); M.label.color = c(p.pri);
    L.hand.material.color = c(p.pri); R.hand.material.color = c(p.sec);
    rimA.color = c(p.pri); rimB.color = c(p.sec); floor.material.color = c(p.sec);
    M.desk.color = c(p.panel); M.dark.color = c(p.line).lerp(c("#1a1a22"), 0.55);
    planet.material.color = c(p.sec).lerp(c(p.void), 0.25);
    scene.background = c(p.void).lerp(c("#000"), 0.35);
    crt.uniforms.tint.value = c(p.pri);
    pal = p; paintFront(p);
  }
  let pal = null;

  // ---------- the loop ----------
  function size() {
    const w = cv.clientWidth, h = cv.clientHeight;
    if (w && h) { renderer.setSize(w, h, false); cam.aspect = w / h; cam.updateProjectionMatrix(); }
  }
  const ro = new ResizeObserver(size); ro.observe(cv);

  const ease = x => x * x * (3 - 2 * x);
  const clock = new T.Clock();
  let ownBeat = 0, lastT = 0, scratchDir = 1;
  const reach = (arm, x, y, z) => { arm.sh.rotation.x = x; arm.sh.rotation.z = y; arm.el.rotation.x = z; };

  function frame() {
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
    vu.forEach((m, i) => (m.material.color.set(i < 1 + level * 5 ? (i > 3 ? pal.sec : pal.pri) : "#222")));
    rimA.intensity = 0.8 + 1.6 * hit; rimB.intensity = 0.8 + 1.6 * (ph >= 12 ? hit : 0.4);
    floor.material.opacity = 0.15 + 0.25 * hit;
    const pat = Math.floor(beat / 8) % 3;
    for (const d of leds) {
      let on;
      if (pat === 0) on = d.r < (Math.sin(d.c * 0.7 + beat * 2) * 0.5 + 0.5) * ROWS * (0.4 + level);
      else if (pat === 1) on = (d.c + d.r + Math.floor(beat * 2)) % 4 === 0;
      else on = Math.abs(d.c - (COLS - 1) / 2) < (b * COLS) / 2 && d.r % 2 === Math.floor(beat) % 2;
      d.m.material.color.set(on ? (d.r > 4 ? pal.sec : d.r > 2 ? pal.hi : pal.pri) : "#0d0d12");
    }
    stars.rotation.z = t * 0.004;
    planet.rotation.y = t * 0.1;
    cam.position.x = Math.sin(t * 0.25) * 0.5;
    cam.lookAt(0, 1.45, 0);

    crt.uniforms.time.value = t;
    renderer.setRenderTarget(rt); renderer.render(scene, cam);
    renderer.setRenderTarget(null); renderer.render(post, pcam);
    if (!reduce) requestAnimationFrame(frame);
  }

  window.orbitDJ = { setPalette: p => { setPalette(p); if (reduce) frame(); } };
  if (window.orbitPalette) setPalette(window.orbitPalette);
  else setPalette({ void: "#12082a", panel: "#1e0e3f", line: "#3a2d6b", pri: "#fff200", sec: "#006eb8", hi: "#fdbf68" });
  size();
  frame();
  } catch (e) { fail("NO SIGNAL"); }
  }
}
