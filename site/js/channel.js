// The channel: half-hour shows worked out from the clock, cut into twelve-second clips.
// Everything on screen is our own writing, our own drawing, or a credited free photo.
{
  const O = window.ORBIT, $ = id => document.getElementById(id), esc = window.orbitDesk.esc;
  const reduce = matchMedia("(prefers-reduced-motion: reduce)").matches;
  const HALF = 18e5, CLIP = 12e3, R = O.reviews;
  const midnight = t => new Date(t).setHours(0, 0, 0, 0);
  const slotOf = t => Math.floor((t - midnight(t)) / HALF);
  const dayNo = t => Math.round((midnight(t) - new Date(t).getTimezoneOffset() * 6e4) / 864e5);
  const seedOf = t => dayNo(t) * 48 + slotOf(t);
  const showAt = t => O.lineup[(slotOf(t) + dayNo(t) * 5) % O.lineup.length];
  const pick = (a, n, s) => { a = a.slice(); const out = []; while (out.length < n && a.length) { s = (s * 48271 + 11) % 2147483647; out.push(a.splice(s % a.length, 1)[0]); } return out; };
  const year = r => (r.sub.match(/\b(19|20)\d\d\b/) || [""])[0];
  const clean = r => r.sub.replace(/ · /g, ", ");

  // ---------- machines playing themselves, 320 x 200, drawn from scratch ----------
  const DEMO = {
    bats: ["Bats", "The way they looked in 1972", (g, t, W, H) => {
      const tri = (v, m) => { v = v % (2 * m); return v < m ? v : 2 * m - v; }, x = 22 + tri(t * 118, W - 48), y = 8 + tri(t * 71, H - 22);
      g.fillStyle = "#0b0f0d"; g.fillRect(0, 0, W, H); g.fillStyle = "#dfe9e0"; for (let n = 0; n < 13; n++) g.fillRect(W / 2 - 1, n * 16 + 3, 3, 9);
      g.fillRect(14, Math.max(2, Math.min(H - 34, y - 14 + Math.sin(t * 3) * 7)), 6, 32); g.fillRect(W - 20, Math.max(2, Math.min(H - 34, y - 14 + Math.cos(t * 2.6) * 7)), 6, 32); g.fillRect(x, y, 6, 6);
      g.font = "700 30px 'Courier New',monospace"; g.textAlign = "center"; g.fillText(Math.floor(t / 7) % 11, W / 2 - 40, 34); g.fillText(Math.floor(t / 9) % 11, W / 2 + 40, 34);
    }],
    rocks: ["Drift", "Lines of light, about 1979", (g, t, W, H) => {
      g.fillStyle = "#04060a"; g.fillRect(0, 0, W, H); g.lineWidth = 1.5; g.shadowBlur = 6; g.strokeStyle = g.shadowColor = "#cfe6ff";
      for (let n = 0; n < 8; n++) { const q = 10 + (n * 7) % 19, x = ((n * 73 + t * (9 + n * 3) * (n % 2 ? 1 : -1)) % (W + 60) + W + 60) % (W + 60) - 30, y = ((n * 41 + t * (5 + n * 2)) % (H + 60)) - 30; g.beginPath(); for (let k = 0; k <= 9; k++) { const a = k / 9 * 6.283 + t * .3 * (n % 2 ? 1 : -1), d = q * (.75 + ((n * 13 + (k % 9) * 29) % 10) / 28); g[k ? "lineTo" : "moveTo"](x + Math.cos(a) * d, y + Math.sin(a) * d); } g.stroke(); }
      const a = Math.sin(t * .7) * 2.4, X = W / 2, Y = H / 2; g.save(); g.translate(X, Y); g.rotate(a); g.beginPath(); g.moveTo(0, -11); g.lineTo(8, 9); g.lineTo(0, 5); g.lineTo(-8, 9); g.closePath(); g.stroke(); g.restore();
      g.fillStyle = "#fff"; for (let k = 0; k < 4; k++) { const d = 16 + ((t * 130 + k * 34) % 136); g.fillRect(X + Math.sin(a) * d - 1, Y - Math.cos(a) * d - 1, 3, 3); } g.shadowBlur = 0;
    }],
    road: ["Coast road", "Stripes pretending to be depth, about 1986", (g, t, W, H, c) => {
      const hz = 84; g.fillStyle = "#f3835b"; g.fillRect(0, 0, W, hz); g.fillStyle = "#fbc36b"; g.fillRect(0, 48, W, 36); g.fillStyle = "#fff0b8"; g.beginPath(); g.arc(W / 2 + Math.sin(t * .35) * 60, 66, 21, 0, 7); g.fill();
      g.fillStyle = "#6a3d6f"; for (let n = -1; n < 9; n++) { const x = n * 52 - (Math.sin(t * .35) * 40 + 40) % 52; g.beginPath(); g.moveTo(x, hz); g.lineTo(x + 28, 58 + (n * 7 + 14) % 15); g.lineTo(x + 58, hz); g.fill(); }
      for (let y = hz; y < H; y++) { const z = 1 / ((y - hz + 1) / (H - hz)), s = Math.floor(z * 3 + t * 9) % 2, w = 150 / z, cx = W / 2 + Math.sin(t * .35) * 46 * (z - 1) * .5; g.fillStyle = s ? "#2e8f62" : "#277f56"; g.fillRect(0, y, W, 1); g.fillStyle = s ? "#fff" : "#d8344a"; g.fillRect(cx - w * 1.12, y, w * 2.24, 1); g.fillStyle = s ? "#4c4a58" : "#474553"; g.fillRect(cx - w, y, w * 2, 1); if (s) { g.fillStyle = "#fff"; g.fillRect(cx - w * .025, y, w * .05, 1); } }
      const X = W / 2 + Math.sin(t * .9) * 34, Y = 164 + Math.round(Math.sin(t * 22)); g.fillStyle = "#111"; g.fillRect(X - 25, Y + 14, 13, 9); g.fillRect(X + 12, Y + 14, 13, 9); g.fillStyle = c.pri; g.fillRect(X - 27, Y + 2, 54, 15); g.fillRect(X - 18, Y - 9, 36, 12); g.fillStyle = "#1c2634"; g.fillRect(X - 14, Y - 6, 28, 8); g.fillStyle = "#ff3b30"; g.fillRect(X - 24, Y + 6, 9, 5); g.fillRect(X + 15, Y + 6, 9, 5);
    }],
    hop: ["Crate and a dream", "Side on and full of holes, about 1990", (g, t, W, H, c) => {
      g.fillStyle = "#78bfe0"; g.fillRect(0, 0, W, H); g.fillStyle = "#e8f6fb"; for (let n = 0; n < 5; n++) { const x = ((n * 90 - t * 9) % 420 + 420) % 420 - 50; g.fillRect(x, 24 + n * 13 % 40, 44, 9); g.fillRect(x + 9, 17 + n * 13 % 40, 24, 8); }
      g.fillStyle = "#5fa37a"; for (let n = 0; n < 6; n++) { const x = ((n * 80 - t * 24) % 480 + 480) % 480 - 80; g.beginPath(); g.arc(x + 40, 168, 50, 3.14, 0); g.fill(); }
      const S = t * 74, tile = 20, hole = k => ((k % 23) + 23) % 23 > 19, box = k => k % 11 === 6 && !hole(k); for (let k = Math.floor(S / tile) - 1; k < (S + W) / tile + 1; k++) { const x = Math.round(k * tile - S); if (!hole(k)) { g.fillStyle = "#8b5a33"; g.fillRect(x, 164, tile, 40); g.fillStyle = "#4f9a4c"; g.fillRect(x, 160, tile, 7); g.fillStyle = "#74452a"; g.fillRect(x + 4, 176, 6, 5); } if (box(k)) { g.fillStyle = "#d79a4a"; g.fillRect(x, 140, tile, 20); g.strokeStyle = "#8b5a33"; g.lineWidth = 2; g.strokeRect(x + 1, 141, 18, 18); g.beginPath(); g.moveTo(x + 2, 142); g.lineTo(x + 18, 158); g.stroke(); } if (k % 5 === 2 && k % 11 !== 6) { const v = 112 + Math.sin(t * 4 + k) * 3; g.fillStyle = "#1c1a2c"; g.fillRect(x + 1, v - 6, 18, 12); g.fillStyle = c.pri; g.fillRect(x + 3, v - 4, 14, 4); g.fillStyle = "#fff"; g.fillRect(x + 5, v + 1, 3, 3); g.fillRect(x + 12, v + 1, 3, 3); } }
      const px = S + 90, near = o => { const k = Math.floor((px + o) / tile); return hole(k) || box(k); }; let j = 0; for (let o = -34; o <= 40; o += 2) if (near(o)) j = Math.max(j, Math.cos(Math.min(1, Math.abs(o) / 42) * 1.57) * 54);
      const y = 160 - j; g.fillStyle = "#e9edec"; g.fillRect(83, y - 20, 16, 13); g.fillRect(80, y - 36, 22, 14); g.fillStyle = "#1c1a2c"; g.fillRect(83, y - 32, 17, 7); g.fillRect(90, y - 42, 2, 6); g.fillStyle = c.pri; g.fillRect(90, y - 30, 3, 3); g.fillRect(95, y - 30, 3, 3); g.fillRect(88, y - 17, 6, 5); g.fillStyle = "#1c1a2c"; const f = j ? 3 : Math.round(Math.sin(t * 18) * 4); g.fillRect(84 + f, y - 7, 6, 7); g.fillRect(92 - f, y - 7, 6, 7);
    }],
    grid: ["Night flight", "One colour and a lot of maths, about 1984", (g, t, W, H) => {
      g.fillStyle = "#020a06"; g.fillRect(0, 0, W, H); g.strokeStyle = "#57f0a0"; g.lineWidth = 1; g.save(); g.translate(W / 2, H * .46); g.rotate(Math.sin(t * .5) * .2);
      const h = (x, z) => Math.max(0, Math.sin(x * 1.7 + z * .6) + Math.sin(z * 1.1) - .5) * 26 * Math.min(1, Math.abs(x) / 2.2), P = (x, z, d) => [x * 62 / d * 3.2, (58 - h(x, z)) / d * 3.2], z0 = t * 2.2, base = Math.floor(z0);
      for (let r = 13; r > 0; r--) { const z = base + r, d = z - z0 + .4; g.globalAlpha = Math.min(1, 3.2 / d); g.beginPath(); for (let x = -9; x <= 9; x++) { const [X, Y] = P(x, z, d); g[x > -9 ? "lineTo" : "moveTo"](X, Y); } g.stroke(); if (r > 1) { const e = d - 1; g.beginPath(); for (let x = -9; x <= 9; x++) { g.moveTo(...P(x, z, d)); g.lineTo(...P(x, z - 1, e)); } g.stroke(); } }
      g.restore(); g.globalAlpha = 1; g.strokeRect(W / 2 - 9, H / 2 - 9, 18, 18); g.fillStyle = "#57f0a0"; g.font = "11px 'Courier New',monospace"; g.textAlign = "left"; g.fillText("ALT " + (420 + Math.round(Math.sin(t * .8) * 60)), 14, 190); g.fillText("SPD 220", W - 66, 190);
    }]
  };

  // ---------- turn a show into clips ----------
  const say = (html, low, sub) => ({ html, low, sub });
  const cover = r => `<img data-cover="${R.indexOf(r)}" alt="" width="400" height="600">`;
  const tape = (r, text) => say(`<div class="c-tape">${cover(r)}<p>${esc(text)}</p></div>`, r.title, clean(r));
  const first = (p, n = 2) => { const s = p.match(/[^.!?]+[.!?]+(?:\s|$)/g) || [p]; let out = ""; for (const x of s.slice(0, n)) if ((out + x).length < 205) out += x; return (out || s[0]).trim(); };
  const photo = (p, text) => say(`<div class="c-photo"><img src="${esc(p.src)}" alt="${esc(p.name)}"><p>${esc(text || p.name)}</p></div>`, p.name + ", " + p.year, `Photo: ${p.by}, ${p.lic}`);
  const pic = (e, h) => { const p = O.photos.find(x => x.key === e.pics?.[h]); return p ? [photo(p)] : []; };
  const demo = k => ({ demo: k, html: `<canvas width="320" height="200" role="img" aria-label="${esc(DEMO[k][0])}, a drawn demonstration"></canvas>`, low: DEMO[k][0], sub: DEMO[k][1] + ". Our own demo, not footage" });
  const make = {
    long(s) { const e = O.essays[s % O.essays.length]; return { title: e.title, clips: window.orbitChapters(e.body).flatMap((c, i) => [say(`<div class="c-chap"><b>${i + 1}</b><h4>${esc(c.h)}</h4></div>`, e.title, "By " + e.by.toLowerCase()), ...pic(e, c.h), ...c.p.map(p => say(`<p class="c-say">${esc(first(p))}</p>`, c.h, e.title))]), more: `<a href="#essay-${e.id}">Read the whole essay</a>` }; },
    second(s) { const rs = pick(R, 3, s); return { title: rs.map(r => r.title).join(", "), clips: rs.flatMap(r => [tape(r, r.verdict), ...r.body.map(b => tape(r, first(b))), say(`<div class="c-score"><b>${esc(r.score)}</b><span>out of 10</span></div>`, r.title, clean(r))]), more: `<a href="#reviews">Find them on the shelf</a>` }; },
    nine(s) {
      const by = f => R.slice().sort(f), sc = (a, b) => b.score - a.score;
      const L = [["Our nine best games", by(sc).filter(r => r.kind === "game")], ["Our nine best anime", by(sc).filter(r => r.kind === "anime")], ["The nine oldest boxes in the shop", by((a, b) => year(a) - year(b))], ["Nine from the nineties", by(sc).filter(r => year(r)[2] === "9")]];
      const [t, a] = L[s % L.length]; return { title: t, clips: a.slice(0, 9).reverse().map((r, i, q) => say(`<div class="c-nine"><b>${q.length - i}</b>${cover(r)}<p>${esc(r.verdict)}</p></div>`, r.title, clean(r))), more: `<a href="#boards" data-board="a">Tell us we're wrong</a>` };
    },
    up(s) { return { title: "Six codes to write on your hand", clips: pick(O.codes, 6, s).flatMap(([g, sys, code, does]) => [say(`<div class="c-code"><h4>${esc(g)}</h4><p>${esc(code)}</p></div>`, g, sys), say(`<p class="c-say">${esc(does)}</p>`, g, code)]), more: `<a href="#boards" data-board="rt">Leave yours on /rt/</a>` }; },
    demo(s) { return { title: "Five machines, no players", clips: pick(Object.keys(DEMO), 5, s).flatMap(k => [demo(k), demo(k)]), more: `<a href="#boards" data-board="ac">Talk arcades on /ac/</a>` }; },
    parts(s) { const p = O.photos; return { title: "Boxes from the back shelf", clips: pick(p, 6, s).flatMap(x => [photo(x), photo(x, x.note)]), more: `<a href="#rules">Photo credits</a>` }; }
  };
  const kind = t => { const k = showAt(t); return k === "parts" && !O.photos.length ? "demo" : k; };
  const build = (k, seed) => { const s = O.shows[k], m = make[k](seed); return { k, ...m, name: s.name, what: s.what, clips: [say(`<div class="c-title"><h4>${esc(s.name)}</h4><p>${esc(m.title)}</p></div>`, "", ""), ...m.clips] }; };

  // ---------- the set ----------
  const scr = $("tvScreen"), low = $("tvLow");
  let demoAt = 3000, demoFor = "", live = true, held = false, cur = null, at = 0, since = 0, slot = -1, shown = "", raf = 0;
  const open = () => document.body.dataset.view === "channel" && !document.hidden;
  function draw() {
    cancelAnimationFrame(raf);
    const c = cur.clips[at], key = slot + cur.k + at + live; if (key === shown) { if (c.demo) spin(c); return; } shown = key;
    scr.className = "clip k-" + cur.k + " n" + at % 3; scr.innerHTML = c.html; window.orbitFill(scr);
    void scr.offsetWidth; scr.classList.add("cut");
    low.hidden = !c.low; low.classList.toggle("brief", !!c.demo); low.innerHTML = `<b>${esc(c.low)}</b><span>${esc(c.sub)}</span>`;
    $("tvName").textContent = cur.name; $("tvEp").textContent = cur.title; $("tvWhat").innerHTML = `${esc(cur.what)} ${cur.more}`;
    $("tvPos").textContent = `Clip ${at + 1} of ${cur.clips.length}`; $("tvLive").hidden = live; $("tvState").textContent = live ? "On now" : "Off schedule";
    if (c.demo) spin(c);
  }
  function spin(c) {
    const cv = scr.querySelector("canvas"), g = cv.getContext("2d"), f = DEMO[c.demo][2], pal = window.orbitPalette || { pri: "#fff200" };
    if (demoFor !== shown) { demoFor = shown; demoAt = 3000; } let last = performance.now();
    const go = t => { if (!cv.isConnected || !open()) return; demoAt += Math.min(100, Math.max(0, t - last)); last = t; g.save(); f(g, demoAt / 1000, 320, 200, pal); g.restore(); if (!reduce && !held) raf = requestAnimationFrame(go); }; go(performance.now());
  }
  function tick(force) {
    const now = Date.now(), n = seedOf(now);
    if (live && (n !== slot || !cur)) { slot = n; cur = build(kind(now), n); guide(); strip(); }
    if (live && !held) at = Math.floor(((now - midnight(now)) % HALF) / CLIP) % cur.clips.length;
    else if (!live && !held && now - since > CLIP) { at = (at + 1) % cur.clips.length; since = now; }
    if (open() || force) draw();
  }
  const step = d => { live = false; at = (at + d + cur.clips.length) % cur.clips.length; since = Date.now(); draw(); };
  $("tvNext").addEventListener("click", () => step(1)); $("tvPrev").addEventListener("click", () => step(-1));
  const hold = q => { held = q; $("tvHold").textContent = q ? "Play" : "Pause"; if (q) live = false; since = Date.now(); draw(); };
  $("tvHold").addEventListener("click", () => hold(!held));
  $("tvLive").addEventListener("click", () => { held = false; $("tvHold").textContent = "Pause"; live = true; cur = null; tick(true); });
  $("tvFull").addEventListener("click", () => { try { (document.fullscreenElement ? document.exitFullscreen() : $("tv").requestFullscreen())?.catch?.(() => {}); } catch {} });
  $("tvGuide").addEventListener("click", e => { const b = e.target.closest("[data-t]"); if (!b) return; const t = +b.dataset.t; live = seedOf(t) === seedOf(Date.now()); cur = build(kind(t), seedOf(t)); slot = live ? seedOf(t) : slot; at = 0; since = Date.now(); held = false; $("tvHold").textContent = "Pause"; shown = ""; tick(true); window.orbitGlitch?.(); $("tv").scrollIntoView({ block: "center" }); });

  // ---------- listings ----------
  const hm = t => { const d = new Date(t), h = d.getHours(); return `${h % 12 || 12}:${String(d.getMinutes()).padStart(2, "0")}${h < 12 ? "am" : "pm"}`; };
  function guide() {
    const now = Date.now(), s0 = midnight(now) + slotOf(now) * HALF;
    $("tvGuide").innerHTML = Array.from({ length: 12 }, (_, i) => { const t = s0 + i * HALF, k = kind(t), p = make[k](seedOf(t)); return `<li${i ? "" : ' class="now"'}><button data-t="${t}"><time>${hm(t)}</time><span><b>${esc(O.shows[k].name)}</b>${esc(p.title)}</span><em>${i ? "Watch early" : "On now"}</em></button></li>`; }).join("");
  }
  function strip() { const n = Date.now() + HALF; $("onNow").innerHTML = `<div class="wrap"><b>On the channel now</b><a href="#channel">${esc(cur.name)}: ${esc(cur.title)}</a><span>Next: ${esc(O.shows[kind(n)].name)}</span></div>`; }
  $("showList").innerHTML = Object.entries(O.shows).filter(([k]) => k !== "parts" || O.photos.length).map(([, s]) => `<li><b>${esc(s.name)}</b>${esc(s.what)}</li>`).join("");
  $("photoCredits").innerHTML = O.photos.map(p => `<li>${esc(p.name)}: ${esc(p.by)}, ${p.licurl ? `<a href="${esc(p.licurl)}" target="_blank" rel="noopener">${esc(p.lic)}</a>` : esc(p.lic)}, <a href="${esc(p.page)}" target="_blank" rel="noopener">original at Wikimedia Commons</a></li>`).join("") || "<li>There are no photos on the site yet. Every picture you see is our own drawing.</li>";
  tick(true); setInterval(tick, 500);
  addEventListener("hashchange", () => setTimeout(() => { shown = ""; tick(); }, 400));
}
