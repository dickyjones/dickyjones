// 2AM ORBIT: routing, rendering and the late-night effects.
{
  const O = window.ORBIT;
  const $ = id => document.getElementById(id);
  const esc = s => String(s ?? "").replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  const reduce = matchMedia("(prefers-reduced-motion: reduce)").matches;
  const store = {
    get(k, d) { try { return JSON.parse(localStorage.getItem(k)) ?? d; } catch { return d; } },
    set(k, v) { try { localStorage.setItem(k, JSON.stringify(v)); } catch {} }
  };

  // ---------- routing on the hash ----------
  const views = ["home", "reviews", "news", "boards", "creator"];
  function route() {
    const v = views.includes(location.hash.slice(1)) ? location.hash.slice(1) : "home";
    document.querySelectorAll("section.view").forEach(s => s.classList.toggle("on", s.id === v));
    document.querySelectorAll("nav.main a").forEach(a => a.classList.toggle("on", a.getAttribute("href") === "#" + v));
    if (location.hash) document.querySelector("nav.main").scrollIntoView({ block: "start" });
    glitch();
  }
  addEventListener("hashchange", route);

  // ---------- ticker, clock, hits ----------
  $("ticker").textContent = O.ticker + " " + O.ticker;
  const pad = n => String(n).padStart(2, "0");
  setInterval(() => { const d = new Date(); $("clock").textContent = `${pad(d.getHours())}:${pad(d.getMinutes())}:${pad(d.getSeconds())}`; }, 1000);
  const hits = store.get("orbit.hits", 0) + 1; store.set("orbit.hits", hits);
  $("hits").textContent = String(hits).padStart(6, "0");

  // ---------- host monitor ----------
  const stars = $("stars");
  stars.innerHTML = Array.from({ length: 50 }, () =>
    `<circle cx="${(Math.random() * 320).toFixed(1)}" cy="${(Math.random() * 120).toFixed(1)}" r="${(Math.random() * 1.2 + .2).toFixed(2)}" opacity="${(Math.random() * .8 + .2).toFixed(2)}"/>`).join("");
  $("lights").innerHTML = Array.from({ length: 14 }, (_, i) =>
    `<rect class="lt" x="${18 + i * 21}" y="${200 + (i % 3) * 10}" width="8" height="4" fill="${["#19e6d0", "#ff2e88", "#ffe14a", "#7dff6a"][i % 4]}"/>`).join("");
  let line = 0;
  function speak() {
    const text = O.hostLines[line++ % O.hostLines.length];
    const say = $("say"); let i = 0;
    say.textContent = "";
    const t = setInterval(() => {
      say.textContent = "> " + text.slice(0, ++i);
      if (i >= text.length) clearInterval(t);
    }, reduce ? 0 : 34);
  }
  speak(); setInterval(speak, 7000);
  setInterval(() => {
    document.querySelectorAll(".lt").forEach(l => (l.style.opacity = Math.random() > .4 ? 1 : .15));
    document.querySelectorAll("#bot .eq").forEach(l => (l.style.opacity = Math.random() > .3 ? 1 : .2));
    const blink = Math.random() < .12;
    for (const e of ["eyeL", "eyeR"]) $(e).setAttribute("height", blink ? 1 : 8);
  }, 300);

  // ---------- bumps ----------
  let bi = Math.floor(Math.random() * O.bumps.length);
  function bump(el) {
    const p = el.querySelector("p");
    p.style.opacity = 0;
    setTimeout(() => { p.innerHTML = esc(O.bumps[bi++ % O.bumps.length]).replace(/\n/g, "<br>"); p.style.opacity = 1; }, reduce ? 0 : 500);
  }
  for (const id of ["bump", "bump2"]) { const el = $(id); bump(el); el.addEventListener("click", () => bump(el)); }
  setInterval(() => { bump($("bump")); bump($("bump2")); }, 9000);

  // ---------- review cover art: small generated posters ----------
  function art(r) {
    const [bg, fg, ac] = r.c;
    let g = "";
    const rnd = (a, b) => a + Math.random() * (b - a);
    switch (r.motif) {
      case "snow": g = `<rect y="70" width="320" height="110" fill="${fg}" opacity=".15"/><path d="M0 120 L60 70 L110 110 L170 50 L230 105 L320 60 L320 180 L0 180Z" fill="#000" opacity=".6"/>` + Array.from({ length: 60 }, () => `<circle cx="${rnd(0, 320)}" cy="${rnd(0, 180)}" r="${rnd(.5, 2)}" fill="${fg}"/>`).join(""); break;
      case "moon": g = `<circle cx="210" cy="70" r="46" fill="${fg}"/><circle cx="228" cy="58" r="44" fill="${bg}"/><path d="M0 150 Q80 120 160 150 T320 150 V180 H0Z" fill="${ac}" opacity=".5"/>`; break;
      case "spiral": g = Array.from({ length: 12 }, (_, i) => `<circle cx="160" cy="90" r="${8 + i * 12}" fill="none" stroke="${i % 2 ? fg : ac}" stroke-width="5" stroke-dasharray="${20 + i * 6} 14" transform="rotate(${i * 17} 160 90)"/>`).join(""); break;
      case "burst": g = Array.from({ length: 18 }, (_, i) => `<path d="M160 90 L${160 + 260 * Math.cos(i / 18 * 6.283)} ${90 + 260 * Math.sin(i / 18 * 6.283)} L${160 + 260 * Math.cos((i + .5) / 18 * 6.283)} ${90 + 260 * Math.sin((i + .5) / 18 * 6.283)}Z" fill="${i % 2 ? fg : ac}" opacity=".8"/>`).join("") + `<circle cx="160" cy="90" r="26" fill="${bg}"/>`; break;
      case "wave": g = Array.from({ length: 8 }, (_, i) => `<path d="M0 ${40 + i * 16} Q40 ${20 + i * 16} 80 ${40 + i * 16} T160 ${40 + i * 16} T240 ${40 + i * 16} T320 ${40 + i * 16}" fill="none" stroke="${i % 2 ? fg : ac}" stroke-width="3"/>`).join(""); break;
      case "grid": g = Array.from({ length: 12 }, (_, i) => `<line x1="${160 + (i - 6) * 10}" y1="90" x2="${160 + (i - 6) * 70}" y2="180" stroke="${fg}" stroke-width="1"/>`).join("") + Array.from({ length: 6 }, (_, i) => `<line x1="0" y1="${92 + i * i * 3}" x2="320" y2="${92 + i * i * 3}" stroke="${fg}"/>`).join("") + `<circle cx="160" cy="70" r="30" fill="${ac}"/>`; break;
      case "halo": g = `<ellipse cx="160" cy="60" rx="54" ry="14" fill="none" stroke="${fg}" stroke-width="6"/><path d="M160 80 Q100 100 60 170 M160 80 Q220 100 260 170" stroke="${ac}" stroke-width="22" fill="none" opacity=".6"/><rect y="150" width="320" height="30" fill="#000" opacity=".4"/>`; break;
      case "pillar": g = `<rect x="148" y="0" width="24" height="180" fill="${fg}" opacity=".85"/><rect x="138" y="0" width="44" height="180" fill="${fg}" opacity=".2"/>` + Array.from({ length: 9 }, (_, i) => `<rect x="${i * 36}" y="${110 + (i % 3) * 14}" width="30" height="80" fill="#000"/>`).join(""); break;
      case "road": g = `<path d="M150 70 L170 70 L320 180 L0 180Z" fill="#000" opacity=".55"/><line x1="160" y1="72" x2="160" y2="180" stroke="${fg}" stroke-width="3" stroke-dasharray="10 10"/><circle cx="160" cy="58" r="20" fill="${ac}"/>`; break;
      case "rain": g = Array.from({ length: 70 }, () => { const x = rnd(0, 330), y = rnd(-20, 180); return `<line x1="${x}" y1="${y}" x2="${x - 6}" y2="${y + 22}" stroke="${fg}" opacity=".6"/>`; }).join("") + `<rect x="120" y="50" width="80" height="130" fill="#000"/><rect x="132" y="66" width="10" height="10" fill="${ac}"/>`; break;
      case "wires": g = `<line x1="0" y1="20" x2="320" y2="20" stroke="#000" stroke-width="10"/>` + Array.from({ length: 5 }, (_, i) => `<path d="M0 ${40 + i * 12} Q160 ${80 + i * 18} 320 ${40 + i * 12}" stroke="${fg}" fill="none" stroke-width="1.5"/>`).join("") + `<rect x="230" y="20" width="14" height="160" fill="#000"/><circle cx="80" cy="140" r="18" fill="${ac}"/>`; break;
    }
    return `<svg viewBox="0 0 320 180" preserveAspectRatio="xMidYMid slice" aria-hidden="true"><rect width="320" height="180" fill="${bg}"/>${g}
      <rect width="320" height="180" fill="url(#scan)"/>
      <text x="12" y="26" font-family="Press Start 2P, monospace" font-size="9" fill="${fg}">${r.kind === "game" ? "GAME" : "ANIME"}</text></svg>`;
  }
  // shared scanline pattern for the covers
  document.body.insertAdjacentHTML("beforeend", `<svg width="0" height="0" style="position:absolute"><defs><pattern id="scan" width="4" height="4" patternUnits="userSpaceOnUse"><rect width="4" height="2" fill="#000" opacity=".18"/></pattern></defs></svg>`);

  function revCard(r) {
    return `<article class="rev">
      <div class="art">${art(r)}<span class="score">${esc(r.score)}</span></div>
      <div class="meta">
        <h3>${esc(r.title)}</h3>
        <div class="small">${esc(r.sub)}</div>
        <p class="verdict">${esc(r.verdict)}</p>
        <div>${r.tags.map((t, i) => `<span class="tag${i % 3 === 1 ? " m" : i % 3 === 2 ? " y" : ""}">${esc(t)}</span>`).join("")}</div>
        <details><summary>READ FULL REVIEW ▸</summary>${r.body.map(p => `<p>${esc(p)}</p>`).join("")}</details>
      </div>
    </article>`;
  }
  let filter = "all";
  function renderReviews() {
    $("revList").innerHTML = O.reviews.filter(r => filter === "all" || r.kind === filter).map(revCard).join("");
    document.querySelectorAll("#revFilter button").forEach(b => b.setAttribute("aria-pressed", b.dataset.f === filter));
  }
  $("revFilter").addEventListener("click", e => { const f = e.target.closest("button")?.dataset.f; if (f) { filter = f; renderReviews(); glitch(); } });
  renderReviews();

  // featured review rotates daily
  const day = Math.floor(Date.now() / 864e5);
  const fr = O.reviews[day % O.reviews.length];
  $("featured").innerHTML = `<div class="revs" style="grid-template-columns:minmax(0,1fr)">${revCard(fr)}</div>`;

  // ---------- news ----------
  const fmt = s => { const [y, m, d] = s.split("-"); return `${m}.${d}.${y}`; };
  const newsItem = n => `<div class="news-item"><time datetime="${esc(n.date)}">${fmt(n.date)}</time> <span class="tag y">${esc(n.tag)}</span><h3>${esc(n.title)}</h3><p>${esc(n.body)}</p></div>`;
  $("newsList").innerHTML = O.news.map(newsItem).join("");
  $("homeNews").innerHTML = O.news.slice(0, 3).map(newsItem).join("") + `<a href="#news">all dispatches ▸</a>`;

  // ---------- home sidebar ----------
  $("homeBoards").innerHTML = O.boards.map(b => `<p style="margin:0 0 10px"><a href="#boards" data-board="${b.id}"><b>${esc(b.name)}</b></a><br><span class="small">${esc(b.desc)}</span></p>`).join("");
  $("homeBoards").addEventListener("click", e => {
    const b = e.target.closest("a")?.dataset.board;
    if (b) setTimeout(() => document.querySelector(`#boardTabs button[data-b="${b}"]`)?.click(), 0);
  });
  $("sched").innerHTML = [
    ["11:00p", "import hour: ps1 discs"], ["12:00a", "quiet anime block"], ["01:00a", "board check-in"],
    ["02:00a", "lofi radio, lights off"], ["03:00a", "static. go to bed."]
  ].map(([t, s]) => `<tr><td style="color:var(--sun);padding:4px 10px 4px 0;white-space:nowrap">${t}</td><td>${s}</td></tr>`).join("");

  // ---------- creator of the week ----------
  const c = O.creatorOfWeek;
  const avatar = `<svg viewBox="0 0 16 16" shape-rendering="crispEdges" aria-hidden="true">${
    ["0000000000000000", "0000033333300000", "0000333333330000", "0003311111133000", "0003112112113000", "0003111111113000", "0000311221130000", "0000031111300000",
     "0000444444440000", "0004444554444000", "0044444554444400", "0044444444444400", "0044244444424400", "0000444444440000", "0000440000440000", "0000000000000000"]
      .map((row, y) => [...row].map((v, x) => v === "0" ? "" : `<rect x="${x}" y="${y}" width="1" height="1" fill="${["", "#ffd7b5", "#000", "#ff2e88", "#19e6d0", "#ffe14a"][v]}"/>`).join("")).join("")}</svg>`;
  const card = `${avatar}<div class="who">@${esc(c.handle)}</div><div>${esc(c.craft)}</div><p>${esc(c.why)}</p>
    <div class="stamp">✓ ${esc(c.permission).toUpperCase()}</div>
    <div class="small">nominated by ${esc(c.submittedBy)} · example entry</div>`;
  $("cotwCard").innerHTML = card;
  $("homeCotw").innerHTML = `<div style="text-align:center">${avatar.replace("<svg", '<svg style="width:96px;border:2px solid #000;background:#000"')}<div style="font:12px var(--pixel);color:var(--sun);margin:8px 0">@${esc(c.handle)}</div><div class="small">${esc(c.craft)}</div><p><a href="#creator">nominate someone ▸</a></p></div>`;
  $("hall").innerHTML = O.hall.map(h => `<div><span class="tag">${esc(h.week)}</span><br><b>@${esc(h.handle)}</b><br><span class="small">${esc(h.craft)}</span></div>`).join("");

  // nominations: shared queue in the artifact database when available, else this browser
  const MKEY = "orbit.noms.v1";
  function renderMine() {
    const mine = store.get(MKEY, []);
    $("myQueue").innerHTML = mine.length
      ? mine.slice().reverse().map(n => `<li><b>@${esc(n.handle)}</b> · ${esc(n.craft)}<br><span class="small">${esc(n.status)} · sent ${esc(new Date(n.ts).toLocaleDateString())}</span></li>`).join("")
      : `<li class="small">Nothing yet. Your nominations show up here while they wait for review.</li>`;
  }
  renderMine();
  $("subForm").addEventListener("submit", async e => {
    e.preventDefault();
    const v = id => $(id).value.trim();
    const link = v("sLink");
    if (!/^https:\/\//i.test(link)) { $("sStatus").textContent = "link has to start with https://"; return; }
    if (!$("sCredit").checked || !$("sPerm").checked) { $("sStatus").textContent = "credit and permission are both required."; return; }
    const n = {
      id: Date.now().toString(36) + Math.random().toString(36).slice(2, 6),
      handle: v("sHandle").replace(/^@/, ""), link, craft: v("sCraft"), why: v("sWhy"),
      permission: v("sProof"), by: v("sBy") || "Anonymous", ts: Date.now(), status: "pending review"
    };
    let where = "saved on this device";
    try {
      const db = await window.claude?.use?.("db");
      if (db) { await db.doc("submissions/" + n.id).set(n); where = "sent to the mod queue"; }
    } catch { where = "saved on this device (couldn't reach the queue)"; }
    const mine = store.get(MKEY, []); mine.push(n); store.set(MKEY, mine);
    renderMine();
    e.target.reset();
    $("sStatus").textContent = `got it, ${where}. thanks for crediting them.`;
    glitch();
  });

  // ---------- effects ----------
  function glitch() {
    if (reduce) return;
    document.body.classList.remove("tearing"); void document.body.offsetWidth;
    document.body.classList.add("tearing");
    window.orbitRadioWarble?.();
  }
  if (!reduce) {
    setInterval(() => { if (Math.random() < .35) glitch(); }, 6000);

    // VHS noise
    const cv = $("noise"), g = cv.getContext("2d");
    cv.width = 160; cv.height = 90;
    const img = g.createImageData(160, 90);
    let f = 0;
    (function noise() {
      if (f++ % 3 === 0) {
        for (let i = 0; i < img.data.length; i += 4) { const v = Math.random() * 255; img.data[i] = img.data[i + 1] = img.data[i + 2] = v; img.data[i + 3] = 255; }
        g.putImageData(img, 0, 0);
      }
      requestAnimationFrame(noise);
    })();

    // cursor trail
    const trail = $("trail");
    let last = 0;
    addEventListener("pointermove", e => {
      if (e.pointerType !== "mouse" || performance.now() - last < 30) return;
      last = performance.now();
      const i = document.createElement("i");
      i.style.left = e.clientX + "px"; i.style.top = e.clientY + "px";
      i.style.background = Math.random() > .5 ? "#19e6d0" : "#ff2e88";
      trail.appendChild(i);
      requestAnimationFrame(() => { i.style.opacity = 0; i.style.transform = "translateY(12px) scale(.3)"; });
      setTimeout(() => i.remove(), 520);
    });
  }

  route();
}
