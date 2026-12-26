// 2AM ORBIT: sections, news, bumps, creator of the week and the tracking glitch.
{
  const O = window.ORBIT;
  const $ = id => document.getElementById(id);
  const esc = s => String(s ?? "").replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  const reduce = matchMedia("(prefers-reduced-motion: reduce)").matches;
  const store = {
    get(k, d) { try { return JSON.parse(localStorage.getItem(k)) ?? d; } catch { return d; } },
    set(k, v) { try { localStorage.setItem(k, JSON.stringify(v)); } catch {} }
  };

  // ---------- sections live on the hash and behave like channels ----------
  const views = ["home", "channel", "reviews", "essays", "news", "boards", "creator"], back = ["rules", "backroom"];
  let first = true, osdT;
  function show(v) {
    document.body.dataset.view = v;
    document.querySelectorAll("section.view").forEach(s => s.classList.toggle("on", s.id === "v-" + v));
    document.querySelectorAll("nav.main a").forEach(a => {
      const on = a.getAttribute("href") === "#" + v;
      a.classList.toggle("on", on); on ? a.setAttribute("aria-current", "page") : a.removeAttribute("aria-current");
    });
    scrollTo(0, 0);
  }
  function route() {
    const h = location.hash.slice(1), v = views.includes(h) || back.includes(h) ? h : h.startsWith("essay-") ? "essays" : "home";
    if (!first && v === document.body.dataset.view) return;
    if (!first && !reduce && document.startViewTransition) document.startViewTransition(() => show(v)); else show(v);
    if (!first) {
      $("osd").textContent = back.includes(v) ? "AV" : "CH " + (views.indexOf(v) + 1); $("osd").classList.add("on");
      clearTimeout(osdT); osdT = setTimeout(() => $("osd").classList.remove("on"), 1800);
    }
    first = false;
  }
  addEventListener("hashchange", route);
  addEventListener("keydown", e => {
    if (e.target.closest?.("input,textarea,select,dialog") || e.metaKey || e.ctrlKey || e.altKey) return;
    const n = +e.key; if (n >= 1 && n <= views.length) location.hash = views[n - 1];
  });
  // links that open a particular board
  document.addEventListener("click", e => {
    const b = e.target.closest("a[data-board]")?.dataset.board;
    if (b) document.querySelector(`#boardTabs button[data-b="${b}"]`)?.click();
  });

  // ---------- clock and visit count ----------
  const clock = () => { const d = new Date(), h = d.getHours(); $("clock").textContent = `${h % 12 || 12}:${String(d.getMinutes()).padStart(2, "0")}${h < 12 ? "am" : "pm"}`; };
  clock(); setInterval(clock, 5000);
  const hits = store.get("orbit.hits", 0) + 1; store.set("orbit.hits", hits);
  $("hits").textContent = String(hits).padStart(6, "0");

  // ---------- Vektor's lines, as subtitles ----------
  let line = 0;
  const speak = () => {
    $("say").textContent = O.hostLines[line++ % O.hostLines.length];
    setTimeout(() => { $("say").textContent = ""; }, 5200);
  };
  speak(); setInterval(speak, 8000);

  // ---------- bumps ----------
  let bi = Math.floor(Math.random() * O.bumps.length);
  const bump = () => { $("bump").firstElementChild.textContent = O.bumps[bi++ % O.bumps.length]; };
  bump(); $("bump").addEventListener("click", bump);

  // ---------- news ----------
  const day = s => new Date(s + "T12:00").toLocaleDateString("en-GB", { day: "numeric", month: "long", year: "numeric" });
  const source = n => n.url ? `<p><a href="${esc(n.url)}" target="_blank" rel="noopener">Read it at ${esc(n.src)}</a></p>` : "";
  $("newsList").innerHTML = O.news.map((n, i) => `<article class="flyer ${["lead c2", "wide", "full c1", "", "c3", "c2"][i % 6]}" style="--t:${[-.8, 1.1, -.3, 1.4, -1.2, .7][i % 6]}deg">
      <p class="small">${esc(n.tag)}, <time datetime="${esc(n.date)}">${day(n.date)}</time></p><h3>${esc(n.title)}</h3><p>${esc(n.body)}</p>${source(n)}</article>`).join("");
  $("homeNews").innerHTML = O.news.slice(0, 3).map(n => `<article class="item"><h3>${esc(n.title)}</h3><p>${esc(n.body.split(". ").slice(0, 2).join(". ").replace(/\.?$/, "."))}</p>${source(n)}</article>`).join("");
  $("homeBoards").innerHTML = O.boards.map(b => `<a href="#boards" data-board="${b.id}"><b>/${b.id}/</b><span>${esc(b.desc)}</span></a>`).join("");

  // ---------- creator of the week ----------
  const c = O.creatorOfWeek;
  // photo-booth portrait, 16 x 20 pixels
  const px = ["................", "................", ".....KKKKKK.....", "...KKHHHHHHKK...", "..KHHHHHHHHHHK..", "..KHHHHHHHHHHK..", ".KHHHSHHHSSHHHK.", ".KHHSSSSSSSSHHK.", ".KHHSKSSSSKSHHK.", ".KHHSKSSSSKSHHK.", ".KHHSSSSSSSSHHK.", ".KHHKSSKKSSKHHK.", "..KHHKSSSSKHHK..", "...KKKKSSKKKK...", "...KWWKSSKWWK...", "..KWWWWKKWWWWK..", ".KWWWWWWWWWWWWK.", ".KWWKWWWWWWKWWK.", ".KWWKWWWWWWKWWK.", ".KWWKWWWWWWKWWK."];
  const tone = { K: "var(--ink)", H: "var(--wall)", S: "#f6cfa8", W: "#fff" };
  const face = `<svg class="face" viewBox="0 0 16 20" shape-rendering="crispEdges" aria-hidden="true">${px.map((r, y) => [...r].map((v, x) => tone[v] ? `<rect x="${x}" y="${y}" width="1.02" height="1.02" style="fill:${tone[v]}"/>` : "").join("")).join("")}</svg>`;
  const card = `<div class="top"><span>2AM ORBIT</span><span lang="ja">会員証</span></div>
    <div class="mid">${face}<div><div class="who">${esc(c.handle)}</div><p>${esc(c.craft)}.</p><p class="sig">${esc(c.why)}</p></div></div><div class="bars"></div>`;
  $("cotwCard").innerHTML = card;
  $("homeCotw").innerHTML = `<div class="member">${card}</div><div><h2>Creator of the week</h2>
    <p>Every week we put one lesser-known creator on the counter. This card is an example. The next one could be somebody you know, as long as they say yes and get the credit.</p><a class="btn" href="#creator">Nominate someone</a></div>`;
  $("hall").innerHTML = O.hall.map(h => `<li><b>${esc(h.handle)}</b><br>${esc(h.craft[0].toUpperCase() + h.craft.slice(1))}</li>`).join("");

  // nominations: shared queue in the artifact database when available, else this browser
  const MKEY = "orbit.noms.v1";
  const D = window.orbitDesk, said = { device: "saved on this device only", pending: "waiting to be read", "pending review": "saved on this device", approved: "approved", declined: "not this time" };
  let sent = [];
  function renderMine() {
    const mine = [...store.get(MKEY, []), ...sent];
    $("myQueue").innerHTML = mine.length
      ? mine.slice().reverse().map(n => `<li><b>${esc(n.handle)}</b>, ${esc(n.craft)}<br><span class="small">Sent ${esc(new Date(n.ts).toLocaleDateString())}, ${esc(said[n.status] || n.status)}</span></li>`).join("")
      : `<li>None yet. They'll be listed here while they wait for review.</li>`;
  }
  D.mine("nom", a => { sent = a; renderMine(); });
  $("subForm").addEventListener("submit", async e => {
    e.preventDefault();
    const v = id => $(id).value.trim();
    const link = v("sLink");
    if (!/^https:\/\//i.test(link)) { $("sStatus").textContent = "The link has to start with https://"; return; }
    if (!$("sCredit").checked || !$("sPerm").checked) { $("sStatus").textContent = "Tick both boxes. Credit and permission are required."; return; }
    if (!D.agree(e.target)) { $("sStatus").textContent = "Tick the box about your age and the house rules."; return; }
    const n = {
      id: D.newId(),
      handle: v("sHandle").replace(/^@/, ""), link, craft: v("sCraft"), why: v("sWhy"),
      permission: v("sProof"), by: v("sBy") || "Anonymous", ts: Date.now(), status: "pending"
    };
    try {
      const r = await D.send("nom", n);
      if (r === "device") { sent = D.local.list("nom"); renderMine(); }
      e.target.reset();
      $("sStatus").textContent = r === "sent" ? "Sent. Only you and the shop owner can see it." : "This copy of the site has no desk to send to, so it's only saved on this device.";
    } catch (err) { $("sStatus").textContent = "That didn't send, and your answers are still here. " + (err?.message || ""); }
  });

  // ---------- tracking slip, now and then ----------
  window.orbitGlitch = () => {
    if (reduce) return;
    document.body.classList.remove("tearing"); void document.body.offsetWidth; document.body.classList.add("tearing");
    window.orbitSlip = performance.now(); // the 3D window tears at the same moment
    setTimeout(() => document.body.classList.remove("tearing"), 400);
    window.orbitRadioWarble?.();
  };
  if (!reduce) setInterval(() => { if (!document.hidden && Math.random() < .5) window.orbitGlitch(); }, 11000);

  // ---------- print grain on the flat colours: one still tile ----------
  const nc = document.createElement("canvas"); nc.width = nc.height = 200;
  const ng = nc.getContext("2d"), img = ng.createImageData(200, 200);
  for (let i = 0; i < img.data.length; i += 4) { const w = Math.random() < .5 ? 0 : 255; img.data[i] = img.data[i + 1] = img.data[i + 2] = w; img.data[i + 3] = Math.random() * 13; }
  ng.putImageData(img, 0, 0);
  document.documentElement.style.setProperty("--grain", `url(${nc.toDataURL()})`);

  route();
}
