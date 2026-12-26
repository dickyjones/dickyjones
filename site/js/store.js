// 2AM ORBIT video: reviews as tapes on shelves, the case view, rentals and the staff pick.
{
  const O = window.ORBIT;
  const $ = id => document.getElementById(id);
  const esc = s => String(s ?? "").replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  const RKEY = "orbit.rentals.v1";
  const load = () => { try { return JSON.parse(localStorage.getItem(RKEY)) || []; } catch { return []; } };
  const keep = a => { try { localStorage.setItem(RKEY, JSON.stringify(a)); } catch {} };
  const reviews = O.reviews.map((r, i) => ({ ...r, i }));

  const year = r => (r.sub.match(/\b(19|20)\d\d\b/) || [""])[0];
  const cover = i => `<img data-cover="${i}" alt="" width="400" height="600">`;

  // ---------- shelves: every box faces out, with a tag on the shelf edge ----------
  const slot = r => `<button class="slot${match(r) ? "" : " miss"}" data-i="${r.i}" aria-label="${esc(r.title)}, ${esc(r.score)} out of 10. Pick up the box">
      ${cover(r.i)}<span class="strip"><span class="tag"><b>${esc(r.title)}</b>${esc(year(r))}<em>${esc(r.score)}</em></span></span></button>`;
  let era = "", aisle = "all", q = "", sort = "shelf";
  const sorters = {
    shelf: () => 0,
    score: (a, b) => b.score - a.score,
    year: (a, b) => year(a) - year(b),
    title: (a, b) => a.title.localeCompare(b.title)
  };
  const inEra = r => !era || (era === "2010" ? year(r) >= 2010 : Math.floor(year(r) / 10) * 10 === +era);
  const match = r => !q || (r.title + " " + r.sub + " " + r.tags.join(" ") + " " + r.verdict).toLowerCase().includes(q);
  function renderShelves() {
    $("shelves").innerHTML = [["game", "Games"], ["anime", "Anime"]].filter(([k]) => aisle === "all" || aisle === k)
      .filter(([k]) => reviews.some(r => r.kind === k && inEra(r))).map(([k, label]) => `<div class="bay"><h3>${label}</h3><div class="shelf">${reviews.filter(r => r.kind === k && inEra(r)).sort(sorters[sort]).map(slot).join("")}</div></div>`).join("");
    window.orbitFill($("shelves"));
    const n = reviews.filter(r => (aisle === "all" || r.kind === aisle) && inEra(r) && match(r)).length;
    $("shelfCount").textContent = q || era ? n ? `${n} found` : "Nothing found. Try a studio or a tag like rhythm" : "";
    document.querySelectorAll("#revFilter button").forEach(b => b.setAttribute("aria-pressed", b.dataset.f === aisle));
  }
  $("revFilter").addEventListener("click", e => { const f = e.target.closest("button")?.dataset.f; if (f) { aisle = f; renderShelves(); } });
  $("shelfQ").addEventListener("input", e => { q = e.target.value.trim().toLowerCase(); renderShelves(); });
  $("shelfEra").addEventListener("change", e => { era = e.target.value; renderShelves(); });
  $("shelfSort").addEventListener("change", e => { sort = e.target.value; renderShelves(); });
  $("shelves").addEventListener("click", e => { const b = e.target.closest("[data-i]"); if (b) openCase(+b.dataset.i); });
  renderShelves();

  // ---------- the case ----------
  const dlg = $("caseView");
  let current = 0;
  function openCase(i) {
    const r = reviews[i]; current = i;
    const rented = load().some(x => x.i === i);
    $("caseBody").innerHTML = `
      <div class="case">
        <div class="stage" id="stage" tabindex="0" aria-label="Tape box. Drag it or use the arrow keys to turn it">
          <div class="box3d" id="box3d" style="--bg:${r.c[0]}">
            <div class="f3 fr">${cover(i)}</div>
            <div class="f3 bk"><b>${esc(r.title)}</b>${esc(r.verdict)}${cover(i)}</div>
            <div class="f3 sl"><span>${esc(r.title.split(":")[0])}</span></div>
            <div class="f3 sr2"><span>${esc(r.title.split(":")[0])}</span></div>
            <div class="f3 tp"></div><div class="f3 bt"></div>
          </div>
          <span class="small">Drag to turn it over</span>
        </div>
        <div class="back">
          <h2 id="caseTitle">${esc(r.title)}</h2>
          <p class="small">${esc(r.sub.replace(/ · /g, ", "))}</p>
          <p class="pen">${esc(r.verdict)}</p>
          ${r.body.map(p => `<p>${esc(p)}</p>`).join("")}
          ${(O.links[r.title] || []).length ? `<ul class="watch">${O.links[r.title].map(([t, u]) => `<li><a href="${esc(u)}" target="_blank" rel="noopener">${esc(t)}</a></li>`).join("")}</ul>` : ""}
          <div class="facts"><span class="score">${esc(r.score)}<small> out of 10</small></span><span>${r.tags.map(esc).join(", ")}</span>
            <span>${r.c.map(h => `<i style="background:${esc(h)}"></i>`).join("")} Wada ${esc(r.wada)}</span></div>
          <div class="acts"><button id="rentBtn" class="btn" ${rented ? "disabled" : ""}>${rented ? "You have this one" : "Rent for 3 nights"}</button>
            <button class="btn plain" id="caseClose">Put it back</button></div>
        </div>
      </div>`;
    window.orbitFill($("caseBody"));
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
    if (e.target === dlg || e.target.id === "caseClose") close();
    if (e.target.id === "rentBtn") rent(current);
  });

  // ---------- rentals ----------
  const day = d => d.toLocaleDateString(undefined, { weekday: "short", month: "short", day: "numeric" });
  function rent(i) {
    const a = load();
    if (!a.some(x => x.i === i)) { a.push({ i, title: reviews[i].title, out: Date.now(), due: Date.now() + 3 * 864e5 }); keep(a); }
    const b = $("rentBtn"); b.textContent = "Rented"; b.disabled = true;
    renderRentals();
  }
  function renderRentals() {
    const a = load();
    const html = a.length ? `<ul class="rentals">${a.map(x => `<li><span><b>${esc(x.title)}</b><br>${Date.now() > x.due ? "Late. There's no fee, just bring it back." : "Due back " + esc(day(new Date(x.due)))}</span>
        <button class="btn plain" data-ret="${x.i}">Rewind and return</button></li>`).join("")}</ul>` : `<p>Nothing out. Rent a tape from <a href="#reviews">the reviews</a> and it's listed here.</p>`;
    for (const id of ["homeRentals", "shelfRentals"]) if ($(id)) $(id).innerHTML = html;
  }
  document.addEventListener("click", e => {
    const b = e.target.closest("[data-ret]"); if (!b) return;
    b.textContent = "Rewinding"; b.disabled = true;
    setTimeout(() => { keep(load().filter(x => x.i !== +b.dataset.ret)); renderRentals(); window.orbitGlitch?.(); }, 1100);
  });
  renderRentals();

  // ---------- staff pick on the counter, a different one each day ----------
  const fr = reviews[Math.floor(Date.now() / 864e5) % reviews.length];
  $("featured").innerHTML = `<button class="tapebox" data-i="${fr.i}" aria-label="${esc(fr.title)}. Pick up the box">${cover(fr.i)}</button>
    <div><h2>${esc(fr.title)}</h2><p>${esc(fr.sub.replace(/ · /g, ", "))}</p>
      <div class="note">${esc(fr.verdict)}<span>Vektor's pick tonight, ${esc(fr.score)} out of 10</span></div>
      <button class="btn" data-i="${fr.i}">Read the review</button></div>`;
  $("featured").addEventListener("click", e => { const b = e.target.closest("[data-i]"); if (b) openCase(+b.dataset.i); });
  window.orbitFill();
}
