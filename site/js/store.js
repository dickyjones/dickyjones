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
  let aisle = "all";
  function renderShelves() {
    const groups = [
      ["game", "AISLE 1", "JAPAN IMPORTS & PS1 ODDITIES"],
      ["anime", "AISLE 2", "ANIME · CULT & LATE NIGHT"]
    ].filter(([k]) => aisle === "all" || aisle === k);
    const picks = reviews.filter(r => +r.score >= 9.5 && (aisle === "all" || r.kind === aisle));
    $("shelves").innerHTML = (picks.length ? `<div class="unit"><div class="aisle-sign"><b>WALL</b> STAFF PICKS</div><div class="shelf face">${picks.map(faceOut).join("")}</div></div>` : "") +
      groups.map(([k, n, label]) => `<div class="unit"><div class="aisle-sign"><b>${n}</b> ${label}</div>
        <div class="shelf">${reviews.filter(r => r.kind === k).map(spine).join("")}</div></div>`).join("");
    document.querySelectorAll("#revFilter button").forEach(b => b.setAttribute("aria-pressed", b.dataset.f === aisle));
  }
  $("revFilter").addEventListener("click", e => { const f = e.target.closest("button")?.dataset.f; if (f) { aisle = f; renderShelves(); window.orbitGlitch?.(); } });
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
        <div class="front">
          ${art(r)}
          <div class="fr-title">${esc(r.title)}</div>
          <span class="sp-st ${cls} big">${st}</span>
          <span class="rating">${esc(r.score)}<small>/10</small></span>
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
    window.orbitRadioWarble?.();
  }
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
