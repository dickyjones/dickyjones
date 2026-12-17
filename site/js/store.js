// 2AM ORBIT video: reviews as tapes on shelves, the case view, rentals and the staff pick.
{
  const O = window.ORBIT;
  const $ = id => document.getElementById(id);
  const esc = s => String(s ?? "").replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  const art = window.orbitArt;
  const RKEY = "orbit.rentals.v1";
  const load = () => { try { return JSON.parse(localStorage.getItem(RKEY)) || []; } catch { return []; } };
  const keep = a => { try { localStorage.setItem(RKEY, JSON.stringify(a)); } catch {} };
  const reviews = O.reviews.map((r, i) => ({ ...r, i }));

  const sticker = r => +r.score >= 9.5 ? ["STAFF PICK", "pick"] : r.tags.includes("import") ? ["IMPORT", "imp"] : ["CULT", "cult"];
  const studio = r => r.sub.split("·").pop().trim();
  const year = r => (r.sub.match(/\b(19|20)\d\d\b/) || [""])[0];

  // ---------- shelves ----------
  function spine(r) {
    const [bg, fg, ac] = r.c, [st, cls] = sticker(r);
    return `<button class="spine" data-i="${r.i}" style="--bg:${bg};--fg:${fg};--ac:${ac};--h:${88 + (r.title.length % 4) * 3}%"
        aria-label="${esc(r.title)}, ${esc(r.score)} out of 10. Open the case">
      <span class="sp-top">${r.kind === "game" ? "GAME" : "VHS"}</span>
      <span class="sp-title">${esc(r.title.split(":")[0])}</span>
      <span class="sp-yr">${esc(year(r))}</span>
      <span class="sp-st ${cls}">${st}</span>
      <span class="sp-score">${esc(r.score)}</span>
    </button>`;
  }
  function faceOut(r) {
    return `<button class="faceout" data-i="${r.i}" aria-label="${esc(r.title)}. Open the case">
      ${art(r)}<span class="fo-title">${esc(r.title)}</span><span class="sp-st pick">STAFF PICK</span></button>`;
  }
  let aisle = "all", q = "", sort = "shelf";
  const sorters = {
    shelf: () => 0,
    score: (a, b) => b.score - a.score,
    year: (a, b) => year(a) - year(b),
    title: (a, b) => a.title.localeCompare(b.title)
  };
  const match = r => !q || (r.title + " " + r.sub + " " + r.tags.join(" ") + " " + r.verdict).toLowerCase().includes(q);
  function renderShelves() {
    const groups = [
      ["game", "AISLE 1", "JAPAN IMPORTS & PS1 ODDITIES"],
      ["anime", "AISLE 2", "ANIME · CULT & LATE NIGHT"]
    ].filter(([k]) => aisle === "all" || aisle === k);
    const picks = reviews.filter(r => +r.score >= 9.5 && (aisle === "all" || r.kind === aisle));
    $("shelves").innerHTML = (picks.length ? `<div class="unit"><div class="aisle-sign"><b>WALL</b> STAFF PICKS</div><div class="shelf face">${picks.map(r => faceOut(r).replace('class="faceout"', `class="faceout${match(r) ? "" : " miss"}"`)).join("")}</div></div>` : "") +
      groups.map(([k, n, label]) => `<div class="unit"><div class="aisle-sign"><b>${n}</b> ${label}</div>
        <div class="shelf">${reviews.filter(r => r.kind === k).sort(sorters[sort]).map(r => spine(r).replace('class="spine"', `class="spine${match(r) ? (q ? " hit" : "") : " miss"}"`)).join("")}</div></div>`).join("");
    const n = reviews.filter(r => (aisle === "all" || r.kind === aisle) && match(r)).length;
    $("shelfCount").textContent = q ? `${n} tape${n === 1 ? "" : "s"} match "${q}"` : `${reviews.length} tapes in stock`;
    document.querySelectorAll("#revFilter button").forEach(b => b.setAttribute("aria-pressed", b.dataset.f === aisle));
  }
  $("revFilter").addEventListener("click", e => { const f = e.target.closest("button")?.dataset.f; if (f) { aisle = f; renderShelves(); window.orbitGlitch?.(); } });
  $("shelfQ").addEventListener("input", e => { q = e.target.value.trim().toLowerCase(); renderShelves(); });
  $("shelfSort").addEventListener("change", e => { sort = e.target.value; renderShelves(); });
  $("shelves").addEventListener("click", e => { const b = e.target.closest("[data-i]"); if (b) openCase(+b.dataset.i); });
  renderShelves();

  // ---------- the case ----------
  const dlg = $("caseView");
  let current = 0;
  function openCase(i) {
    const r = reviews[i]; current = i;
    const [st, cls] = sticker(r);
    const rented = load().some(x => x.i === i);
    $("caseBody").innerHTML = `
      <div class="case">
        <div class="front stage" id="stage" tabindex="0" aria-label="Tape box. Drag or use arrow keys to turn it">
          <div class="box3d" id="box3d" style="--bg:${r.c[0]};--fg:${r.c[1]};--ac:${r.c[2]}">
            <div class="f3 fr">${art(r)}<div class="fr-title">${esc(r.title)}</div><span class="sp-st ${cls} big">${st}</span><span class="rating">${esc(r.score)}<small>/10</small></span></div>
            <div class="f3 bk"><b>${esc(r.title)}</b><p>${esc(r.verdict)}</p><div class="bk-art">${art(r)}</div><span class="bk-bar">▌▍▎▏▌▋▍▏▎▌▌▍▎</span></div>
            <div class="f3 sl"><span>${esc(r.title.split(":")[0])}</span></div>
            <div class="f3 sr"><span>2AM ORBIT VIDEO</span></div>
            <div class="f3 tp"></div>
            <div class="f3 bt"></div>
          </div>
          <span class="drag-hint">drag to turn the box</span>
        </div>
        <div class="back">
          <h3 id="caseTitle">${esc(r.title)}</h3>
          <div class="small">${esc(r.sub)}</div>
          <p class="hand">"${esc(r.verdict)}"</p>
          ${r.body.map(p => `<p>${esc(p)}</p>`).join("")}
          <div>${r.tags.map(t => `<span class="tag">${esc(t)}</span>`).join("")}</div>
          <div class="wada">${r.c.map(h => `<i style="background:${esc(h)}"></i>`).join("")} box colours: Wada No.${esc(r.wada)}</div>
          <div class="case-acts">
            <button id="rentBtn" class="alt" ${rented ? "disabled" : ""}>${rented ? "ALREADY RENTED" : "RENT · 3 NIGHTS"}</button>
            <button class="ghost" id="caseClose">PUT IT BACK</button>
          </div>
          <div class="barcode" aria-hidden="true">${"▌▍▎▏▌▋▍▏▎▌".repeat(3)}<span>ORB-${String(1000 + i * 37)}</span></div>
          <div class="rewind">BE KIND · PLEASE REWIND</div>
        </div>
      </div>`;
    dlg.showModal ? dlg.showModal() : dlg.setAttribute("open", "");
    spin3d();
    window.orbitRadioWarble?.();
  }
  // drag the clamshell around; it settles back with a little sway
  function spin3d() {
    const stage = $("stage"), box = $("box3d");
    let ry = -24, rx = 6, vy = 0, drag = null, raf;
    const set = () => (box.style.transform = `rotateX(${rx}deg) rotateY(${ry}deg)`);
    stage.addEventListener("pointerdown", e => { drag = { x: e.clientX, y: e.clientY, ry, rx }; stage.setPointerCapture(e.pointerId); });
    stage.addEventListener("pointermove", e => {
      if (!drag) return;
      const nry = drag.ry + (e.clientX - drag.x) * .6; vy = nry - ry; ry = nry;
      rx = Math.max(-30, Math.min(30, drag.rx - (e.clientY - drag.y) * .3)); set();
    });
    const up = () => (drag = null);
    stage.addEventListener("pointerup", up); stage.addEventListener("pointercancel", up);
    stage.addEventListener("keydown", e => { if (e.key === "ArrowLeft") ry -= 20; if (e.key === "ArrowRight") ry += 20; set(); });
    const t0 = performance.now();
    (function loop(t) {
      if (!dlg.open || !document.body.contains(box)) return;
      if (!drag) { ry += vy; vy *= .93; if (Math.abs(vy) < .05) ry += Math.sin((t - t0) / 900) * .08; }
      set(); raf = requestAnimationFrame(loop);
    })(t0);
  }
  window.orbitOpenCase = i => openCase(i);
  const close = () => (dlg.close ? dlg.close() : dlg.removeAttribute("open"));
  dlg.addEventListener("click", e => {
    if (e.target === dlg || e.target.id === "caseClose" || e.target.id === "caseX") close();
    if (e.target.id === "rentBtn") rent(current);
  });

  // ---------- rentals ----------
  const day = d => d.toLocaleDateString(undefined, { weekday: "short", month: "short", day: "numeric" });
  function rent(i) {
    const a = load();
    if (!a.some(x => x.i === i)) { a.push({ i, title: reviews[i].title, out: Date.now(), due: Date.now() + 3 * 864e5 }); keep(a); }
    const b = $("rentBtn"); b.textContent = "RENTED ✓ ENJOY"; b.disabled = true;
    renderRentals();
  }
  function renderRentals() {
    const a = load();
    const html = a.length ? `<ul class="rentals">${a.map(x => {
      const late = Date.now() > x.due;
      return `<li><b>${esc(x.title)}</b><br><span class="small">${late ? "late! no fees here, just bring it back" : "due back " + esc(day(new Date(x.due)))}</span>
        <button class="ghost ret" data-ret="${x.i}">⏪ REWIND &amp; RETURN</button></li>`;
    }).join("")}</ul>` : `<p class="small" style="margin:0">Nothing checked out. Pull a tape off <a href="#reviews">the shelves</a>.</p>`;
    for (const id of ["homeRentals", "shelfRentals"]) if ($(id)) $(id).innerHTML = html;
  }
  document.addEventListener("click", e => {
    const b = e.target.closest("[data-ret]"); if (!b) return;
    b.textContent = "◀◀ REWINDING…"; b.disabled = true; b.classList.add("rw");
    setTimeout(() => { keep(load().filter(x => x.i !== +b.dataset.ret)); renderRentals(); window.orbitGlitch?.(); }, 1100);
  });
  renderRentals();

  // ---------- staff pick shelf-talker on Home ----------
  const fr = reviews[Math.floor(Date.now() / 864e5) % reviews.length];
  $("featured").innerHTML = `<div class="talker">
    <button class="faceout" data-i="${fr.i}" aria-label="${esc(fr.title)}. Open the case">${art(fr)}<span class="fo-title">${esc(fr.title)}</span></button>
    <div class="card-note">
      <div class="tape"></div>
      <div class="hand-h">Staff pick!</div>
      <p class="hand">${esc(fr.verdict)}</p>
      <p class="hand sig">— VEKTOR, night shift · ${esc(fr.score)}/10</p>
      <button class="alt" data-i="${fr.i}">PULL THE CASE</button>
    </div></div>`;
  $("featured").addEventListener("click", e => { const b = e.target.closest("[data-i]"); if (b) openCase(+b.dataset.i); });
}
