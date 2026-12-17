// 2AM ORBIT boards: a small anonymous imageboard-style chat (text only).
// Posts are shared through the artifact database when the page runs as a hosted
// Claude artifact. Anywhere else they stay in this browser's localStorage.
{
  const O = window.ORBIT;
  const $ = id => document.getElementById(id);
  const esc = s => String(s ?? "").replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  const LKEY = "orbit.posts.v1";

  let mode = "index", board = "jg", openThread = 0, replyTo = 0, posts = [], unsub = null, db = null, lastPost = 0;

  // ---------- storage ----------
  const local = {
    all() { try { return JSON.parse(localStorage.getItem(LKEY) || "[]"); } catch { return []; } },
    add(p) { const a = local.all(); a.push(p); try { localStorage.setItem(LKEY, JSON.stringify(a.slice(-800))); } catch {} }
  };

  function watch() {
    if (unsub) { try { unsub(); } catch {} unsub = null; }
    if (db) {
      const t = setTimeout(() => setStatus("the signal is slow. still trying…"), 10000);
      try {
        unsub = db.collection("posts").where("board", "==", board).onSnapshot(snap => {
          clearTimeout(t);
          posts = snap.docs.map(d => d.data()).filter(p => p && p.no);
          setStatus("live · shared with everyone on the station");
          render();
        }, err => { clearTimeout(t); setStatus("couldn't reach the shared board, showing posts saved on this device"); db = null; watch(); });
        return;
      } catch (e) { clearTimeout(t); db = null; }
    }
    posts = local.all().filter(p => p.board === board);
    setStatus("offline mode · posts are saved on this device only");
    render();
  }

  async function save(p) {
    if (db) {
      await db.doc("posts/" + p.no).set(p);
    } else {
      local.add(p); posts.push(p); render();
    }
  }

  function setStatus(s) { $("bStatus").textContent = s; }

  // ---------- formatting ----------
  function body(text) {
    return esc(text).split("\n").map(line => {
      let l = line.replace(/&gt;&gt;(\d+)/g, '<a class="ql" data-q="$1">&gt;&gt;$1</a>');
      if (/^&gt;(?!&gt;)/.test(line)) l = `<span class="gt">${l}</span>`;
      return l;
    }).join("\n");
  }
  const when = ts => {
    const d = new Date(ts);
    const p = n => String(n).padStart(2, "0");
    return `${p(d.getMonth() + 1)}/${p(d.getDate())}/${String(d.getFullYear()).slice(2)}(${"Sun Mon Tue Wed Thu Fri Sat".split(" ")[d.getDay()]})${p(d.getHours())}:${p(d.getMinutes())}`;
  };

  function postHTML(p, op, example) {
    return `<div class="post${op ? " op" : ""}" id="p${esc(p.no)}">
      <div class="hd">
        ${p.sub ? `<span class="sub">${esc(p.sub)}</span>` : ""}
        <span class="nm">${esc(p.name || "Anonymous")}</span>${p.trip ? `<span class="trip">${esc(p.trip)}</span>` : ""}
        <span class="small">${example ? "station example" : esc(when(p.ts))}</span>
        <span class="no" data-reply="${example ? "" : esc(p.thread || p.no)}" data-no="${esc(p.no)}">No.${esc(p.no)}</span>
      </div>
      <div class="bq">${body(p.text)}</div>
    </div>`;
  }

  // ---------- render ----------
  function render() {
    const b = O.boards.find(x => x.id === board);
    $("bName").textContent = b.name;
    $("bDesc").textContent = b.desc;
    $("bRules").textContent = "rules: " + b.rules;
    document.querySelectorAll("#boardTabs button").forEach(x => x.setAttribute("aria-pressed", x.dataset.b === board));

    const ops = posts.filter(p => !p.thread);
    const kids = id => posts.filter(p => p.thread === id).sort((a, z) => a.ts - z.ts);
    const bump = op => Math.max(op.ts, ...kids(op.no).map(k => k.ts));
    ops.sort((a, z) => bump(z) - bump(a));

    $("formTitle").textContent = replyTo ? `Reply to thread No.${replyTo}` : "Start a new thread";
    $("pSub").parentElement.style.display = replyTo ? "none" : "";
    $("cancelReply").style.display = replyTo ? "" : "none";
    $("backIdx").style.display = openThread ? "" : "none";

    document.querySelectorAll("#bMode button").forEach(b => b.setAttribute("aria-pressed", b.dataset.m === mode));
    if (mode === "catalog" && !openThread && ops.length) {
      $("threads").innerHTML = `<div class="catalog">${ops.map(op => {
        const r = kids(op.no);
        return `<button class="cat" data-open="${op.no}">
          <span class="cat-r">R: ${r.length}</span>
          <b>${esc(op.sub || "(no subject)")}</b>
          <span class="cat-t">${esc(op.text.slice(0, 140))}${op.text.length > 140 ? "…" : ""}</span>
          <span class="small">${esc(when(bump(op)))}</span></button>`;
      }).join("")}</div>`;
      return;
    }
    let html = "";
    const list = openThread ? ops.filter(o => o.no === openThread) : ops;
    for (const op of list) {
      const r = kids(op.no);
      const shown = openThread ? r : r.slice(-3);
      const hidden = r.length - shown.length;
      html += `<div class="thread">${postHTML(op, true)}
        ${hidden ? `<div class="omitted">${hidden} repl${hidden === 1 ? "y" : "ies"} omitted. <a href="#boards" data-open="${op.no}">Open thread</a></div>` : ""}
        <div class="replies">${shown.map(k => postHTML(k)).join("<br>")}</div>
        <button class="replybtn" data-reply="${op.no}">[Reply]</button>
        ${!openThread ? `<button class="replybtn" data-open="${op.no}">[Open]</button>` : ""}
      </div>`;
    }
    if (!ops.length) {
      const seeds = O.seedThreads[board] || [];
      html = `<p class="small">Nobody has posted here yet. These station examples show how a thread works. Start a real one above.</p>` +
        seeds.map((s, i) => {
          const op = { no: "ex" + (i * 10 + 1), sub: s.sub, name: s.name, trip: s.trip, text: s.text };
          return `<div class="thread">${postHTML(op, true, true)}<div class="replies">${s.replies.map((t, j) => postHTML({ no: "ex" + (i * 10 + j + 2), text: t }, false, true)).join("<br>")}</div></div>`;
        }).join("");
    }
    $("threads").innerHTML = html;
  }

  // ---------- tripcode: name#secret -> !hash ----------
  async function trip(raw) {
    const i = raw.indexOf("#");
    if (i < 0) return { name: raw.trim(), trip: "" };
    const name = raw.slice(0, i).trim(), secret = raw.slice(i + 1);
    try {
      const buf = await crypto.subtle.digest("SHA-256", new TextEncoder().encode("2am-orbit:" + secret));
      return { name, trip: "!" + btoa(String.fromCharCode(...new Uint8Array(buf))).replace(/[^a-zA-Z0-9]/g, "").slice(0, 10) };
    } catch {
      let h = 7; for (const c of secret) h = (h * 31 + c.charCodeAt(0)) >>> 0;
      return { name, trip: "!" + h.toString(36) };
    }
  }

  // ---------- events ----------
  $("boardTabs").innerHTML = O.boards.map(b => `<button data-b="${b.id}" aria-pressed="false">/${b.id}/</button>`).join("");
  $("boardTabs").addEventListener("click", e => {
    const b = e.target.closest("button")?.dataset.b; if (!b) return;
    board = b; openThread = 0; replyTo = 0; watch();
  });

  $("threads").addEventListener("click", e => {
    const t = e.target;
    if (!t.dataset.open && t.closest(".cat")) { openThread = +t.closest(".cat").dataset.open; replyTo = openThread; render(); $("boards").scrollIntoView(); return; }
    if (t.dataset.open) { e.preventDefault(); openThread = +t.dataset.open; replyTo = openThread; render(); $("boards").scrollIntoView(); return; }
    if (t.dataset.reply) {
      replyTo = +t.dataset.reply; render();
      const ta = $("pText");
      if (t.classList.contains("no")) ta.value += `>>${t.dataset.no}\n`;
      ta.focus(); $("postForm").scrollIntoView({ block: "center" });
      return;
    }
    if (t.dataset.q) {
      const el = $("p" + t.dataset.q);
      if (el) { el.scrollIntoView({ block: "center" }); el.style.outline = "2px solid #ffe14a"; setTimeout(() => (el.style.outline = ""), 1400); }
    }
  });
  $("bMode").addEventListener("click", e => { const m = e.target.closest("button")?.dataset.m; if (m) { mode = m; openThread = 0; replyTo = 0; render(); } });
  $("cancelReply").addEventListener("click", () => { replyTo = 0; openThread = 0; render(); });
  $("backIdx").addEventListener("click", () => { openThread = 0; replyTo = 0; render(); });

  $("postForm").addEventListener("submit", async e => {
    e.preventDefault();
    const text = $("pText").value.trim();
    const sub = $("pSub").value.trim().slice(0, 80);
    if (!text) { setStatus("a post needs words."); return; }
    if (!replyTo && !sub && text.length < 6) { setStatus("give your thread a subject or a little more text."); return; }
    const wait = 15 - Math.floor((Date.now() - lastPost) / 1000);
    if (wait > 0) { setStatus(`flood control: wait ${wait}s.`); return; }
    const who = await trip($("pName").value.slice(0, 60));
    const p = {
      no: Math.floor(Date.now() / 100) % 100000000 + Math.floor(Math.random() * 9),
      board, thread: replyTo || 0,
      sub: replyTo ? "" : sub,
      name: who.name.slice(0, 40) || "Anonymous", trip: who.trip,
      text: text.slice(0, 2000), ts: Date.now()
    };
    $("pPost").disabled = true;
    try {
      await save(p);
      lastPost = Date.now();
      $("pText").value = ""; $("pSub").value = "";
      if (!replyTo) { openThread = 0; }
      setStatus("posted. No." + p.no);
      window.orbitRadioWarble?.();
    } catch (err) {
      setStatus("the post didn't go through. you may need edit access to this page to post.");
    } finally { $("pPost").disabled = false; }
  });

  watch();
  (async () => {
    try {
      const d = await window.claude?.use?.("db");
      if (d) { db = d; watch(); }
    } catch {}
  })();
}
