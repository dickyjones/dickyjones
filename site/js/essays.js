// Essays: the list, the reader, the form, and the owner's back room.
{
  const O = window.ORBIT, D = window.orbitDesk, esc = D.esc, $ = id => document.getElementById(id);
  let shared = [], topic = "all", mine = [];

  const words = t => (t.match(/\S+/g) || []).length;
  const mins = t => Math.max(1, Math.round(words(t) / 220));
  const day = s => new Date(typeof s === "number" ? s : s + "T12:00").toLocaleDateString("en-GB", { day: "numeric", month: "long", year: "numeric" });
  const safe = u => { try { const x = new URL(u); return x.protocol === "https:" ? x.href : ""; } catch { return ""; } };
  const link = (u, t) => safe(u) ? `<a href="${esc(safe(u))}" target="_blank" rel="noopener nofollow">${esc(t || new URL(u).hostname.replace(/^www\./, ""))}</a>` : esc(t || u);

  // plain text in, blocks out: "# " starts a chapter, "> " is a quotation
  const parse = text => text.replace(/\r/g, "").split(/\n\s*\n|\n(?=# )/).flatMap(b => {
    b = b.trim(); if (!b) return [];
    if (b.startsWith("# ")) { const [h, ...rest] = b.split("\n"); return [{ h: h.slice(2).trim() }, ...(rest.join("\n").trim() ? [{ p: rest.join("\n").trim() }] : [])]; }
    return b.startsWith("> ") ? [{ q: b.replace(/^> ?/gm, "") }] : [{ p: b }];
  });
  window.orbitChapters = text => { const out = []; for (const b of parse(text)) b.h ? out.push({ h: b.h, p: [] }) : (out.length || out.push({ h: "", p: [] }), out.at(-1).p.push(b.p || b.q)); return out; };

  const all = () => [...shared.slice().sort((a, b) => b.ts - a.ts), ...O.essays.map(e => ({ ...e, shop: true }))];

  function list() {
    const items = all().filter(e => topic === "all" || e.topic === topic);
    $("essayList").innerHTML = items.map((e, i) => `<article class="piece${i ? "" : " first"}"><a href="#essay-${esc(e.id)}"><h3>${esc(e.title)}</h3></a><p>${esc(e.dek)}</p>
      <p class="small">${esc(e.by)}, ${esc(day(e.ts || e.date))}. ${e.topic === "anime" ? "Anime" : "Games"}${e.era ? ", " + esc(e.era) : ""}. ${mins(e.body)} minute read${e.video ? ", with a video" : ""}.</p></article>`).join("") || `<p>Nothing here yet. The first one could be yours.</p>`;
    document.querySelectorAll("#essayFilter button").forEach(b => b.setAttribute("aria-pressed", b.dataset.t === topic));
  }
  // pictures only in the shop's own essays, from the credited photos
  const figure = (e, h) => { const p = e.shop && O.photos.find(x => x.key === e.pics?.[h]); return p ? `<figure><img src="${p.src}" alt="${esc(p.name)}" loading="lazy"><figcaption>${esc(p.name)}, ${p.year}. Photo: ${esc(p.by)}, <a href="${esc(p.page)}" target="_blank" rel="noopener">${esc(p.lic)}</a>.</figcaption></figure>` : ""; };
  const page = (e, draft) => {
    const blocks = parse(e.body); let n = 0;
    const heads = blocks.filter(b => b.h).map(b => b.h);
    return `<header><h2 tabindex="-1">${esc(e.title)}</h2><p class="dek">${esc(e.dek)}</p>
      <p class="small">By ${e.shop ? "the shop" : esc(e.by)}${draft ? "" : ", " + esc(day(e.ts || e.date))}. About ${mins(e.body)} minutes.</p>
      ${e.video && safe(e.video) ? `<p>${`<a class="btn" href="${esc(safe(e.video))}" target="_blank" rel="noopener nofollow">Watch the video at ${esc(new URL(e.video).hostname.replace(/^www\./, ""))}</a>`}</p>` : ""}</header>
      ${heads.length > 1 ? `<nav class="chapters" aria-label="Chapters"><b>Chapters</b>${heads.map((h, i) => `<button data-ch="${i}">${esc(h)}</button>`).join("")}</nav>` : ""}
      <div class="prose">${blocks.map(b => b.h ? `<h3 data-h="${n++}">${esc(b.h)}</h3>${figure(e, b.h)}` : b.q ? `<blockquote>${esc(b.q)}</blockquote>` : `<p>${esc(b.p)}</p>`).join("")}
        <h3>Sources</h3><ul class="sources">${(e.sources || []).map(([t, u]) => `<li>${link(u, t)}</li>`).join("") || "<li>None given.</li>"}</ul>
        ${e.images ? `<p class="small">Pictures and clips: ${esc(e.images)}</p>` : ""}
        ${e.shop ? `<p class="small">Written by the shop.</p>` : draft ? "" : `<p class="small">This essay belongs to ${esc(e.by)}, who gave us permission to show it here.</p>`}
      </div>`;
  };
  function open() {
    const id = location.hash.startsWith("#essay-") ? location.hash.slice(7) : "";
    const e = id && (all().find(x => x.id === id) || mine.find(x => x.id === id && x.body));
    $("essayIndex").hidden = !!id; $("essayRead").hidden = !id;
    if (!id) return;
    const own = e && !e.shop && !shared.includes(e);
    $("essayRead").innerHTML = `<p><a href="#essays">Back to the essays</a></p>` + (e ? `<article class="read">${own ? `<p class="shopnote">Only you and the shop owner can see this. It's ${esc(e.status)}.</p>` : ""}${page(e, own)}</article>
      <div class="acts"><a class="btn plain" href="#boards" data-board="es">Talk about it on /es/</a>${own ? "" : `<button class="btn plain" data-rep>Report this essay</button>`}${D.mod && shared.includes(e) ? `<button class="btn plain" data-down="${esc(e.id)}">Take it down</button>` : ""}</div>` : `<h2>That essay isn't here</h2><p>It may have been taken down, or it's still loading.</p>`);
    $("essayRead").onclick = async ev => {
      const t = ev.target;
      if (t.dataset.ch) $("essayRead").querySelector(`[data-h="${t.dataset.ch}"]`).scrollIntoView({ block: "start" });
      if ("rep" in t.dataset) D.report(`Essay: ${e.title}`, { kind: "essay", id: e.id });
      if (t.dataset.down && D.sure(t)) { try { await D.db.doc("essays/" + t.dataset.down).delete(); location.hash = "#essays"; } catch { t.textContent = "That didn't work"; } }
    };
  }
  addEventListener("hashchange", () => { open(); if (location.hash.startsWith("#essay")) scrollTo(0, 0); });
  $("essayFilter").addEventListener("click", e => { const t = e.target.closest("button")?.dataset.t; if (t) { topic = t; list(); } });

  // ---------- the form ----------
  const form = $("essayForm"), v = id => $(id).value.trim();
  const count = () => { const w = words($("eBody").value); $("eCount").textContent = w ? `${w} words, about ${mins($("eBody").value)} minutes to read.` : ""; };
  $("eBody").addEventListener("input", count);
  const build = () => ({
    id: D.newId(), ts: Date.now(), status: "pending", title: v("eTitle"), dek: v("eDek"), by: v("eBy") || "Anonymous", topic: $("eTopic").value, era: v("eEra"),
    body: $("eBody").value.trim(), video: v("eVideo"), images: v("eImages"),
    sources: v("eSources").split("\n").map(s => s.trim()).filter(Boolean).slice(0, 40).map(s => { const m = s.match(/https:\/\/\S+/); return m ? [s.replace(m[0], "").replace(/[\s,:-]+$/, "").trim() || m[0], m[0]] : [s, ""]; })
  });
  const check = e => !e.title || !e.dek ? "It needs a title and a line about what it's about." : words(e.body) < 300 ? `Essays start at 300 words. You're at ${words(e.body)}. Shorter thoughts are welcome on /es/.`
    : e.video && !safe(e.video) ? "The video link has to start with https://" : !e.sources.length ? "List at least one source, even if it's the game itself." : "";
  $("ePreview").addEventListener("click", () => { const e = build(); $("eDraft").innerHTML = e.body ? `<article class="read">${page(e, true)}</article>` : ""; $("eStatus").textContent = e.body ? "Your preview is below the form." : "Write something first."; });
  form.addEventListener("submit", async ev => {
    ev.preventDefault();
    const e = build(), bad = check(e) || (!$("eMine").checked || !$("eClear").checked ? "Tick both boxes about who made it." : "") || (D.agree(form) ? "" : "Tick the box about your age and the house rules.");
    if (bad) { $("eStatus").textContent = bad; return; }
    $("eSend").disabled = true; $("eStatus").textContent = "Sending.";
    try {
      const r = await D.send("essay", e);
      form.reset(); count(); $("eDraft").innerHTML = "";
      $("eStatus").textContent = r === "sent" ? "Sent. It goes up once the shop owner has read it." : "This copy of the site has no desk to send to, so your essay is only saved on this device.";
      if (r === "device") show(D.local.list("essay"));
    } catch (err) { $("eStatus").textContent = "That didn't send, and your text is still here. " + (err?.message || ""); }
    finally { $("eSend").disabled = false; }
  });
  const says = { device: "saved on this device only", pending: "waiting to be read", approved: "up on the site", declined: "not going up" };
  const show = a => {
    mine = a.map(x => ({ ...x, status: says[x.status] || x.status }));
    $("myEssays").innerHTML = mine.length ? mine.slice().reverse().map(x => `<li><b>${x.body || x.status === says.approved ? `<a href="#essay-${esc(x.id)}">${esc(x.title)}</a>` : esc(x.title)}</b><br><span class="small">Sent ${esc(day(x.ts))}, ${esc(x.status)}${x.note ? `. "${esc(x.note)}"` : ""}</span></li>`).join("") : "<li>None yet. Anything you send in is listed here.</li>";
    if (location.hash.startsWith("#essay-")) open();
  };
  D.mine("essay", show);
  list(); open();

  // ---------- the back room ----------
  const trays = { essay: [], nom: [], report: [] }, reasons = { rules: "Breaks the rules", harm: "Unsafe or illegal", privacy: "Somebody's private details", copyright: "Copyright", other: "A question" };
  const wait = k => (trays[k] || []).filter(x => x.status === "pending").sort((a, b) => a.ts - b.ts);
  function room() {
    if (!D.mod) { $("room").innerHTML = "<p>Staff only. If you own the shop, open this page from your own Claude account.</p>"; return; }
    if (document.activeElement?.closest?.("#room input")) return; // don't redraw under somebody typing
    const at = x => `data-slip="${esc(x.slip)}" data-id="${esc(x.id)}"`, none = t => `<p>${t}</p>`;
    const lost = k => trays[k] === null ? "<p>Couldn't open this tray. Reload to try again.</p>" : "";
    $("room").innerHTML = `<h3>Reports (${wait("report").length})</h3>${lost("report")}${wait("report").map(x => `<div class="job" data-tray="report" ${at(x)}><b>${esc(reasons[x.why] || x.why)}</b><p>${esc(x.where)}</p><p>${esc(x.text)}</p>
        ${x.why === "copyright" ? `<p class="small">From ${esc(x.name)}, ${esc(x.email)}. Their work: ${esc(x.work)}. Good faith: ${x.goodFaith ? "yes" : "no"}. Accurate, under penalty of perjury: ${x.accurate ? "yes" : "no"}.</p>` : ""}
        <div class="acts">${x.ref?.kind ? `<button class="btn plain" data-do="remove">Remove it</button>` : ""}<button class="btn" data-do="done">Mark as dealt with</button></div></div>`).join("") || none("No reports.")}
      <h3>Essays (${wait("essay").length})</h3>${lost("essay")}${wait("essay").map(x => `<div class="job" data-tray="essay" ${at(x)}><details><summary>${esc(x.title)}, by ${esc(x.by)}, ${words(x.body || "")} words</summary><article class="read">${page({ ...x, body: x.body || "" }, true)}</article></details>
        <label>Note to the writer (optional)<input maxlength="300"></label><div class="acts"><button class="btn" data-do="approve">Put it up</button><button class="btn plain" data-do="decline">Turn it down</button></div></div>`).join("") || none("No essays waiting.")}
      <h3>Nominations (${wait("nom").length})</h3>${lost("nom")}${wait("nom").map(x => `<div class="job" data-tray="nom" ${at(x)}><b>${esc(x.handle)}</b><p>${esc(x.craft)}. ${esc(x.why)}</p><p class="small">${link(x.link)}. Permission: ${esc(x.permission)}. Sent by ${esc(x.by)}.</p><div class="acts"><button class="btn" data-do="approve">Approve</button><button class="btn plain" data-do="decline">Turn it down</button></div></div>`).join("") || none("No nominations waiting.")}
      <p class="status" id="roomStatus" aria-live="polite"></p>`;
  }
  $("room").addEventListener("click", async ev => {
    const b = ev.target.closest("[data-do]"); if (!b) return;
    const job = b.closest(".job"), { tray, slip, id } = job.dataset, act = b.dataset.do, x = trays[tray].find(y => y.id === id && y.slip === slip), note = job.querySelector("input")?.value.trim() || "";
    if (act === "remove" && !D.sure(b)) return;
    b.disabled = true;
    try {
      if (tray === "essay" && act === "approve") { const { slip: _, status, note: __, ...clean } = x; await D.db.doc("essays/" + id).set({ ...clean, approved: Date.now() }); }
      if (act === "remove") { if (x.ref.kind === "post") await window.orbitRemovePost(+x.ref.no); if (x.ref.kind === "essay") await D.db.doc("essays/" + x.ref.id).delete(); }
      await D.answer(tray, slip, id, { status: { approve: "approved", decline: "declined" }[act] || "dealt with", ...(note ? { note } : {}), ...(tray === "essay" ? { body: "" } : {}) });
    } catch { b.disabled = false; if ($("roomStatus")) $("roomStatus").textContent = "That didn't go through. Try again."; }
  });
  room();
  D.ready.then(() => {
    if (D.db) D.db.collection("essays").onSnapshot(s => { shared = s.docs.map(d => d.data()).filter(e => e?.title && e.body); list(); open(); }, () => {});
    room();
    if (D.mod) for (const k of Object.keys(trays)) D.tray(k, a => { trays[k] = a; room(); $("roomLink").textContent = `Back room (${wait("essay").length + wait("nom").length + wait("report").length})`; });
  });
}
