// The storefront at night: skyline, window posters, rain, parallax, VCR tape counter.
{
  const O = window.ORBIT;
  const $ = id => document.getElementById(id);
  const esc = s => String(s ?? "").replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  const reduce = matchMedia("(prefers-reduced-motion: reduce)").matches;

  // ---------- skyline: two layers of buildings with lit windows ----------
  function skyline(svg, n, minH, maxH, lit, seed) {
    let x = 0, out = "", r = seed;
    const rnd = () => ((r = (r * 9301 + 49297) % 233280) / 233280);
    while (x < 1600) {
      const w = 50 + rnd() * 110, h = minH + rnd() * (maxH - minH), y = 400 - h;
      out += `<rect x="${x.toFixed(0)}" y="${y.toFixed(0)}" width="${w.toFixed(0)}" height="${h.toFixed(0)}" class="bld"/>`;
      if (rnd() < 0.25) out += `<rect x="${(x + w / 2 - 2).toFixed(0)}" y="${(y - 26).toFixed(0)}" width="3" height="26" class="bld"/><circle cx="${(x + w / 2 - .5).toFixed(0)}" cy="${(y - 28).toFixed(0)}" r="3" class="blink"/>`;
      for (let wy = y + 12; wy < 392; wy += 18) for (let wx = x + 8; wx < x + w - 10; wx += 14)
        if (rnd() < lit) out += `<rect x="${wx.toFixed(0)}" y="${wy.toFixed(0)}" width="7" height="9" class="win${rnd() < .15 ? " tv" : ""}"/>`;
      x += w + rnd() * 8;
    }
    svg.innerHTML = out;
  }
  skyline($("cityFar"), 0, 120, 330, 0.12, 7);
  skyline($("cityNear"), 0, 60, 210, 0.2, 42);

  // ---------- posters in the right window: the shop's top tapes ----------
  const picks = O.reviews.map((r, i) => ({ r, i })).sort((a, b) => b.r.score - a.r.score).slice(0, 3);
  $("posterRow").innerHTML = picks.map(({ r, i }, k) => `<button class="poster" data-i="${i}" style="--t:${[-4, 2, -1.5][k]}deg"
      aria-label="Poster: ${esc(r.title)}. Open the case">${window.orbitArt(r)}<span>${esc(r.title.split(":")[0])}</span></button>`).join("");
  // a shelf seen through the glass
  const inside = document.createElement("div"); inside.className = "inside"; inside.setAttribute("aria-hidden", "true");
  inside.innerHTML = O.reviews.concat(O.reviews).map((r, k) => `<i style="background:${r.c[k % 3]};height:${62 + (k * 37) % 38}%"></i>`).join("");
  $("posters").insertBefore(inside, $("posters").lastElementChild);
  $("posterRow").addEventListener("click", e => {
    const b = e.target.closest("[data-i]"); if (b) window.orbitOpenCase?.(+b.dataset.i);
  });

  // ---------- rain, drawn only while the street is on screen ----------
  const cv = $("rain"), g = cv.getContext("2d");
  let drops = [], visible = true, W = 0, H = 0;
  function size() {
    W = cv.width = cv.clientWidth; H = cv.height = cv.clientHeight;
    drops = Array.from({ length: Math.round(W * H / 5200) }, () => ({ x: Math.random() * W, y: Math.random() * H, l: 8 + Math.random() * 16, v: 9 + Math.random() * 9, a: .15 + Math.random() * .35 }));
  }
  const ro = new ResizeObserver(size); ro.observe(cv);
  const io = new IntersectionObserver(([e]) => { visible = e.isIntersecting; }); io.observe($("street"));
  let splashes = [];
  (function rain() {
    if (visible && W) {
      g.clearRect(0, 0, W, H);
      g.strokeStyle = "#cfe8ff"; g.lineWidth = 1;
      for (const d of drops) {
        g.globalAlpha = d.a; g.beginPath(); g.moveTo(d.x, d.y); g.lineTo(d.x - d.l * .25, d.y + d.l); g.stroke();
        d.y += d.v; d.x -= d.v * .25;
        if (d.y > H - Math.random() * 60) { if (Math.random() < .3) splashes.push({ x: d.x, y: d.y, r: 1, a: .5 }); d.y = -20; d.x = Math.random() * (W + 100); }
      }
      g.lineWidth = 1;
      splashes = splashes.filter(s => (s.r += .6, s.a -= .04) > 0);
      for (const s of splashes) { g.globalAlpha = s.a; g.beginPath(); g.ellipse(s.x, s.y, s.r * 2, s.r * .6, 0, 0, 6.283); g.stroke(); }
      g.globalAlpha = 1;
    }
    if (!reduce) requestAnimationFrame(rain);
  })();

  // ---------- pointer parallax: layers drift as you look around ----------
  const street = $("street");
  if (!reduce) street.addEventListener("pointermove", e => {
    const r = street.getBoundingClientRect();
    street.style.setProperty("--px", ((e.clientX - r.left) / r.width - .5).toFixed(3));
    street.style.setProperty("--py", ((e.clientY - r.top) / r.height - .5).toFixed(3));
  });

  // ---------- VCR tape counter: scrolling = running the tape ----------
  const cTime = $("cTime"), cState = $("cState");
  let lastY = scrollY, idle;
  function tick() {
    const max = Math.max(1, document.documentElement.scrollHeight - innerHeight);
    const secs = Math.round(scrollY / max * 7200); // a 2-hour tape
    cTime.textContent = `${Math.floor(secs / 3600)}:${String(Math.floor(secs / 60) % 60).padStart(2, "0")}:${String(secs % 60).padStart(2, "0")}`;
    cState.textContent = scrollY > lastY ? "▶▶ FF" : scrollY < lastY ? "◀◀ REW" : "▶ PLAY";
    lastY = scrollY;
    clearTimeout(idle); idle = setTimeout(() => (cState.textContent = "▶ PLAY"), 300);
  }
  addEventListener("scroll", tick, { passive: true }); tick();
}
