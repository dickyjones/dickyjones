// 2AM ORBIT radio: lofi beats generated live with Web Audio. No audio files.
{
  const STATIONS = [
    { name: "Rain on the platform", bpm: 74, key: 53, // F
      prog: [[0,4,7,11,14],[-1,2,5,9,12],[-3,0,4,7,10],[-5,-1,2,5,9]] },
    { name: "Convenience store, 3am", bpm: 82, key: 50, // D
      prog: [[0,3,7,10,14],[5,8,12,15,19],[-2,2,5,9,12],[3,7,10,14,17]] },
    { name: "Orbit drift", bpm: 68, key: 48, // C
      prog: [[0,4,7,11,16],[9,12,16,19,23],[5,9,12,16,19],[7,11,14,17,21]] }
  ];
  const mtof = m => 440 * 2 ** ((m - 69) / 12);

  let t0 = 0, ctx, master, filt, analyser, crackle, timer, st = 0, step = 0, bar = 0, next = 0, on = false;
  let noiseBuf;

  function boot() {
    ctx = new (window.AudioContext || window.webkitAudioContext)();
    master = ctx.createGain(); master.gain.value = 0.6;
    filt = ctx.createBiquadFilter(); filt.type = "lowpass"; filt.frequency.value = 2400; filt.Q.value = 0.6;
    analyser = ctx.createAnalyser(); analyser.fftSize = 128;
    filt.connect(master); master.connect(analyser); analyser.connect(ctx.destination);

    noiseBuf = ctx.createBuffer(1, ctx.sampleRate * 2, ctx.sampleRate);
    const d = noiseBuf.getChannelData(0);
    for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;

    // vinyl crackle bed: soft hiss plus random pops
    const cb = ctx.createBuffer(1, ctx.sampleRate * 3, ctx.sampleRate);
    const c = cb.getChannelData(0);
    for (let i = 0; i < c.length; i++) {
      c[i] = (Math.random() * 2 - 1) * 0.012;
      if (Math.random() < 0.0004) c[i] += (Math.random() * 2 - 1) * 0.5;
    }
    crackle = ctx.createBufferSource(); crackle.buffer = cb; crackle.loop = true;
    const cg = ctx.createGain(); cg.gain.value = 0.5;
    const hp = ctx.createBiquadFilter(); hp.type = "highpass"; hp.frequency.value = 900;
    crackle.connect(hp); hp.connect(cg); cg.connect(master); crackle.start();
  }

  function keys(t, notes, dur) {
    const s = STATIONS[st];
    const g = ctx.createGain();
    g.gain.setValueAtTime(0, t);
    g.gain.linearRampToValueAtTime(0.07, t + 0.03);
    g.gain.exponentialRampToValueAtTime(0.0008, t + dur);
    g.connect(filt);
    notes.forEach((n, i) => {
      for (const [type, mult, lvl] of [["sine", 1, 1], ["triangle", 2, 0.25]]) {
        const o = ctx.createOscillator(); o.type = type;
        o.frequency.value = mtof(s.key + n) * mult;
        o.detune.value = (Math.random() - 0.5) * 14; // tape wobble
        const og = ctx.createGain(); og.gain.value = lvl;
        o.connect(og); og.connect(g);
        const st0 = t + i * 0.012; // slight strum
        o.start(st0); o.stop(t + dur + 0.05);
      }
    });
  }

  function bass(t, n, dur) {
    const o = ctx.createOscillator(); o.type = "sine";
    o.frequency.value = mtof(STATIONS[st].key + n - 24);
    const g = ctx.createGain();
    g.gain.setValueAtTime(0.0001, t);
    g.gain.exponentialRampToValueAtTime(0.22, t + 0.02);
    g.gain.exponentialRampToValueAtTime(0.001, t + dur);
    o.connect(g); g.connect(filt); o.start(t); o.stop(t + dur + 0.05);
  }

  function kick(t) {
    const o = ctx.createOscillator(); const g = ctx.createGain();
    o.frequency.setValueAtTime(120, t); o.frequency.exponentialRampToValueAtTime(42, t + 0.18);
    g.gain.setValueAtTime(0.55, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.35);
    o.connect(g); g.connect(filt); o.start(t); o.stop(t + 0.4);
  }

  function noise(t, f, type, lvl, dur) {
    const s = ctx.createBufferSource(); s.buffer = noiseBuf;
    const bf = ctx.createBiquadFilter(); bf.type = type; bf.frequency.value = f;
    const g = ctx.createGain();
    g.gain.setValueAtTime(lvl, t); g.gain.exponentialRampToValueAtTime(0.001, t + dur);
    s.connect(bf); bf.connect(g); g.connect(filt);
    s.start(t, Math.random()); s.stop(t + dur + 0.02);
  }

  function schedule() {
    const s = STATIONS[st];
    const six = 60 / s.bpm / 4; // sixteenth
    while (next < ctx.currentTime + 0.25) {
      const swing = step % 2 ? six * 0.22 : 0;
      const t = next + swing;
      const chord = s.prog[bar % s.prog.length];
      if (step === 0) { keys(t, chord, six * 15); bass(t, chord[0], six * 6); }
      if (step === 10) bass(t, chord[0] + (bar % 2 ? 7 : 12), six * 4);
      if (step === 0 || step === 7 || (step === 10 && bar % 2)) kick(t);
      if (step === 4 || step === 12) noise(t, 1800, "bandpass", 0.25, 0.18);
      if (step % 2 === 0) noise(t, 7000, "highpass", step % 4 ? 0.04 : 0.07, 0.05);
      if (step === 14 && Math.random() < 0.4) noise(t, 7000, "highpass", 0.03, 0.04);
      next += six;
      step = (step + 1) % 16;
      if (step === 0) bar++;
    }
  }

  // ---------- UI ----------
  const el = document.getElementById("radio");
  const playBtn = el.querySelector("#rPlay");
  const title = el.querySelector("#rTitle");
  const vol = el.querySelector("#rVol");
  const cv = el.querySelector("canvas");
  const g2 = cv.getContext("2d");

  function label() {
    const s = STATIONS[st];
    title.textContent = s.name;
  }
  label();
  const fold = m => { el.classList.toggle("min", m); const b = el.querySelector("#rMin"); b.textContent = m ? "+" : "−"; b.setAttribute("aria-label", m ? "Unfold the radio" : "Fold the radio away"); };
  const small = matchMedia("(max-width: 1000px)");
  const place = () => fold(small.matches || !["", "#home"].includes(location.hash)); // open on the counter, folded elsewhere
  place(); addEventListener("hashchange", () => place());

  async function play() {
    try {
      if (!ctx) boot();
      await ctx.resume();
      on = true; next = ctx.currentTime + 0.05; t0 = next; step = 0;
      clearInterval(timer); timer = setInterval(schedule, 60);
      playBtn.textContent = "Stop";
      el.classList.add("live"); document.body.classList.add("playing");
    } catch (e) {
      title.textContent = "Your browser blocked audio";
    }
  }
  function stop() {
    on = false; clearInterval(timer);
    if (ctx) ctx.suspend();
    playBtn.textContent = "Play";
    el.classList.remove("live"); document.body.classList.remove("playing");
  }
  playBtn.addEventListener("click", () => (on ? stop() : play()));
  el.querySelector("#rNext").addEventListener("click", () => {
    st = (st + 1) % STATIONS.length; bar = 0; step = 0; label();
    if (ctx) { next = ctx.currentTime + 0.05; t0 = next; }
    if (!on) play();
  });
  vol.addEventListener("input", () => { if (master) master.gain.value = vol.value / 100; });
  el.querySelector("#rMin").addEventListener("click", () => fold(!el.classList.contains("min")));

  const data = new Uint8Array(64);
  (function draw() {
    const w = cv.width = cv.clientWidth, h = cv.height = cv.clientHeight;
    g2.fillStyle = "#17171a"; g2.fillRect(0, 0, w, h);
    if (analyser && on) analyser.getByteFrequencyData(data); else data.fill(0);
    const n = 14, bw = w / n;
    for (let i = 0; i < n; i++) {
      const v = (data[i + 2] || 0) / 255;
      const bh = Math.max(2, v * h);
      g2.fillStyle = window.orbitPalette?.pri || "#fff";
      g2.fillRect(i * bw + 1, h - bh, bw - 2, bh);
    }
    requestAnimationFrame(draw);
  })();

  // read by the 3D DJ so it dances in time
  const lv = new Uint8Array(64);
  window.orbitRadio = {
    on: () => on,
    bpm: () => STATIONS[st].bpm,
    beat: () => Math.max(0, (ctx.currentTime - t0) * STATIONS[st].bpm / 60),
    level: () => { analyser.getByteFrequencyData(lv); let s = 0; for (let i = 1; i < 20; i++) s += lv[i]; return Math.min(1, s / 19 / 180); }
  };

  // a filter sweep you can trigger from the page (used by glitch effects)
  window.orbitRadioWarble = () => {
    if (!ctx || !on) return;
    const t = ctx.currentTime;
    filt.frequency.cancelScheduledValues(t);
    filt.frequency.setValueAtTime(600, t);
    filt.frequency.exponentialRampToValueAtTime(2400, t + 0.6);
  };
}
