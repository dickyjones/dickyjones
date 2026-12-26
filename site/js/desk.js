// The desk: essays, nominations and reports that wait for the shop owner.
// As a hosted Claude artifact each person has one private slip per tray
// (essaydesk/<id>, nomdesk/<id>, reportdesk/<id>). The database rules let that person and
// the owner's side read it and nobody else. Anywhere else, things stay in this browser.
{
  const LKEY = "orbit.desk.v1";
  const esc = s => String(s ?? "").replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  const read = () => { try { return JSON.parse(localStorage.getItem(LKEY)) || {}; } catch { return {}; } };
  const local = {
    list: tray => Object.values(read()[tray] || {}).map(x => ({ ...x, status: "device" })),
    put(tray, item) { const a = read(); (a[tray] ||= {})[item.id] = item; try { localStorage.setItem(LKEY, JSON.stringify(a)); } catch {} }
  };
  const D = window.orbitDesk = { db: null, uid: null, mod: false, esc, local, newId: () => Date.now().toString(36) + Math.random().toString(36).slice(2, 7) };

  D.ready = (async () => {
    try {
      const [db, user] = await Promise.all([window.claude?.use?.("db"), window.claude?.use?.("user")]);
      D.db = db || null;
      if (user) { D.uid = await user.id?.() ?? null; D.mod = !!db && !!(await user.canEdit?.()); }
    } catch {}
    document.body.classList.toggle("mod", D.mod);
    return D;
  })();

  // resolves to "sent" or "device"; throws if the shared desk refused it
  D.send = async (tray, item) => {
    await D.ready;
    if (!D.db || !D.uid) { local.put(tray, item); return "device"; }
    const ref = D.db.doc(`${tray}desk/${D.uid}`), snap = await ref.get();
    if (!snap.exists && snap.metadata?.fromCache) throw new Error("The desk isn't answering yet. Try again in a moment.");
    const items = snap.exists ? snap.data().items || {} : {};
    if (Object.values(items).filter(x => x.status === "pending").length >= 8) throw new Error("You have eight waiting already. Let us catch up first.");
    if (new Blob([JSON.stringify(items), JSON.stringify(item)]).size > 230000) throw new Error("That's too much for your slip. Wait until an earlier one has been read.");
    if (snap.exists) await ref.update({ items: { [item.id]: item } }); else await ref.set({ items: { [item.id]: item } });
    return "sent";
  };

  // everything this person has sent; calls back again when the owner answers
  D.mine = async (tray, fn) => {
    fn(local.list(tray)); await D.ready;
    if (D.db && D.uid) D.db.doc(`${tray}desk/${D.uid}`).onSnapshot(s => fn([...local.list(tray), ...Object.values(s.data()?.items || {})]), () => {});
  };
  // everybody's, for the owner
  D.tray = (tray, fn) => D.db.collection(tray + "desk").onSnapshot(s => fn(s.docs.flatMap(d => Object.values(d.data().items || {}).map(x => ({ ...x, slip: d.id })))), () => fn(null));
  D.answer = (tray, slip, id, change) => D.db.doc(`${tray}desk/${slip}`).update({ items: { [id]: change } });

  // buttons that do something you can't take back ask once, in place
  D.sure = b => {
    if (b.dataset.sure) return true;
    const was = b.textContent; b.dataset.sure = 1; b.textContent = "Press again to " + was.toLowerCase();
    setTimeout(() => { delete b.dataset.sure; if (b.isConnected) b.textContent = was; }, 4000);
    return false;
  };

  // ---------- 13 and over, once per browser ----------
  const AKEY = "orbit.agreed.v1";
  let agreed = false; try { agreed = !!localStorage.getItem(AKEY); } catch {}
  const showTicks = () => document.querySelectorAll(".agree").forEach(l => { l.hidden = agreed; l.querySelector("input").required = !agreed; });
  document.querySelectorAll(".agree").forEach(l => { l.innerHTML = `<input type="checkbox" id="${l.htmlFor}"> <span>I'm 13 or older and I'll keep to the <a href="#rules">house rules</a>.</span>`; });
  showTicks();
  D.agree = form => {
    if (agreed) return true;
    if (!form.querySelector(".agree input")?.checked) return false;
    agreed = true; try { localStorage.setItem(AKEY, "1"); } catch {}
    showTicks(); return true;
  };

  // ---------- reports and takedown requests ----------
  const $ = id => document.getElementById(id), dlg = $("reportView"), form = $("reportForm");
  let about = {};
  const fit = () => { const c = $("rpWhy").value === "copyright"; $("rpLegal").hidden = !c; $("rpLegal").querySelectorAll("input").forEach(i => (i.required = c)); };
  D.report = (what, ref = {}, why = "rules") => {
    about = ref; form.reset(); $("rpWhere").value = what; $("rpWhere").readOnly = !!what; $("rpWhy").value = why; $("rpStatus").textContent = ""; fit();
    dlg.showModal ? dlg.showModal() : dlg.setAttribute("open", "");
  };
  $("rpWhy").addEventListener("change", fit);
  dlg.addEventListener("click", e => { if (e.target === dlg || e.target.id === "rpClose") dlg.close(); });
  document.addEventListener("click", e => { if (e.target.closest("[data-takedown]")) D.report("", {}, "copyright"); });
  $("askBtn").addEventListener("click", () => D.report("", {}, "other"));
  form.addEventListener("submit", async e => {
    e.preventDefault();
    const v = id => $(id).value.trim(), legal = v("rpWhy") === "copyright";
    const item = { id: D.newId(), ts: Date.now(), status: "pending", where: v("rpWhere"), why: v("rpWhy"), text: v("rpText"), ref: about };
    if (legal) Object.assign(item, { name: v("rpName"), email: v("rpEmail"), work: v("rpWork"), goodFaith: $("rpFaith").checked, accurate: $("rpTrue").checked });
    $("rpSend").disabled = true;
    try {
      const r = await D.send("report", item); form.reset(); fit();
      $("rpStatus").textContent = r === "sent" ? "Sent to the shop owner. Thank you." : "This copy of the site has no desk to send to, so it's only saved on this device.";
    } catch (err) { $("rpStatus").textContent = "That didn't send. " + (err?.message || ""); }
    finally { $("rpSend").disabled = false; }
  });
  const contact = window.ORBIT.contact;
  $("contact").textContent = contact ? `You can also write to ${contact}.` : "The form is the way to reach us for now.";
}
