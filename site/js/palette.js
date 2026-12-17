// Colour schemes from Sanzo Wada's "A Dictionary of Color Combinations".
// Sets the CSS variables, draws the picker in the nav, and remembers the choice.
{
  const P = window.ORBIT.palettes;
  const KEY = "orbit.palette";
  const root = document.documentElement;
  const esc = s => String(s ?? "").replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  let saved; try { saved = localStorage.getItem(KEY); } catch {}

  function apply(id) {
    const p = P.find(x => x.id === id) || P[0];
    for (const [k, v] of Object.entries(p.v)) root.style.setProperty("--" + k, v);
    root.dataset.pal = p.id;
    window.orbitPalette = p.v;
    window.orbitDJ?.setPalette(p.v);
    try { localStorage.setItem(KEY, p.id); } catch {}

    document.querySelectorAll("#tint button").forEach(b => b.setAttribute("aria-pressed", b.dataset.p === p.id));
    const info = document.getElementById("palInfo");
    if (info) info.innerHTML = `
      <div class="swatches">${p.from.map(([n, h]) => `<div><i style="background:${esc(h)}"></i><span>${esc(n)}<br><code>${esc(h)}</code></span></div>`).join("")}</div>
      <p class="small" style="margin:10px 0 0">Tonight's tint is <b>${esc(p.name)}</b>, combination No.${p.combo} from Sanzo Wada's <i>A Dictionary of Color Combinations</i> (配色総鑑), first printed in Japan in the 1930s. Change it with the swatches up in the nav bar.</p>`;
  }

  document.getElementById("tint").innerHTML = `<span class="lbl">TINT</span>` + P.map(p =>
    `<button data-p="${p.id}" aria-pressed="false" title="${esc(p.name)}: Wada No.${p.combo}" aria-label="${esc(p.name)} colour scheme">${p.from.map(([, h]) => `<i style="background:${h}"></i>`).join("")}</button>`).join("");
  document.getElementById("tint").addEventListener("click", e => {
    const b = e.target.closest("button"); if (b) { apply(b.dataset.p); window.orbitGlitch?.(); }
  });
  apply(saved);
}
