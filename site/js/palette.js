// Colour schemes from Sanzo Wada's "A Dictionary of Color Combinations".
// Sets the CSS variables, draws the picker in the footer, and remembers the choice.
{
  const P = window.ORBIT.palettes;
  const KEY = "orbit.palette";
  const root = document.documentElement;
  let saved; try { saved = localStorage.getItem(KEY); } catch {}

  function apply(id) {
    const p = P.find(x => x.id === id) || P[0];
    for (const [k, v] of Object.entries(p.v)) root.style.setProperty("--" + k, v);
    window.orbitPalette = p.v;
    window.orbitDJ?.setPalette(p.v);
    try { localStorage.setItem(KEY, p.id); } catch {}
    document.querySelectorAll("#tint button").forEach(b => b.setAttribute("aria-pressed", b.dataset.p === p.id));
    document.getElementById("palInfo").textContent = `${p.name}: ${p.from.map(([n]) => n).join(", ")}. It's combination ${p.combo} in Sanzo Wada's Dictionary of Color Combinations, a Japanese colour book from the 1930s.`;
  }

  document.getElementById("tint").innerHTML = P.map(p =>
    `<button data-p="${p.id}" aria-pressed="false" title="${p.name}" aria-label="${p.name} colour scheme">${p.from.map(([, h]) => `<i style="background:${h}"></i>`).join("")}</button>`).join("");
  document.getElementById("tint").addEventListener("click", e => {
    const b = e.target.closest("button"); if (b) { apply(b.dataset.p); window.orbitGlitch?.(); }
  });
  apply(saved);
}
