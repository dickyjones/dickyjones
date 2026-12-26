// Box art, drawn on canvas. Original illustrations: none of these copy the real packaging.
// Each cover uses one Sanzo Wada combination (review.c = [ground, light, accent]).
// The same canvases become <img> files on the shelves and textures in the 3D shop.
{
  const W = 400, H = 600, TAU = Math.PI * 2;
  const DELA = '"Dela Gothic One", "Hiragino Kaku Gothic StdN", "Arial Black", sans-serif';
  const BIZ = '"BIZ UDPGothic", "Hiragino Sans", Verdana, sans-serif';

  // seeded random, so a cover looks the same on every visit
  const rng = s => () => ((s = (s * 16807) % 2147483647) - 1) / 2147483646;

  const kit = (g, c, r) => {
    const o = {
      fill(col, x = 0, y = 0, w = W, h = H) { g.fillStyle = col; g.fillRect(x, y, w, h); },
      poly(col, ...p) { g.fillStyle = col; g.beginPath(); for (let i = 0; i < p.length; i += 2) g[i ? "lineTo" : "moveTo"](p[i], p[i + 1]); g.closePath(); g.fill(); },
      disc(col, x, y, rad) { g.fillStyle = col; g.beginPath(); g.arc(x, y, rad, 0, TAU); g.fill(); },
      oval(col, x, y, a, b, rot = 0) { g.fillStyle = col; g.beginPath(); g.ellipse(x, y, a, b, rot, 0, TAU); g.fill(); },
      line(col, w, ...p) { g.strokeStyle = col; g.lineWidth = w; g.beginPath(); for (let i = 0; i < p.length; i += 2) g[i ? "lineTo" : "moveTo"](p[i], p[i + 1]); g.stroke(); },
      path(d, col, w) { const p = new Path2D(d); if (w) { g.strokeStyle = col; g.lineWidth = w; g.stroke(p); } else { g.fillStyle = col; g.fill(p); } },
      // text sized to fit a width; dir "v" stacks characters
      text(s, x, y, size, col, { font = DELA, max = 1e4, align = "left", v = false, edge = null, ew = 10 } = {}) {
        g.textAlign = v ? "center" : align; g.textBaseline = "alphabetic"; g.lineJoin = "round";
        g.font = `${size}px ${font}`;
        if (!v) while (g.measureText(s).width > max && size > 8) g.font = `${--size}px ${font}`;
        const put = (t, tx, ty) => { if (edge) { g.strokeStyle = edge; g.lineWidth = ew; g.strokeText(t, tx, ty); } g.fillStyle = col; g.fillText(t, tx, ty); };
        if (v) [...s].forEach((ch, i) => put(ch, x, y + i * size * 1.02)); else put(s, x, y);
      }
    };
    return o;
  };

  const draw = {
    // Mizzurna Falls: one car, one road, the whole mountain
    0(g, [k, i, a], K, r) {
      K.fill(a); K.disc(i, 292, 178, 62);
      K.poly(k, 0, 330, 70, 236, 118, 280, 206, 150, 262, 226, 306, 190, 400, 300, 400, 600, 0, 600);
      K.poly(i, 206, 150, 240, 196, 218, 214, 204, 196, 186, 220, 166, 209); K.poly(i, 306, 190, 330, 217, 309, 226, 292, 208);
      for (let n = 0; n < 26; n++) { const x = n * 17 - 8, h = 60 + r() * 80, y = 440 + r() * 14; for (let t = 0; t < 3; t++) K.poly(n % 2 ? "#1f1512" : "#2b1a13", x, y - h + t * h * .24, x - 11 - t * 6, y - h * .5 + t * h * .25, x + 11 + t * 6, y - h * .5 + t * h * .25); }
      K.fill(i, 0, 432, W, 168); K.poly(k, 168, 432, 186, 432, 330, 600, 60, 600); for (let n = 0; n < 5; n++) K.poly(i, 177 + n * 2, 446 + n * n * 9, 180 + n * 3, 446 + n * n * 9, 184 + n * 5, 458 + n * n * 11, 176 + n * 3, 458 + n * n * 11);
      K.poly("rgba(248,214,140,.55)", 196, 470, 100, 600, 330, 600); K.fill(a, 176, 452, 42, 16); K.poly(a, 182, 452, 188, 440, 208, 440, 213, 452); K.disc("#fff", 181, 464, 5); K.disc("#fff", 213, 464, 5);
      g.save(); g.translate(20, 82); g.rotate(-.045); K.text("ミザーナフォールズ", 0, 0, 60, i, { max: 362, edge: k, ew: 12 }); g.restore();
      K.text("Mizzurna Falls", 24, 116, 25, k, { font: BIZ });
    },
    // moon: the game inside the game, left on in a field
    1(g, [k, y, b], K, r) {
      K.fill(k); for (let n = 0; n < 60; n++) K.fill(n % 7 ? "#8d7fc0" : y, r() * W, r() * 380, 3, 3);
      K.disc(y, 200, 210, 158); K.disc("#d9ce00", 150, 158, 26); K.disc("#d9ce00", 262, 262, 38); K.disc("#d9ce00", 210, 128, 13); K.disc("#d9ce00", 132, 268, 17);
      K.path("M0 440 Q110 380 210 420 T400 398 V600 H0Z", b); K.path("M0 500 Q150 440 400 490 V600 H0Z", "#00508a");
      K.poly("rgba(255,242,0,.4)", 176, 446, 236, 446, 330, 600, 70, 600);
      K.path("M160 380 h90 q8 0 8 8 v62 q0 8 -8 8 h-90 q-8 0 -8 -8 v-62 q0 -8 8 -8Z", k); K.path("M168 388 q37 -6 66 0 q5 30 0 58 q-33 6 -66 0 q-5 -28 0 -58Z", "#fff"); K.line(k, 5, 190, 380, 166, 344); K.line(k, 5, 208, 380, 240, 338);
      K.disc(k, 188, 414, 4); K.disc(k, 212, 414, 4); K.path("M190 428 q10 9 20 0", k, 3);
      K.text("moon", 200, 244, 92, k, { align: "center" }); K.text("ムーン", 200, 288, 30, k, { align: "center" });
      K.text("Remix RPG Adventure", 200, 564, 22, "#fff", { font: BIZ, align: "center" });
    },
    // LSD: doorways that don't line up
    2(g, [p, y, a], K) {
      K.fill(y);
      for (let n = 0; n < 11; n++) { const q = 1 - n * .088; g.save(); g.translate(200 + Math.sin(n * .8) * 13, 330 + n * 3); g.rotate(n * .075); const w = 460 * q * q, h = 720 * q * q; K.path(`M${-w / 2} ${h / 2} V${-h / 4} A${w / 2} ${w / 2} 0 0 1 ${w / 2} ${-h / 4} V${h / 2}Z`, [p, a, y][n % 3]); g.restore(); }
      K.oval("#fff", 214, 352, 48, 27, .5); K.disc(p, 216, 353, 19); K.disc(y, 222, 346, 6);
      K.text("LSD", 200, 118, 142, p, { align: "center", max: 370, edge: y, ew: 16 });
      K.fill(p, 0, 542, W, 58); K.text("Dream Emulator", 200, 581, 30, y, { align: "center" });
    },
    // Incredible Crisis: the boulder is gaining
    3(g, [k, y, a], K, r) {
      K.fill(y); for (let n = 0; n < 22; n++) { const t = n / 22 * TAU; K.poly(a, 262, 320, 262 + 700 * Math.cos(t), 320 + 700 * Math.sin(t), 262 + 700 * Math.cos(t + .13), 320 + 700 * Math.sin(t + .13)); }
      K.poly(k, 0, 560, 400, 420, 400, 600, 0, 600);
      K.disc(k, 278, 314, 150); K.disc("#6b665c", 278, 314, 138); K.path("M150 262 A138 138 0 0 1 390 236 A190 190 0 0 0 150 262Z", "#a59d8c"); K.line(k, 5, 220, 230, 250, 280, 236, 318, 270, 366); K.line(k, 5, 250, 280, 306, 268); K.line(k, 5, 330, 360, 352, 318, 396, 330); K.disc(k, 316, 226, 9); K.disc(k, 210, 372, 13);
      g.save(); g.translate(72, 446); g.rotate(.12); K.disc("#fff", 14, -62, 20); K.path("M-6 -70 Q14 -98 36 -68Z", k); K.poly("#fff", -8, -40, 32, -44, 38, 8, 0, 12); K.poly(a, 10, -42, 18, -42, 22, -6, 14, 2, 8, -6); K.line(k, 13, 4, 8, -22, 38, -48, 28); K.line(k, 13, 30, 6, 48, 40, 34, 68); K.line("#fff", 11, -4, -34, -34, -18, -46, -44); K.line("#fff", 11, 32, -36, 58, -14, 74, -34); K.fill(k, 66, -34, 32, 23); g.restore();
      g.save(); g.translate(18, 96); g.rotate(-.09); K.text("とんでも", 0, 0, 86, "#fff", { edge: k, ew: 18, max: 340 }); K.text("クライシス!", 24, 82, 74, y, { edge: k, ew: 18, max: 350 }); g.restore();
      K.text("Incredible Crisis", 384, 578, 27, y, { align: "right" });
    },
    // Gitaroo Man: the note line pulls the guitar along
    4(g, [k, c, a], K) {
      K.fill(a); K.poly(k, 0, 0, 400, 0, 400, 130, 0, 330);
      for (let n = 0; n < 5; n++) K.path(`M-10 ${430 + n * 15} C100 ${230 + n * 15} 180 ${620 + n * 12} 290 ${360 + n * 15} S380 ${180 + n * 15} 420 ${150 + n * 15}`, c, n === 2 ? 9 : 4);
      g.save(); g.translate(196, 384); g.rotate(-.72);
      K.path("M-150 -52 C-178 -88 -108 -110 -74 -72 C-46 -48 -20 -74 14 -58 C44 -42 44 42 14 58 C-20 74 -46 48 -74 72 C-108 110 -178 88 -150 52 C-134 26 -134 -26 -150 -52Z", k); K.path("M-140 -48 C-160 -76 -108 -94 -80 -62 C-48 -36 -18 -62 10 -46 C32 -32 32 32 10 46 C-18 62 -48 36 -80 62 C-108 94 -160 76 -140 48 C-124 22 -124 -22 -140 -48Z", "#fff");
      K.fill(k, 10, -11, 196, 22); for (let n = 0; n < 9; n++) K.fill(c, 34 + n * 18, -11, 3, 22); K.poly(a, 200, -20, 258, -30, 272, 0, 250, 26, 200, 18); K.fill(k, -104, -28, 14, 56); K.fill(k, -50, -28, 14, 56); K.disc(a, -122, 34, 9); K.disc(a, -100, 50, 9); for (let n = 0; n < 4; n++) K.line("#777", 1.5, -98, -7 + n * 5, 206, -7 + n * 5); g.restore();
      K.disc("#fff", 292, 330, 23); K.disc(k, 292, 330, 12); K.disc(c, 128, 492, 16);
      K.text("ギタルマン", 20, 94, 80, c, { max: 360 }); K.text("Gitaroo Man", 22, 134, 28, "#fff", { font: BIZ });
      K.text("1P / 2P / 4P", 380, 580, 18, "#fff", { font: BIZ, align: "right" });
    },
    // Mister Mosquito: a burning coil and the thing it's for
    5(g, [k, v, y], K) {
      K.fill(v); g.lineCap = "round"; g.strokeStyle = k; g.lineWidth = 23; g.beginPath(); for (let t = 0; t < TAU * 3.6; t += .06) { const q = 20 + t * 7.4; g.lineTo(214 + q * Math.cos(t), 388 + q * Math.sin(t) * .94); } g.stroke(); g.lineCap = "butt";
      K.disc(y, 90, 288, 15); K.disc("#fff", 90, 288, 6); K.path("M88 266 C60 220 124 196 92 150 C74 122 96 96 86 66", "#e9f6f4", 9);
      K.text("蚊", 280, 218, 216, y, { align: "center", edge: k, ew: 20 });
      g.save(); g.translate(224, 382); g.rotate(-.5); K.oval("#fff", -34, -40, 62, 17, .7); K.oval("#fff", 34, -44, 62, 17, 2.4); K.oval(y, 0, 34, 15, 52); for (let n = 0; n < 4; n++) K.fill(k, -14, 10 + n * 18, 28, 7); K.disc(k, 0, -16, 23); K.disc("#fff", -9, -22, 7); K.disc("#fff", 9, -22, 7); K.line(k, 4, 0, -36, 0, -92); for (const s of [-1, 1]) { K.line(k, 4, s * 12, -4, s * 62, 16, s * 74, 74); K.line(k, 4, s * 12, 8, s * 50, 48, s * 50, 108); } g.restore();
      K.fill(k, 0, 548, W, 52); K.text("Mister Mosquito", 20, 584, 27, y, { max: 360 });
    },
    // Haibane Renmei: feathers over the wall
    6(g, [k, o, gr], K, r) {
      K.fill(gr); K.disc("#d8dcda", 200, 262, 172);
      const wing = s => { for (let n = 0; n < 9; n++) { g.save(); g.translate(200 + s * 22, 300); g.scale(s, 1); g.rotate(-.92 + n * .19); K.oval(n % 2 ? "#6d7678" : "#879092", 78 + (8 - n) * 5, 0, 82 + (8 - n) * 4, 14); K.line(k, 1.5, 20, 0, 150 + (8 - n) * 8, 0); g.restore(); } }; wing(1); wing(-1);
      K.path("M150 480 Q152 322 200 310 Q248 322 250 480Z", k); K.disc(k, 200, 272, 36); K.path("M162 278 Q160 226 200 226 Q240 226 238 278 L232 316 Q200 330 168 316Z", k); g.strokeStyle = o; g.lineWidth = 11; g.beginPath(); g.ellipse(200, 204, 60, 16, -.07, 0, TAU); g.stroke();
      K.fill(k, 0, 470, W, 130); for (let y = 0; y < 5; y++) for (let x = -1; x < 8; x++) K.fill(["#3a4a35", "#31402d", "#42523c"][(r() * 3) | 0], x * 58 + (y % 2) * 29 + 2, 474 + y * 25, 54, 21);
      K.text("灰羽連盟", 50, 78, 70, k, { v: true }); K.text("Haibane Renmei", 382, 582, 25, o, { align: "right", edge: k, ew: 8 });
    },
    // Boogiepop: the light over the blocks
    7(g, [k, o, t], K, r) {
      K.fill("#5c4030"); K.poly("#8a5c2a", 90, 0, 330, 0, 250, 600, 170, 600); K.poly(o, 156, 0, 262, 0, 234, 600, 186, 600); K.poly("#fff0cf", 190, 0, 228, 0, 218, 600, 202, 600);
      for (let n = 0; n < 9; n++) { const h = 100 + r() * 170, x = n * 48 - 12; if (n === 4) continue; K.fill(k, x, 600 - h, 46, h); for (let q = 0; q < h / 22; q++) for (let z = 0; z < 3; z++) if (r() < .22) K.fill(o, x + 7 + z * 13, 610 - h + q * 22, 7, 10); }
      K.fill(k, 0, 560, W, 40); K.poly(k, 60, 340, 68, 340, 76, 600, 52, 600); K.line(k, 6, 28, 360, 100, 352); K.line(k, 5, 34, 386, 96, 380); for (const y of [356, 382]) K.path(`M64 ${y} Q220 ${y + 72} 410 ${y - 30}`, k, 2.5); K.path("M-10 330 Q20 372 64 358", k, 2.5);
      K.text("ブギーポップ", 18, 88, 62, "#fff0cf", { max: 364, edge: k, ew: 14 }); K.text("Boogiepop", 382, 132, 31, o, { align: "right", edge: k, ew: 9 }); K.text("Phantom", 382, 168, 31, o, { align: "right", edge: k, ew: 9 });
    },
    // Kino's Journey: three days, then the road
    8(g, [k, y, a], K) {
      K.fill(y); K.disc(a, 270, 250, 92); K.path("M0 312 Q100 262 206 306 T400 284 V600 H0Z", "#5e7a4a"); K.path("M0 366 Q190 316 400 356 V600 H0Z", k);
      K.path("M264 336 Q216 390 268 440 T170 600 H20 Q196 500 210 440 T256 336Z", y); g.lineCap = "round";
      g.save(); g.translate(258, 474); g.scale(1.25, 1.25); for (const x of [-54, 50]) { K.disc("#091615", x, 28, 29); K.disc(y, x, 28, 19); K.disc("#091615", x, 28, 7); } K.path("M-54 28 L-22 -4 L22 -4 L50 28 M22 -4 L34 -38 L50 -42", "#091615", 7); K.path("M-34 -8 Q-10 -30 24 -16 L30 2 Q0 14 -28 6Z", a); K.fill("#091615", -14, 6, 32, 24); K.fill("#7a5a34", -76, -30, 36, 27); K.path("M-24 -8 Q-30 -60 0 -66 Q18 -56 12 -8Z", "#fff"); K.line("#fff", 9, 4, -50, 40, -36); K.disc("#091615", 2, -80, 17); K.path("M-18 -80 Q0 -108 24 -80Z", "#7a5a34"); g.restore(); g.lineCap = "butt";
      K.text("キノの旅", 60, 92, 84, k, { v: true }); K.text("Kino's Journey", 20, 580, 27, y, { edge: k, ew: 9 });
    },
    // Texhnolyze: a city with a lid on it
    9(g, [k, v, a], K, r) {
      K.fill(v); K.disc("#7fd6c8", 200, 300, 96);
      for (let n = 0; n < 15; n++) { const x = n * 29 - 14, h = 90 + r() * 150; K.fill(n % 3 ? "#0a4a42" : "#0d5f54", x, 0, 27, h + 50); K.fill(k, x + 4, 0, 19, h); K.line(k, 2, x + 13, h, x + 13, h + 30 + r() * 80); }
      for (let n = 0; n < 13; n++) { const x = n * 33 - 10, h = 80 + r() * 130; K.fill(k, x, 600 - h, 31, h); for (let q = 0; q < h / 17; q++) if (r() < .4) K.fill(r() < .2 ? a : v, x + 5 + ((r() * 3) | 0) * 8, 608 - h + q * 17, 4, 8); }
      K.path("M184 470 V382 Q182 356 200 356 Q218 356 216 382 V470Z", k); K.disc(k, 200, 340, 15); K.path("M216 384 L252 416 L246 448", a, 11); K.disc(a, 246, 450, 9);
      g.globalAlpha = .55; for (let n = 0; n < 70; n++) { const x = r() * 440, y = r() * 600; K.line("#d7fff7", 1.5, x, y, x - 9, y + 38); } g.globalAlpha = 1;
      K.fill(a, 0, 62, W, 78); K.text("テクノライズ", 200, 121, 56, k, { align: "center", max: 372 }); K.text("Texhnolyze", 382, 582, 30, "#fff", { align: "right", edge: k, ew: 9 });
    },
    // Mind Game: inside the whale, getting out
    10(g, [k, y, p], K) {
      K.fill(p); for (let n = 0; n < 16; n++) K.path(`M200 420 Q${200 + 300 * Math.cos(n * .393 + .4)} ${420 + 300 * Math.sin(n * .393 + .4)} ${200 + 760 * Math.cos(n * .393)} ${420 + 760 * Math.sin(n * .393)} L${200 + 760 * Math.cos(n * .393 + .2)} ${420 + 760 * Math.sin(n * .393 + .2)} Q${200 + 300 * Math.cos(n * .393 + .62)} ${420 + 300 * Math.sin(n * .393 + .62)} 200 420Z`, y);
      K.path("M-20 430 C20 250 230 190 420 270 L420 600 L-20 600Z", k); K.path("M30 440 C110 330 280 316 420 350 L420 520 C280 560 110 550 30 440Z", "#c3203a"); K.path("M120 446 C200 400 320 408 420 424 V490 C320 510 200 500 120 446Z", "#5a0d1e");
      for (let n = 0; n < 9; n++) { K.poly("#fff", 88 + n * 37, 372 - n * 4, 122 + n * 37, 364 - n * 4, 108 + n * 37, 410 - n * 3); K.poly("#fff", 90 + n * 37, 500 + n * 4, 124 + n * 37, 508 + n * 3, 106 + n * 37, 466 + n * 4); }
      K.disc("#fff", 282, 284, 23); K.disc(k, 276, 286, 11);
      g.lineCap = "round"; g.save(); g.translate(98, 300); g.rotate(-.5); K.line("#fff", 13, 0, 0, 0, 44); K.line("#fff", 11, 0, 44, -28, 72, -50, 62); K.line("#fff", 11, 0, 44, 30, 68, 34, 96); K.line("#fff", 10, 0, 10, -34, -14); K.line("#fff", 10, 0, 10, 38, -8); K.disc("#fff", 0, -20, 17); g.restore(); g.lineCap = "butt";
      g.save(); g.translate(16, 104); g.rotate(-.06); K.text("マインド", 0, 0, 88, "#fff", { max: 330, edge: k, ew: 18 }); K.text("ゲーム", 128, 82, 84, y, { max: 250, edge: k, ew: 18 }); g.restore(); K.text("Mind Game", 20, 580, 34, y);
    },
    // Lain: the wires hum
    11(g, [k, l, a], K) {
      K.fill(l); K.fill("#c9c6e4", 0, 0, W, 230); K.disc(a, 122, 402, 70);
      K.poly(k, 262, 90, 280, 90, 290, 600, 252, 600); for (const [y, w] of [[130, 190], [176, 160], [222, 120]]) { K.fill(k, 271 - w / 2, y, w, 11); for (let n = 0; n < 5; n++) K.fill(k, 271 - w / 2 + 6 + n * (w - 20) / 4, y - 15, 8, 15); }
      K.path("M296 250 h44 v74 h-44Z", k); K.path("M302 330 h30 v14 h-30Z", k);
      for (let n = 0; n < 5; n++) { K.path(`M${182 + n * 43} 116 Q${70 + n * 10} ${260 + n * 16} -10 ${150 + n * 30}`, k, 2.6); K.path(`M${182 + n * 43} 116 Q360 ${240 + n * 12} 420 ${120 + n * 26}`, k, 2.6); } for (let n = 0; n < 3; n++) K.path(`M${214 + n * 40} 162 Q80 ${360 + n * 22} -10 ${300 + n * 34}`, k, 2.2);
      K.path("M0 520 L70 486 L132 522 L132 500 L220 500 L220 540 L400 510 V600 H0Z", k); K.fill(l, 152, 516, 14, 18); K.fill(a, 176, 516, 14, 18);
      K.text("レイン", 42, 74, 58, k, { v: true }); K.text("serial experiments", 20, 572, 21, l, { font: BIZ }); K.text("lain", 382, 578, 58, l, { align: "right" });
    },
    // Boku no Natsuyasumi: one sunflower, one net, a lot of cloud
    12(g, [k, y, a, s], K, r) {
      K.fill(s); for (const [x, h, q] of [[60, 330, 60], [120, 270, 74], [200, 230, 82], [150, 340, 80], [262, 300, 72], [320, 350, 62], [240, 370, 80]]) K.disc("#fff", x, h, q); K.fill("#fff", 0, 340, W, 80); K.fill("#d5efe6", 0, 398, W, 30);
      K.path("M0 430 Q120 372 250 420 T400 404 V600 H0Z", "#1f7d55"); K.path("M0 500 Q200 452 400 510 V600 H0Z", k);
      K.path("M296 600 Q306 470 290 350", "#1f7d55", 13); K.path("M299 500 Q350 450 382 482 Q346 516 299 512Z", "#1f7d55"); K.path("M302 540 Q256 494 226 524 Q256 558 302 552Z", "#1f7d55");
      for (let n = 0; n < 18; n++) { g.save(); g.translate(290, 316); g.rotate(n * TAU / 18); K.oval(n % 2 ? y : "#f0c400", 66, 0, 36, 13); g.restore(); } K.disc("#5a3216", 290, 316, 46); for (let n = 0; n < 40; n++) K.disc("#8a5426", 290 + Math.cos(n * 2.4) * n, 316 + Math.sin(n * 2.4) * n, 2.4);
      g.lineCap = "round"; K.line(k, 13, 104, 478, 98, 530, 86, 562); K.line(k, 13, 116, 478, 126, 522, 140, 556); K.path("M92 416 h36 l6 66 h-48Z", "#fff"); K.fill(a, 88, 468, 44, 24); K.line("#f2c79a", 10, 126, 426, 150, 398); K.line("#7a5a34", 5, 144, 420, 178, 300); K.path("M178 300 q-8 -52 26 -56 q30 6 14 44 q-14 24 -40 12Z", "rgba(255,255,255,.7)"); K.disc("#f2c79a", 110, 396, 19); K.oval("#e8c66a", 110, 386, 38, 9); K.path("M90 386 Q110 350 130 386Z", "#e8c66a"); K.fill(a, 91, 380, 38, 6); g.lineCap = "butt";
      K.text("ぼくの", 22, 86, 66, "#fff", { edge: k, ew: 16 }); K.text("なつやすみ", 22, 156, 66, y, { edge: k, ew: 16, max: 356 }); K.text("Boku no Natsuyasumi", 200, 586, 24, "#fff", { align: "center" });
    },
    // Vib-Ribbon: six lines and a bad attitude
    13(g, [k, w, a], K, r) {
      K.fill(k); K.path("M-10 214 C80 130 130 320 220 226 S350 150 420 236 V276 C350 190 310 318 220 268 S80 180 -10 256Z", a);
      g.lineJoin = "miter"; const wob = (pts, l) => { for (let n = 0; n < 2; n++) K.line(n ? "#fff" : w, l, ...pts.map(p => p + (r() - .5) * 5)); };
      wob([-10, 470, 52, 470, 52, 520, 96, 520, 96, 470, 300, 470, 300, 408, 348, 408, 348, 470, 410, 470], 4);
      const ring = q => { const c = []; for (let n = 0; n <= 18; n++) c.push(184 + Math.cos(n / 18 * TAU) * q, 384 + Math.sin(n / 18 * TAU) * q); wob(c, 4); }; ring(84); ring(26); ring(9); for (let n = 0; n < 7; n++) { const q = n / 7 * TAU + .3; wob([184 + Math.cos(q) * 40, 384 + Math.sin(q) * 40, 184 + Math.cos(q) * 70, 384 + Math.sin(q) * 70], 3); } wob([60, 330, 92, 340], 3); wob([52, 376, 88, 378], 3); wob([58, 424, 90, 416], 3);
      for (let n = 0; n < 26; n++) K.fill("rgba(255,255,255,.5)", r() * W, r() * H, 2, 2);
      K.text("ビブリボン", 200, 104, 74, "#fff", { align: "center", max: 366 }); K.text("Vib-Ribbon", 200, 572, 42, "#fff", { align: "center" });
    },
    // Chulip: the flower is doing it too
    14(g, [k, p, gr, l], K) {
      K.fill(l); K.disc("#fff", 206, 262, 176); K.fill(gr, 0, 500, W, 100); K.path("M196 520 Q216 420 204 340 h20 Q236 430 214 520Z", "#5d8a2c"); K.path("M208 500 Q110 470 84 366 Q180 392 212 480Z", "#5d8a2c"); K.path("M212 500 Q300 480 338 392 Q246 404 212 480Z", "#7aa83e");
      K.path("M92 250 C96 176 130 136 168 152 Q192 162 206 184 Q220 162 244 152 C282 136 316 176 322 250 C262 230 160 230 92 250Z", "#d2304f"); K.path("M92 250 C124 348 176 364 206 364 C238 364 290 348 322 250 C262 262 160 262 92 250Z", p); K.path("M92 250 C160 230 262 230 322 250 C262 264 160 264 92 250Z", k); K.path("M150 304 Q206 338 262 300", "#fff", 9); K.path("M136 190 Q150 172 166 178", "#fff", 7);
      for (const [x, y, s] of [[60, 420, 1], [348, 470, .8], [36, 210, .7]]) { g.save(); g.translate(x, y); g.scale(s, s); K.path("M0 18 C-34 -8 -16 -32 0 -14 C16 -32 34 -8 0 18Z", "#d2304f"); g.restore(); }
      K.text("チュウリップ", 200, 88, 64, "#d2304f", { align: "center", max: 368, edge: "#fff", ew: 16 }); K.fill(k, 0, 536, W, 64); K.text("Chulip", 200, 583, 40, p, { align: "center" });
    },
    // Kowloon's Gate: signs all the way up
    15(g, [k, y, a, gr], K, r) {
      K.fill(gr); K.poly(y, 170, 0, 230, 0, 262, 600, 138, 600); K.poly("#fffbd0", 188, 0, 212, 0, 226, 600, 174, 600);
      for (const s of [0, 1]) { g.save(); if (s) { g.translate(W, 0); g.scale(-1, 1); } for (let n = 0; n < 15; n++) { const w = 118 + r() * 46, yy = n * 41 - 6; K.fill(n % 2 ? "#0b2d1c" : k, 0, yy, w, 42); for (let q = 0; q < 4; q++) { const lit = r(); K.fill(lit < .3 ? y : lit < .4 ? a : "#17452d", 8 + q * 28, yy + 9, 19, 21); K.fill(k, 17 + q * 28, yy + 9, 2, 21); } if (r() < .5) K.fill("#4a5a52", w - 4, yy + 12, 16, 15); } g.restore(); }
      for (const [t, x, yy, c, h] of [["龍", 124, 210, a, 1], ["鳳", 236, 300, a, 1], ["虎", 116, 386, y, 0], ["亀", 244, 440, y, 0]]) { K.fill(k, x - 4, yy - 4, 48, 54); K.fill(c, x, yy, 40, 46); K.text(t, x + 20, yy + 36, 33, h ? "#fff" : k, { align: "center" }); }
      for (let n = 0; n < 6; n++) K.path(`M${100 + n * 6} ${150 + n * 48} Q200 ${190 + n * 52} ${304 - n * 4} ${140 + n * 50}`, k, 2); K.path("M184 600 V548 Q184 532 200 532 Q216 532 216 548 V600Z", k); K.disc(k, 200, 520, 11);
      K.fill(a, 0, 40, W, 92); K.text("クーロンズ・ゲート", 200, 106, 58, "#fff", { align: "center", max: 374 }); K.text("Kowloon's Gate", 200, 584, 30, y, { align: "center", edge: k, ew: 12 });
    },
    // Linda Cubed: pairs only, and hurry up
    16(g, [k, l, a, o], K, r) {
      K.fill(k); for (let n = 0; n < 50; n++) K.fill(l, r() * W, r() * 420, 2, 2); K.path("M0 520 Q200 420 400 520 V600 H0Z", "#2b6a4e");
      K.poly(o, 400, 60, 400, 190, 300, 214); K.poly(a, 400, 92, 400, 160, 296, 210); K.disc(a, 292, 212, 38); K.disc("#8d2a35", 284, 220, 28); K.disc(a, 276, 212, 7);
      K.poly(l, 176, 214, 310, 280, 176, 346, 42, 280); K.poly(o, 42, 280, 176, 346, 176, 506, 42, 440); K.poly(a, 310, 280, 176, 346, 176, 506, 310, 440);
      const paw = (m) => { g.save(); g.transform(...m); K.oval(k, 0, 14, 27, 22); K.disc(k, -29, -8, 11); K.disc(k, -11, -25, 12); K.disc(k, 11, -25, 12); K.disc(k, 29, -8, 11); g.restore(); }; paw([1, .49, 0, 1, 108, 394]); paw([1, -.49, 0, 1, 244, 394]); paw([.8, .4, -.8, .4, 176, 280]);
      for (const s of [1, -1]) { g.save(); g.translate(s > 0 ? 330 : 372, 506); g.scale(s * .8, .8); K.oval(l, 0, 0, 23, 13); K.line(l, 7, 14, -4, 24, -34); K.oval(l, 29, -37, 11, 7); for (const x of [-15, -6, 8, 16]) K.line(l, 4, x, 4, x, 32); g.restore(); }
      K.text("リンダ", 22, 92, 82, l, { edge: k, ew: 10 }); K.text("キューブ", 22, 156, 56, a); K.text("Linda³ Again", 200, 580, 36, l, { align: "center" });
    },
    // Segagaga: head office has left the building
    17(g, [b, y, v, k], K, r) {
      K.fill(y); for (let n = 0; n < 16; n++) { const t = n / 16 * TAU; K.poly("#fbb055", 206, 410, 206 + 700 * Math.cos(t), 410 + 700 * Math.sin(t), 206 + 700 * Math.cos(t + .19), 410 + 700 * Math.sin(t + .19)); }
      for (const [x, yy, q] of [[60, 560, 62], [140, 580, 70], [226, 566, 74], [310, 584, 72], [382, 556, 60]]) K.disc("#fff", x, yy, q);
      g.save(); g.translate(208, 386); g.rotate(.13); K.poly("#f15a30", -44, 118, 44, 118, 0, 214); K.poly("#fff200", -24, 118, 24, 118, 0, 176); K.poly(v, -62, 118, -62, 30, -112, 130); K.poly(v, 62, 118, 62, 30, 112, 130); K.fill(b, -62, -120, 124, 240); K.poly(v, -62, -120, 0, -192, 62, -120); for (let q = 0; q < 8; q++) for (let n = 0; n < 5; n++) K.fill(r() < .55 ? "#fff2c8" : "#0f2a5c", -52 + n * 22, -106 + q * 27, 15, 17); K.line("#fff", 7, -20, 60, 20, 60); g.restore();
      g.save(); g.translate(70, 486); g.rotate(-.3); K.disc("#f2c79a", 0, -40, 13); K.poly(k, -13, -26, 13, -26, 15, 14, -15, 14); K.poly("#fff", -4, -26, 4, -26, 0, -6); g.lineCap = "round"; K.line(k, 7, -10, -20, -30, -46); K.line(k, 7, 10, -20, 34, -40); K.line(k, 8, -8, 12, -20, 40); K.line(k, 8, 8, 12, 24, 34); g.lineCap = "butt"; g.restore();
      g.save(); g.translate(20, 116); g.rotate(-.05); K.text("セガガガ", 0, 0, 96, "#fff", { edge: b, ew: 22, max: 356 }); g.restore(); K.text("Segagaga", 384, 584, 34, b, { align: "right", edge: "#fff", ew: 10 });
    },
    // Cat Soup: dinner is also the boat
    18(g, [k, o, p, b], K) {
      K.fill(p); K.disc("#fff", 306, 200, 58); K.disc(p, 288, 186, 52); for (let n = 0; n < 5; n++) K.path(`M-20 ${452 + n * 32} Q40 ${424 + n * 32} 100 ${452 + n * 32} T220 ${452 + n * 32} T340 ${452 + n * 32} T460 ${452 + n * 32} V620 H-20Z`, ["#d58a2e", b, "#7d5a22", "#5d4620", k][n]);
      const tail = (x, y, q) => { K.path(`M${x} ${y} C${x - 60 * q} ${y - 40} ${x + 66 * q} ${y - 110} ${x - 6 * q} ${y - 170}`, k, 25); K.disc(k, x - 6 * q, y - 170, 12); K.path(`M${x + 7 * q} ${y - 112} C${x + 16 * q} ${y - 136} ${x + 4 * q} ${y - 152} ${x - 6 * q} ${y - 170}`, o, 9); }; tail(142, 382, 1); tail(262, 384, -1);
      K.path("M44 372 H356 Q346 494 252 510 H148 Q54 494 44 372Z", k); K.path("M54 380 H346 Q334 486 250 500 H150 Q66 486 54 380Z", o); K.path("M64 416 Q200 446 336 416", "#fff", 11); K.oval(k, 200, 374, 156, 15); K.oval("#d2473c", 200, 375, 146, 10);
      K.text("ねこぢる草", 200, 96, 72, k, { align: "center", max: 366 }); K.text("Cat Soup", 200, 582, 38, "#fff", { align: "center" });
    },
    // Angel's Egg: don't drop it
    19(g, [k, w, b], K) {
      K.fill(k); K.fill("#0d2147", 0, 300, W, 300); for (let n = 0; n < 7; n++) { const x = n * 62 - 10, h = 150 + (n * 83) % 130; K.path(`M${x} 600 V${600 - h} Q${x + 27} ${540 - h} ${x + 54} ${600 - h} V600Z`, n % 2 ? "#142b57" : "#0a1a3b"); K.path(`M${x + 20} ${660 - h} v-14 q7 -14 14 0 v14Z`, "#37507f"); }
      const fish = (x, y, s) => { g.save(); g.translate(x, y); g.scale(s, s); K.path("M-90 0 Q-20 -46 60 -6 L100 -32 L92 0 L100 32 L60 6 Q-20 46 -90 0Z", "rgba(2,8,24,.72)"); g.restore(); }; fish(92, 408, 1); fish(330, 356, -.8); fish(330, 480, .7);
      K.path("M200 92 C288 92 322 230 322 292 A122 128 0 0 1 78 292 C78 230 112 92 200 92Z", w); K.path("M200 92 C288 92 322 230 322 292 A122 128 0 0 1 200 420 C286 380 286 180 200 92Z", b); K.path("M150 290 Q150 226 206 226 Q258 230 256 292 Q250 346 200 346 Q168 344 158 318 L186 306 Q160 306 150 290Z", "rgba(5,18,48,.32)"); K.disc("rgba(5,18,48,.5)", 184, 262, 6);
      K.path("M176 600 L184 494 Q200 470 216 494 L240 600Z", "#c98a94"); K.path("M172 560 Q166 448 200 440 Q234 448 230 566 Q218 520 212 486 L188 486 Q184 520 172 560Z", "#fff"); K.oval("#f3dccb", 200, 474, 12, 15); K.oval("#fff", 200, 528, 17, 21);
      K.text("天使の", 24, 70, 44, "#fff"); K.text("たまご", 376, 70, 44, "#fff", { align: "right" }); K.text("Angel's Egg", 200, 584, 26, "#fff", { align: "center", edge: k, ew: 9 });
    },
    // Paranoia Agent: the bat is already bent
    20(g, [k, y, l, s], K, r) {
      K.fill(l); K.disc("#fff", 200, 300, 150); for (let n = 0; n < 9; n++) { const h = 110 + r() * 150; K.fill(n % 2 ? s : "#555b85", n * 47 - 8, 600 - h, 46, h); for (let q = 0; q < h / 24; q++) for (let z = 0; z < 3; z++) if (r() < .35) K.fill(y, n * 47 + z * 13, 610 - h + q * 24, 7, 11); }
      g.lineCap = "round"; g.lineJoin = "round"; const bat = (c, d) => { K.line(c, 22 + d, 84, 500, 132, 408); K.line(c, 34 + d, 132, 408, 192, 336, 176, 296); K.line(c, 56 + d, 176, 296, 262, 220, 318, 156); }; bat(k, 18); bat("#d9a800", 0); g.save(); g.translate(-6, -7); K.line("#fff6a0", 9, 182, 288, 256, 218, 306, 162); g.restore(); K.line(k, 38, 80, 508, 78, 512); g.lineCap = "butt";
      g.save(); g.translate(292, 480); K.path("M-40 -70 H8 L14 -24 Q58 -18 62 12 H-44Z", k); K.path("M-33 -62 H2 L8 -18 Q48 -12 54 4 H-36Z", y); K.line(k, 5, -30, -40, 2, -40); K.line(k, 5, -30, -24, 6, -24); K.fill(k, -46, 10, 110, 9); for (let n = 0; n < 4; n++) { K.disc(k, -34 + n * 28, 32, 14); K.disc("#fff", -34 + n * 28, 32, 5); } g.restore();
      K.fill(k, 0, 34, W, 88); K.text("妄想代理人", 200, 100, 66, y, { align: "center", max: 370 }); K.fill(k, 0, 546, W, 54); K.text("Paranoia Agent", 200, 583, 31, y, { align: "center" });
    },
    // Mushishi: something in the valley is glowing
    21(g, [k, l, gr, p], K, r) {
      K.fill(l); K.path("M0 260 Q100 150 190 232 T400 180 V600 H0Z", "#a0ab7c"); K.path("M0 330 Q130 240 240 322 T400 280 V600 H0Z", gr); K.path("M0 430 Q160 360 400 452 V600 H0Z", "#2f5232");
      for (let n = 0; n < 7; n++) { const x = [18, 58, 352, 386, 318, 96, -4][n], w = [22, 14, 26, 18, 12, 9, 20][n]; K.fill(k, x, 0, w, 600); K.oval(k, x + w / 2, 60 + n * 12, 66, 26); K.oval(k, x + w / 2 + 18, 14 + n * 6, 80, 30); }
      g.lineCap = "round"; for (let n = 0; n < 9; n++) { const y = 250 + n * 30; K.path(`M${60 + n * 8} ${y} C140 ${y - 70} 190 ${y + 60} 262 ${y - 24} S360 ${y - 20} 390 ${y - 60}`, "rgba(246,255,196,.28)", 13); K.path(`M${60 + n * 8} ${y} C140 ${y - 70} 190 ${y + 60} 262 ${y - 24} S360 ${y - 20} 390 ${y - 60}`, "#fbffdc", 3.5); } g.lineCap = "butt"; for (let n = 0; n < 40; n++) K.disc("#fbffdc", 50 + r() * 310, 220 + r() * 330, 1.5 + r() * 4);
      K.path("M0 540 Q200 500 400 546 V600 H0Z", k); g.save(); g.translate(206, 436); K.path("M-26 100 L-20 0 Q0 -16 22 0 L30 100Z", "#e8e4d4"); K.fill("#7a5230", -52, -8, 36, 66); K.line("#4e3219", 3, -52, 12, -16, 12); K.line("#4e3219", 3, -52, 34, -16, 34); K.line(k, 12, -8, 98, -14, 126); K.line(k, 12, 14, 98, 24, 126); K.disc("#f0cfae", 2, -24, 15); K.path("M-18 -20 Q-20 -48 4 -46 Q26 -44 20 -22 L10 -32 L4 -20 L-4 -32Z", "#fff"); g.restore();
      K.text("蟲", 200, 118, 104, p, { align: "center", edge: l, ew: 14 }); K.text("師", 200, 222, 104, p, { align: "center", edge: l, ew: 14 }); K.text("Mushishi", 200, 586, 34, l, { align: "center" });
    },
    // Princess Tutu: big shoes to fill
    22(g, [k, p, w, b], K) {
      K.fill(p); K.poly(k, 0, 0, 78, 0, 38, 470, 0, 500); K.poly(k, 400, 0, 322, 0, 362, 470, 400, 500); for (const x of [18, 44]) { K.line("#a3224f", 5, x, 0, x * .5, 470); K.line("#a3224f", 5, 400 - x, 0, 400 - x * .5, 470); }
      K.fill(b, 0, 470, W, 130); for (let n = 0; n < 6; n++) K.line("#8a5442", 3, 0, 486 + n * 22, W, 486 + n * 22); K.oval("#fff3d8", 200, 510, 170, 34);
      for (let n = 0; n < 13; n++) K.oval(n % 2 ? "#fff" : "#f3e3ea", 80 + n * 20, 196 + Math.sin(n / 12 * Math.PI) * 26, 34, 44, (n - 6) * .12);
      const leg = (x, rot) => { g.save(); g.translate(x, 226); g.rotate(rot); K.path("M-22 -10 Q-20 130 -10 190 L10 190 Q22 120 22 -10Z", "#f7dcc8"); K.path("M-14 170 L14 170 Q14 230 6 274 H-6 Q-14 226 -14 170Z", "#e0637f"); K.path("M-15 178 L14 150 M-14 152 L15 180 M-17 126 L17 150 M-17 150 L17 124", "#e0637f", 5); g.restore(); }; leg(176, .03); leg(226, -.09);
      g.save(); g.translate(308, 486); K.oval("#f7d23c", 0, 0, 36, 27); K.path("M-34 -6 L-50 -20 L-26 -18Z", "#f7d23c"); K.disc("#f7d23c", 22, -32, 21); K.poly("#ec7a24", 38, -38, 60, -30, 38, -24); K.disc("#111", 27, -37, 3.6); K.path("M20 -52 q-4 -18 8 -20", "#f7d23c", 5); K.path("M-10 -4 q12 16 24 0", "#d9ac1c", 5); K.line("#ec7a24", 5, -6, 25, -6, 38); K.line("#ec7a24", 5, 10, 25, 10, 38); K.disc("#d2304f", 12, -12, 6); g.restore();
      K.text("プリンセス", 200, 78, 58, k, { align: "center", edge: "#fff", ew: 16 }); K.text("チュチュ", 200, 142, 62, "#d2304f", { align: "center", edge: "#fff", ew: 16 }); K.text("Princess Tutu", 200, 584, 32, "#fff", { align: "center", edge: k, ew: 11 });
    },
    // Dennou Coil: the town is loading
    23(g, [k, o, l], K, r) {
      K.fill(o); K.disc("#fff0d0", 200, 236, 92); for (let n = 0; n < 6; n++) K.fill("#fbb27e", 0, 150 + n * 30, W, 5 + n); K.fill(l, 0, 420, W, 180);
      for (let n = 0; n < 8; n++) { const x = n * 54 - 14, h = 44 + (n * 37) % 46; K.fill("#6f5a48", x, 420 - h, 50, h + 6); K.poly(k, x - 5, 420 - h, x + 25, 392 - h, x + 55, 420 - h); if (n % 3) K.fill("#ffe7a8", x + 14, 436 - h, 13, 13); }
      K.line(k, 5, 48, 200, 48, 430); K.line(k, 5, 24, 222, 72, 222); K.path("M48 222 Q220 300 410 214", k, 2.5); K.path("M70 222 Q230 320 410 240", k, 2.5);
      const lens = x => { K.path(`M${x} 330 h130 q16 0 16 16 v58 q0 44 -48 44 h-66 q-48 0 -48 -44 v-58 q0 -16 16 -16Z`, k); g.save(); g.beginPath(); g.rect(x - 2, 344, 134, 90); g.clip(); K.fill("#0f7f86", x - 10, 340, 160, 100); for (let n = 0; n < 9; n++) K.line("#46d5cf", 1.5, x - 10 + n * 18, 340, x - 10 + n * 18, 440); for (let n = 0; n < 6; n++) K.line("#46d5cf", 1.5, x - 10, 346 + n * 17, x + 150, 346 + n * 17); for (let n = 0; n < 13; n++) K.fill(["#fff", "#051230", "#9ffcf0"][n % 3], x + ((r() * 7) | 0) * 18 - 10, 346 + ((r() * 5) | 0) * 17, 18, 17); K.poly("rgba(255,255,255,.4)", x + 6, 344, x + 40, 344, x + 6, 400); g.restore(); }; lens(40); lens(230); K.path("M184 366 Q200 348 216 366", k, 13);
      for (let n = 0; n < 30; n++) K.fill(n % 3 ? k : "#fff", ((r() * 22) | 0) * 18, 470 + ((r() * 4) | 0) * 18, 18, 18);
      K.text("電脳コイル", 200, 98, 70, k, { align: "center", max: 368, edge: "#fff0d0", ew: 14 }); K.fill(k, 0, 544, W, 56); K.text("Dennou Coil", 200, 583, 34, o, { align: "center" });
    },
    // Pong: a match on a set in a dark bar, nobody else in the room
    24(g, [k, m, b], K) {
      K.fill(b); for (let n = 0; n < 9; n++) K.fill(n % 2 ? "#8f5a44" : b, 0, n * 68, W, 68); for (let n = 0; n < 26; n++) K.path(`M0 ${n * 24} q100 ${n % 3 * 5 - 5} 200 0 t200 0`, "rgba(17,19,20,.16)", 2);
      K.path("M34 150 q166 -26 332 0 q18 150 0 300 q-166 26 -332 0 q-18 -150 0 -300Z", k); K.path("M54 170 q146 -20 292 0 q14 130 0 260 q-146 20 -292 0 q-14 -130 0 -260Z", "#1d2624");
      for (let n = 0; n < 12; n++) K.fill(m, 196, 178 + n * 21, 8, 12); K.fill(m, 82, 226, 14, 74); K.fill(m, 304, 316, 14, 74); K.fill("#fff", 244, 304, 16, 16); for (let n = 1; n < 6; n++) K.fill(`rgba(180,205,194,${.5 - n * .08})`, 244 - n * 22, 304 - n * 13, 13, 13);
      K.text("7", 150, 238, 54, m, { align: "center" }); K.text("7", 250, 238, 54, m, { align: "center" });
      for (const x of [110, 290]) { K.disc(k, x, 516, 34); K.disc("#d8d2c0", x, 512, 25); K.line(k, 5, x, 512, x + (x < 200 ? 14 : -10), 494); }
      K.text("PONG", 200, 118, 124, m, { align: "center", edge: k, ew: 18, max: 350 });
      K.text("Avoid missing ball", 200, 580, 23, k, { font: BIZ, align: "center" });
    },
    // Asteroids: light on glass
    25(g, [k, i, b, m], K, r) {
      K.fill("#151d14"); const rock = (x, y, q, col, w) => { const p = []; for (let n = 0; n < 11; n++) { const t = n / 11 * TAU, d = q * (.72 + r() * .4); p.push(x + Math.cos(t) * d, y + Math.sin(t) * d); } p.push(p[0], p[1]); g.save(); g.shadowColor = col; g.shadowBlur = 16; K.line(col, w, ...p); K.line(col, w * .5, ...p); g.restore(); };
      for (let n = 0; n < 40; n++) K.fill(b, r() * W, r() * H, 2, 2);
      rock(310, 210, 104, i, 5); rock(70, 330, 72, b, 5); rock(330, 420, 48, i, 4); rock(120, 190, 28, m, 4); rock(206, 540, 38, b, 4); rock(38, 500, 24, i, 4);
      g.save(); g.translate(196, 372); g.rotate(.5); g.shadowColor = "#fff"; g.shadowBlur = 20; K.line("#fff", 6, 0, -46, 30, 40, 0, 22, -30, 40, 0, -46); K.line(m, 5, -12, 34, 0, 66, 12, 34); g.restore(); for (let n = 0; n < 4; n++) K.disc("#fff", 226 + n * 17, 318 - n * 31, 5);
      K.text("ASTEROIDS", 200, 92, 66, i, { align: "center", max: 364 }); K.fill(i, 18, 104, 364, 5);
    },
    // Robotron: 2084: one of you, all of them
    26(g, [k, l, a, t], K, r) {
      K.fill(k); K.path("M14 128 h372 v456 h-372Z", a, 12); K.path("M27 141 h346 v430 h-346Z", l, 4);
      const grunt = (x, y, c, e) => { K.fill(c, x - 13, y - 22, 26, 22); K.fill(c, x - 19, y + 2, 38, 24); K.fill(c, x - 13, y + 28, 9, 14); K.fill(c, x + 4, y + 28, 9, 14); K.fill(e, x - 8, y - 15, 6, 6); K.fill(e, x + 3, y - 15, 6, 6); };
      for (let y = 0; y < 7; y++) for (let x = 0; x < 6; x++) { const X = 62 + x * 55 + (r() * 12 - 6), Y = 186 + y * 58 + (r() * 12 - 6); if (Math.hypot(X - 200, Y - 366) > 78) grunt(X, Y, [a, t, l][(x + y) % 3], k); }
      for (let n = 0; n < 8; n++) { const q = n / 8 * TAU; K.line("#fff", 7, 200 + Math.cos(q) * 44, 366 + Math.sin(q) * 44, 200 + Math.cos(q) * 66, 366 + Math.sin(q) * 66); }
      K.fill("#fff", 188, 338, 24, 20); K.fill(a, 193, 344, 5, 6); K.fill(a, 202, 344, 5, 6); K.fill("#fff", 183, 362, 34, 20); K.fill("#fff", 188, 384, 9, 14); K.fill("#fff", 203, 384, 9, 14);
      K.text("ROBOTRON", 200, 76, 70, l, { align: "center", max: 370 }); K.text("2084", 200, 116, 34, a, { align: "center" });
    },
    // Elite: the slot is spinning and so are you
    27(g, [k, c, y, b], K, r) {
      K.fill(k); for (let n = 0; n < 70; n++) K.fill(n % 5 ? "#fff" : y, r() * W, r() * 450, 2, 2); K.disc(b, 420, 420, 210); K.disc("#8d5117", 452, 440, 200);
      g.save(); g.translate(188, 270); g.rotate(-.32); const o = [[-128, -52], [-52, -128], [52, -128], [128, -52], [128, 52], [52, 128], [-52, 128], [-128, 52]]; K.poly("#10292b", ...o.flat()); K.line(c, 6, ...o.flat(), ...o[0]); for (const [x, q] of o) { K.line(c, 3, x, q, x * .56, q * .56); } K.line(c, 4, ...o.map(([x, q]) => [x * .56, q * .56]).flat(), o[0][0] * .56, o[0][1] * .56); K.fill(k, -44, -13, 88, 26); K.path("M-44 -13 h88 v26 h-88Z", y, 5); g.restore();
      K.path("M0 474 Q200 430 400 474 V600 H0Z", "#2b2a2a"); K.path("M0 474 Q200 430 400 474", y, 5); K.oval(k, 200, 516, 88, 36); K.path("M112 516 a88 36 0 1 0 176 0 a88 36 0 1 0 -176 0", c, 3); K.line(c, 2, 200, 480, 200, 552); K.line(c, 2, 112, 516, 288, 516); K.line(y, 4, 232, 506, 232, 484); K.fill(y, 228, 480, 9, 7); for (let n = 0; n < 5; n++) { K.fill(b, 24, 494 + n * 17, 30 + (n * 23) % 46, 9); K.fill(c, 304, 494 + n * 17, 26 + (n * 31) % 50, 9); }
      K.text("ELITE", 200, 108, 116, y, { align: "center", max: 360, edge: k, ew: 14 }); K.text("Right on, Commander", 200, 588, 19, "#fff", { font: BIZ, align: "center" });
    },
    // Prince of Persia: the step after the last step
    28(g, [k, i, o, u], K, r) {
      K.fill(k); K.path("M90 420 V250 Q90 130 200 100 Q310 130 310 250 V420Z", "#46553c"); K.path("M108 420 V254 Q108 152 200 124 Q292 152 292 254 V420Z", "#101a2c"); K.disc(i, 234, 214, 34); K.disc("#101a2c", 248, 206, 30); for (let n = 0; n < 16; n++) K.fill(i, 120 + r() * 160, 160 + r() * 200, 2, 2);
      const brick = (x, y, w, h) => { for (let q = 0; q < h; q += 24) for (let n = -1; n < w / 48; n++) { const X = Math.max(x, x + n * 48 + (q / 24 % 2) * 24), E = Math.min(x + w, x + n * 48 + (q / 24 % 2) * 24 + 45); if (E > X) K.fill([u, "#75702c", "#8e8939"][(r() * 3) | 0], X, y + q, E - X, 21); } }; brick(0, 420, 150, 180); brick(284, 420, 116, 180);
      for (let n = 0; n < 7; n++) K.poly(i, 154 + n * 19, 600, 162 + n * 19, 520, 170 + n * 19, 600);
      g.save(); g.translate(214, 330); g.rotate(.12); K.disc(o, 8, -72, 15); K.path("M-6 -76 q14 -20 30 -2 l-4 6 q-14 -8 -26 0Z", "#fff"); K.path("M-10 -56 h34 l6 52 h-42Z", "#fff"); K.line("#fff", 17, 14, -6, 58, 22, 92, 10); K.line("#fff", 17, -4, -6, -40, 26, -76, 34); K.line("#fff", 12, 18, -46, 52, -62, 82, -82); K.line("#fff", 12, -4, -46, -34, -24, -58, -40); K.disc(o, 86, -86, 7); K.disc(o, -62, -44, 7); K.fill(o, 88, 4, 18, 10); K.fill(o, -92, 30, 18, 10); g.restore();
      for (const x of [44, 356]) { K.fill(o, x - 5, 300, 10, 44); K.path(`M${x} 262 q22 24 0 42 q-22 -18 0 -42Z`, "#f8c25a"); }
      K.text("Prince of", 24, 58, 46, i); K.text("Persia", 24, 108, 60, o, { edge: k, ew: 10 });
    },
    // Another World: the water, and what's in it
    29(g, [p, y, s, m], K, r) {
      K.fill(p); K.disc(m, 272, 178, 92); K.disc("#d3bfc8", 262, 168, 78); K.poly("#6b2a5f", 0, 330, 60, 190, 96, 240, 140, 130, 196, 300, 250, 250, 320, 330, 400, 220, 400, 420, 0, 420); K.poly(s, 0, 380, 80, 280, 130, 330, 180, 270, 250, 380, 340, 310, 400, 370, 400, 440, 0, 440);
      K.poly("#1c0818", 0, 420, 400, 420, 400, 600, 0, 600); for (let n = 0; n < 9; n++) K.poly("#3b1f38", 20 + n * 43, 440 + (n * 29) % 90, 76 + n * 43, 437 + (n * 29) % 90, 60 + n * 43, 444 + (n * 29) % 90);
      for (const [x, h, d] of [[60, 180, 1], [340, 220, -1], [296, 120, -1]]) K.path(`M${x - 20} 600 Q${x + 26 * d} ${560 - h * .3} ${x - 8 * d} ${560 - h * .6} T${x + 34 * d} ${560 - h} Q${x + 8 * d} ${566 - h * .6} ${x + 40 * d} ${560 - h * .3} T${x + 24} 600Z`, "#0c0209");
      K.poly("#1c0818", 156, 430, 162, 382, 178, 366, 196, 366, 210, 384, 214, 430); K.poly(y, 178, 366, 174, 344, 184, 332, 198, 338, 198, 356, 192, 366); K.poly("#c2432c", 172, 346, 172, 330, 188, 322, 202, 334, 184, 338); K.poly("#e9e2da", 162, 382, 178, 366, 184, 420, 158, 424);
      K.text("ANOTHER", 24, 66, 60, y, { max: 352 }); K.text("WORLD", 24, 124, 60, y, { max: 352 });
    },
    // EarthBound: call home
    30(g, [k, l, a, e], K, r) {
      K.fill(l); for (let n = 0; n < 8; n++) K.path(`M0 ${40 + n * 42} Q100 ${n % 2 ? 90 + n * 42 : -10 + n * 42} 200 ${40 + n * 42} T400 ${40 + n * 42}`, n % 2 ? "#f9a69d" : a, 13);
      K.path("M0 400 Q90 330 210 372 T400 340 V600 H0Z", e); K.path("M0 470 Q160 410 400 462 V600 H0Z", "#0a6b5f"); K.poly("#f6dcb4", 120, 600, 214, 440, 236, 440, 300, 600);
      for (const [x, y, c] of [[40, 372, "#fff"], [292, 366, "#ffd98a"], [330, 420, "#fff"]]) { K.fill(c, x, y, 62, 46); K.poly(k, x - 8, y, x + 31, y - 30, x + 70, y); K.fill(a, x + 24, y + 20, 15, 26); K.fill("#8fd0e0", x + 6, y + 12, 13, 13); }
      const X = 206, Y = 486; K.oval("rgba(0,0,0,.3)", X, Y + 66, 84, 13); K.path(`M${X - 66} ${Y + 62} Q${X - 58} ${Y - 26} ${X - 28} ${Y - 34} H${X + 28} Q${X + 58} ${Y - 26} ${X + 66} ${Y + 62}Z`, a); K.disc("#fff", X, Y + 18, 33); for (let n = 0; n < 10; n++) K.disc(k, X + Math.cos(n * .55 - 2.2) * 23, Y + 18 + Math.sin(n * .55 - 2.2) * 23, 4.5); K.disc(a, X, Y + 18, 10); K.path(`M${X - 82} ${Y - 34} q4 -34 40 -34 h84 q36 0 40 34 q-2 16 -26 14 q-10 -18 -28 -18 h-56 q-18 0 -28 18 q-24 2 -26 -14Z`, k); K.path(`M${X + 64} ${Y + 54} q40 24 50 -8 t40 6 t46 20`, k, 6);
      K.text("Earth", 200, 106, 104, "#fff", { align: "center", edge: k, ew: 20, max: 340 }); K.text("Bound", 200, 200, 104, "#ffe27a", { align: "center", edge: k, ew: 20, max: 340 });
    },
    // Deus Ex: long coat, no eye contact
    31(g, [k, y, l, m], K, r) {
      K.fill(k); K.path("M0 0 H400 V360 H0Z", "#1d1a12"); for (let n = 0; n < 12; n++) { const x = n * 36 - 8, h = 90 + (n * 67) % 150; K.fill("#0b0b0a", x, 420 - h, 33, h); for (let q = 0; q < h / 15 - 1; q++) for (let c = 0; c < 3; c++) if (r() > .6) K.fill(r() > .7 ? l : y, x + 5 + c * 9, 428 - h + q * 15, 5, 7); }
      K.poly(m, 0, 420, 400, 420, 400, 600, 0, 600); K.poly("#4b0f08", 0, 470, 400, 440, 400, 600, 0, 600);
      K.poly(k, 118, 600, 140, 330, 172, 300, 228, 300, 260, 330, 286, 600); K.poly("#2a2722", 140, 330, 172, 300, 196, 600, 130, 600); K.poly(y, 196, 306, 204, 306, 208, 600, 192, 600); K.path("M168 246 q32 -52 64 0 v32 q-10 34 -32 36 q-22 -2 -32 -36Z", k); K.poly(k, 128, 250, 272, 250, 262, 238, 236, 234, 228, 194, 172, 194, 164, 234, 138, 238); K.fill(m, 168, 224, 64, 9); K.poly(k, 150, 330, 166, 286, 184, 316, 176, 352); K.poly(k, 250, 330, 234, 286, 216, 316, 224, 352);
      K.poly(y, 200, 30, 262, 132, 138, 132); K.poly("#1d1a12", 200, 54, 243, 122, 157, 122); K.oval(y, 200, 102, 20, 11); K.disc(k, 200, 102, 8);
      K.fill(y, 0, 524, W, 76); K.text("DEUS EX", 200, 585, 66, k, { align: "center", max: 360 });
    },
    // Psychonauts: somebody else's street
    32(g, [p, o, s], K, r) {
      K.fill(o); K.disc("#e9bd99", 200, 300, 190); g.save(); g.translate(200, 318);
      for (let n = 0; n < 9; n++) { g.save(); g.rotate(n / 9 * TAU); const h = 60 + (n * 31) % 40; K.poly(p, -38, -118, 38, -118, 33, -118 - h, -33, -118 - h); K.poly("#8f2f7d", -46, -118 - h, 0, -154 - h, 46, -118 - h); K.fill("#ffe08a", -20, -160, 13, 17); K.fill("#ffe08a", 8, -160, 13, 17); g.restore(); }
      K.disc(p, 0, 0, 122); K.path("M0 0 m-96 0 a96 96 0 1 1 96 96 a74 74 0 1 1 74 -74 a54 54 0 1 1 -54 54 a34 34 0 1 1 34 -34", s, 15); g.restore();
      const x = 200, y = 318; K.path(`M${x - 74} ${y} Q${x} ${y - 74} ${x + 74} ${y} Q${x} ${y + 74} ${x - 74} ${y}Z`, "#fff"); K.disc("#24b0a0", x, y, 32); K.disc(p, x, y, 17); K.disc("#fff", x + 11, y - 12, 7); K.path(`M${x - 74} ${y} Q${x} ${y - 74} ${x + 74} ${y}`, p, 9);
      K.fill(p, 0, 536, W, 64); K.text("Psychonauts", 200, 582, 46, "#ffe08a", { align: "center", max: 360 });
    },
    // Spelunky: rope, idol, regret
    33(g, [k, b, o, m], K, r) {
      K.fill("#3a2a1c"); for (let y = 0; y < 15; y++) for (let x = 0; x < 10; x++) { const edge = x < 2 || x > 7 || y > 12 || (y > 6 && y < 9 && x < 4); if (edge) { K.fill(["#8a5320", o, "#a5641f"][(r() * 3) | 0], x * 40, y * 40, 39, 39); K.fill("rgba(255,255,255,.16)", x * 40, y * 40, 39, 5); } else if (r() > .8) K.fill("#4a3724", x * 40 + 6, y * 40 + 9, 24, 14); }
      K.line("#f0dcae", 6, 232, 0, 232, 392); for (let n = 0; n < 16; n++) K.line("#b99a5e", 3, 229, n * 25 + 6, 235, n * 25 + 12);
      for (let n = 4; n > 0; n--) K.disc(`rgba(255,210,60,${.07 + (4 - n) * .05})`, 232, 362, 40 + n * 26); K.path("M206 330 q26 -34 52 0", "#d8d2c0", 6); K.fill(k, 200, 328, 64, 12); K.fill("#ffd23c", 208, 340, 48, 54); K.path("M232 350 q16 20 0 38 q-16 -18 0 -38Z", "#e7633f"); K.line(k, 5, 208, 340, 208, 394); K.line(k, 5, 256, 340, 256, 394); K.fill(k, 200, 392, 64, 14);
      K.path("M110 250 h28 v26 h8 v12 h-44 v-12 h8Z", "#ffd23c"); K.disc(k, 118, 262, 3); K.disc(k, 130, 262, 3); for (let n = 0; n < 6; n++) K.poly(b, 82 + n * 40, 520, 100 + n * 40, 468, 118 + n * 40, 520); K.oval("#1c1310", 280, 200, 26, 12); K.path("M254 200 q-26 -30 -40 -6 q20 -2 26 14Z M306 200 q26 -30 40 -6 q-20 -2 -26 14Z", "#1c1310"); K.disc("#e7633f", 274, 198, 3); K.disc("#e7633f", 286, 198, 3);
      K.text("SPELUNKY", 200, 92, 72, "#ffd23c", { align: "center", max: 360, edge: k, ew: 18 });
    },
    // Outer Wilds: one fire, one sun
    34(g, [k, i, o, s], K, r) {
      K.fill("#141c14"); for (let n = 0; n < 90; n++) K.fill(n % 6 ? s : o, r() * W, r() * 460, n % 9 ? 2 : 4, n % 9 ? 2 : 4); for (let n = 5; n > 0; n--) K.disc(`rgba(241,90,48,${.1 + (5 - n) * .05})`, 286, 218, 48 + n * 17); K.disc(o, 286, 218, 50); K.disc(i, 286, 218, 36);
      K.path("M0 0", s, 2); g.save(); g.translate(286, 218); g.rotate(-.35); for (const [a, q, z, c] of [[128, .3, 9, s], [196, 2.6, 15, "#4f8a83"], [262, 3.5, 12, "#a98a4d"]]) { g.strokeStyle = "rgba(251,230,160,.38)"; g.lineWidth = 2; g.beginPath(); g.ellipse(0, 0, a, a * .42, 0, 0, TAU); g.stroke(); K.disc(c, Math.cos(q) * a, Math.sin(q) * a * .42, z); } g.restore();
      K.path("M-20 520 Q200 420 420 520 V600 H-20Z", k); for (const [x, h] of [[24, 150], [62, 190], [346, 170], [384, 210]]) for (let t = 0; t < 4; t++) K.poly("#0b120b", x, 500 - h + t * h * .19, x - 14 - t * 6, 500 - h * .62 + t * h * .2, x + 14 + t * 6, 500 - h * .62 + t * h * .2);
      K.line("#6b4a2c", 11, 168, 500, 232, 484); K.line("#6b4a2c", 11, 170, 484, 230, 502); K.path("M200 408 q36 44 14 78 q-14 10 -30 0 q-22 -30 16 -78Z", o); K.path("M200 442 q16 24 6 42 q-8 5 -14 0 q-8 -18 8 -42Z", i); K.path("M112 508 q-6 -44 18 -46 q24 2 18 46Z", "#5e6d57"); K.disc("#7ea3a0", 131, 448, 15); K.line("#8a6a42", 3, 142, 472, 188, 446); K.oval("#fff", 190, 445, 8, 6);
      K.text("Outer", 24, 78, 68, i); K.text("Wilds", 24, 146, 68, i); K.text("22 minutes", 200, 578, 22, i, { font: BIZ, align: "center" });
    },
    // Balatro: a hand that shouldn't score that much
    35(g, [k, a, e, b], K, r) {
      K.fill(e); g.save(); g.translate(200, 330); for (let n = 0; n < 26; n++) { g.rotate(TAU / 26); K.path("M0 0 Q90 -120 60 -480 L130 -470 Q150 -130 0 0Z", n % 2 ? "#356038" : "#4f8a4d"); } g.restore();
      const card = (x, y, q, suit, col, t) => { g.save(); g.translate(x, y); g.rotate(q); K.path("M-54 -80 h108 q9 0 9 9 v142 q0 9 -9 9 h-108 q-9 0 -9 -9 v-142 q0 -9 9 -9Z", "rgba(0,0,0,.35)"); g.translate(-4, -6); K.path("M-54 -80 h108 q9 0 9 9 v142 q0 9 -9 9 h-108 q-9 0 -9 -9 v-142 q0 -9 9 -9Z", "#f6f2e4"); K.text(t, -50, -44, 34, col); suit(0, 12, col); g.restore(); };
      const dia = (x, y, c) => K.poly(c, x, y - 38, x + 28, y, x, y + 38, x - 28, y), clu = (x, y, c) => { K.disc(c, x, y - 18, 17); K.disc(c, x - 18, y + 8, 17); K.disc(c, x + 18, y + 8, 17); K.poly(c, x, y - 4, x + 13, y + 36, x - 13, y + 36); };
      card(82, 430, -.34, clu, k, "9"); card(318, 430, .34, dia, "#d8432f", "9"); card(142, 408, -.13, dia, "#d8432f", "9"); card(262, 408, .13, clu, k, "9");
      g.save(); g.translate(200, 262); g.rotate(-.05); K.path("M-70 -100 h140 q10 0 10 10 v190 q0 10 -10 10 h-140 q-10 0 -10 -10 v-190 q0 -10 10 -10Z", "#f6f2e4"); K.fill(b, -68, -88, 136, 186); K.path("M-46 -18 Q-74 -76 -30 -56 Q0 -98 30 -56 Q74 -76 46 -18Z", a); K.path("M0 -78 Q30 -66 30 -56 Q74 -76 46 -18 H0Z", "#6a4a92"); K.disc("#ffd23c", -58, -60, 8); K.disc("#ffd23c", 58, -60, 8); K.disc("#ffd23c", 0, -84, 8); K.oval("#fff", 0, 18, 42, 46); K.disc(k, -15, 8, 6); K.disc(k, 15, 8, 6); K.path("M-24 28 Q0 58 24 28 Q0 40 -24 28Z", "#d8432f"); K.disc("#d8432f", 0, 20, 7); K.text("WILD", 0, 90, 22, k, { align: "center" }); g.restore();
      K.text("BALATRO", 200, 104, 78, "#fff", { align: "center", max: 360, edge: k, ew: 18 }); K.fill(k, 0, 540, W, 60); K.text("x 9999", 200, 584, 40, a, { align: "center" });
    }
  };

  // shelf wear: scuffed edges, a sun-faded side, a crease and a rental sticker
  function wear(g, i, r, rev) {
    const f = g.createLinearGradient(0, 0, W, 0); f.addColorStop(0, "rgba(255,250,225,.2)"); f.addColorStop(.28, "rgba(255,250,225,0)"); g.fillStyle = f; g.fillRect(0, 0, W, H);
    for (let n = 0; n < 130; n++) { const e = (r() * 4) | 0, t = r(); g.fillStyle = `rgba(250,246,232,${.25 + r() * .5})`; const w = 2 + r() * 9, h = 1 + r() * 3; if (e < 2) g.fillRect(e ? W - h : 0, t * H, h, w); else g.fillRect(t * W, e === 2 ? 0 : H - h, w, h); }
    g.strokeStyle = "rgba(255,255,255,.3)"; g.lineWidth = 1; for (let n = 0; n < 7; n++) { const x = r() * W, y = r() * H; g.beginPath(); g.moveTo(x, y); g.lineTo(x + r() * 50 - 25, y + r() * 70); g.stroke(); }
    // the shop's own sticker
    const y = [486, 478, 474, 492, 516, 484, 404, 512, 446, 488, 508, 462, 180, 498, 480, 484, 460, 210, 150, 462, 440, 480, 420, 494, 470, 150, 536, 432, 470, 230, 246, 470, 486, 500, 540, 500][i], x = [324, 18, 322, 18, 18, 324, 326, 326, 326, 18, 326, 320, 326, 18, 18, 18, 14, 326, 18, 326, 18, 326, 18, 326, 330, 22, 326, 322, 326, 326, 14, 326, 18, 326, 326, 326][i];
    g.save(); g.translate(x, y); g.rotate((r() - .5) * .14); g.fillStyle = "#f7f3e4"; g.fillRect(0, 0, 58, 38); g.fillStyle = rev.kind === "game" ? "#cc1236" : "#006eb8"; g.fillRect(0, 0, 58, 13); g.fillStyle = "#111"; g.font = `bold 17px ${BIZ}`; g.textAlign = "center"; g.fillText(String(101 + i * 7), 29, 32); g.fillStyle = "#fff"; g.font = `bold 9px ${BIZ}`; g.fillText("2AM", 29, 10); g.restore();
  }

  const revs = window.ORBIT.reviews;
  const jp = "ミザーナフォールズムーンとんでもクライシス!ギタルマン蚊灰羽連盟ブギーポップキノの旅テクノライズマインド・ゲームレイン2AMORBITぼくのなつやすみビブリボンチュウップクーロンズ・トリダキューセガねこぢる草天使たまご妄想代理人蟲師プスュ電脳龍鳳虎亀";
  const paint = () => revs.map((rev, i) => {
    const c = document.createElement("canvas"); c.width = W; c.height = H;
    const g = c.getContext("2d"), r = rng(911 + i * 131);
    draw[i % 36](g, rev.c, kit(g, rev.c, r), r); wear(g, i % 36, r, rev);
    return c;
  });
  const wait = Promise.race([
    Promise.all([document.fonts.load(`40px "Dela Gothic One"`, jp), document.fonts.load(`20px "BIZ UDPGothic"`, "Mizzurna"), document.fonts.load(`bold 20px "BIZ UDPGothic"`, "101")]).catch(() => {}),
    new Promise(r => setTimeout(r, 3500))
  ]);
  // resolves to { canvas: [...], url: [...] }
  window.orbitCovers = wait.then(() => { const canvas = paint(); return { canvas, url: canvas.map(c => c.toDataURL("image/jpeg", .86)) }; });
  // any <img data-cover="3"> on the page gets its art as soon as it exists
  window.orbitFill = async root => { const { url } = await window.orbitCovers; (root || document).querySelectorAll("img[data-cover]:not([src])").forEach(m => { m.src = url[+m.dataset.cover]; }); };
}
