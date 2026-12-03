/* Motor da apresentação (mesmo do cap27-thread-api): passos, navegação, notas, índice e plano B. Sem dependências. */
(function () {
  const stage = document.getElementById("stage");
  const slides = Array.from(stage.querySelectorAll(".slide"));
  const NOTES = window.NOTES || [];
  const pad = (n) => String(n).padStart(2, "0");
  let cur = 0, step = 0;

  const maxStep = (s) => Number(s.dataset.steps || 0);

  function scale() {
    document.documentElement.style.setProperty("--scale", Math.min(innerWidth / 1920, innerHeight / 1080));
  }
  addEventListener("resize", scale);
  scale();

  function paint() {
    const s = slides[cur];
    s.querySelectorAll("[data-in], [data-out]").forEach((el) => {
      const from = Number(el.getAttribute("data-in") || 0);
      const to = el.hasAttribute("data-out") ? Number(el.getAttribute("data-out")) : Infinity;
      el.classList.toggle("off", !(step >= from && step < to));
    });
    const spots = Array.from(s.querySelectorAll("[data-spot]"));
    const spotting = spots.some((el) => Number(el.dataset.spot) === step);
    spots.forEach((el) => el.classList.toggle("dim", spotting && Number(el.dataset.spot) !== step));
    paintNotes();
  }

  function go(index, toStep, push = true) {
    index = Math.max(0, Math.min(slides.length - 1, index));
    const changed = index !== cur || !slides[index].classList.contains("active");
    cur = index;
    step = Math.max(0, Math.min(maxStep(slides[cur]), toStep || 0));
    if (changed) {
      slides.forEach((s, i) => {
        s.classList.toggle("active", i === cur);
        s.classList.toggle("past", i < cur);
        s.setAttribute("aria-hidden", i === cur ? "false" : "true");
      });
      // ao entrar em um slide, aplica o estado sem animar as construções
      slides[cur].classList.add("instant");
      paint();
      void slides[cur].offsetWidth;
      slides[cur].classList.remove("instant");
    } else {
      paint();
    }
    if (push) {
      try { history.replaceState(null, "", "#" + (cur + 1) + (step ? "." + step : "")); } catch (_) {}
    }
    paintGrid();
    document.getElementById("count").textContent = pad(cur + 1) + " / " + slides.length;
  }

  const next = () => step < maxStep(slides[cur]) ? go(cur, step + 1) : cur < slides.length - 1 && go(cur + 1, 0);
  const prev = () => step > 0 ? go(cur, step - 1) : cur > 0 && go(cur - 1, maxStep(slides[cur - 1]));

  /* ---------- interface ---------- */
  const add = (html) => {
    const t = document.createElement("div");
    t.innerHTML = html.trim();
    return document.body.appendChild(t.firstElementChild);
  };
  const hud = add(`<nav class="hud" aria-label="Controles">
    <button data-do="prev" aria-label="Voltar">←</button><button id="count" data-do="grid"></button><button data-do="next" aria-label="Avançar">→</button>
    <button data-do="grid">Índice (G)</button><button data-do="notes">Notas (N)</button><button data-do="planb">Plano B (P)</button><button data-do="fs">Tela cheia (F)</button></nav>`);
  const notes = add(`<aside class="notes" aria-label="Notas do apresentador"></aside>`);
  const grid = add(`<div class="overlay"><div class="sheet"><h3>Índice <button data-do="close">Fechar (Esc)</button></h3><div class="cards"></div></div></div>`);
  const planb = add(`<div class="overlay"><div class="sheet"><h3>Plano B · saída de uma execução anterior <button data-do="close">Fechar (Esc)</button></h3><pre></pre></div></div>`);
  planb.querySelector("pre").textContent = (window.PLANO_B || "").trim() ||
    "Nenhuma execução salva ainda.\n\nNo ensaio, cole a saída do psql no arquivo assets/plano-b.js.";

  function paintNotes() {
    const n = NOTES[cur];
    if (!n) return;
    notes.innerHTML = `<h4>Integrante ${n.who} · slide ${cur + 1} de ${slides.length}</h4>
      <div class="meta">tempo ${n.time} · termina em ${n.mark}${maxStep(slides[cur]) ? " · passo " + step + " de " + maxStep(slides[cur]) : ""}</div>
      ${n.speech}<p class="trans"><b>Transição:</b> ${n.transition}</p>`;
    let first = null;
    notes.querySelectorAll(".clk").forEach((c) => {
      const k = Number(c.dataset.k);
      c.classList.toggle("done", k <= step);
      c.classList.toggle("next", k === step + 1);
      if (k === step + 1) first = c;
    });
    if (first && notes.classList.contains("open")) first.scrollIntoView({ block: "nearest" });
  }

  const cards = grid.querySelector(".cards");
  slides.forEach((s, i) => {
    const b = document.createElement("button");
    b.innerHTML = `<small>${pad(i + 1)} · ${(NOTES[i] || {}).who || ""}</small>`;
    b.appendChild(document.createTextNode(s.dataset.title));
    b.addEventListener("click", () => { b.blur(); grid.classList.remove("open"); go(i, 0); });
    cards.appendChild(b);
  });
  function paintGrid() { Array.from(cards.children).forEach((c, i) => c.classList.toggle("cur", i === cur)); }

  function fullscreen() {
    if (document.fullscreenElement) document.exitFullscreen();
    else document.documentElement.requestFullscreen?.().catch(() => {});
  }
  const closeAll = () => { notes.classList.remove("open"); grid.classList.remove("open"); planb.classList.remove("open"); };
  const actions = {
    prev, next, fs: fullscreen, close: closeAll,
    notes: () => { notes.classList.toggle("open"); paintNotes(); },
    grid: () => { planb.classList.remove("open"); grid.classList.toggle("open"); },
    planb: () => { grid.classList.remove("open"); planb.classList.toggle("open"); },
  };

  document.addEventListener("click", (e) => {
    const btn = e.target.closest("[data-do]");
    if (btn) { actions[btn.dataset.do](); btn.blur(); return; }
    if (e.target.closest(".notes, .overlay, .hud")) return;
    if (e.clientX < innerWidth * 0.15) prev(); else next();
  });

  document.addEventListener("keydown", (e) => {
    if (e.ctrlKey || e.metaKey || e.altKey) return;
    const k = e.key.length === 1 ? e.key.toLowerCase() : e.key;
    if ((k === " " || k === "Enter") && e.target.closest && e.target.closest("button")) return;
    const blocked = grid.classList.contains("open") || planb.classList.contains("open");
    if (["ArrowRight", "ArrowDown", "PageDown", " ", "Enter"].includes(k)) { e.preventDefault(); if (!blocked) next(); }
    else if (["ArrowLeft", "ArrowUp", "PageUp", "Backspace"].includes(k)) { e.preventDefault(); if (!blocked) prev(); }
    else if (k === "Home") go(0, 0);
    else if (k === "End") go(slides.length - 1, 0);
    else if (k === "n") actions.notes();
    else if (k === "g") actions.grid();
    else if (k === "p") actions.planb();
    else if (k === "f") fullscreen();
    else if (k === "Escape") closeAll();
  });

  let idle;
  document.addEventListener("mousemove", (e) => {
    document.body.classList.remove("idle");
    clearTimeout(idle);
    hud.classList.toggle("show", innerHeight - e.clientY < 90);
    idle = setTimeout(() => { document.body.classList.add("idle"); hud.classList.remove("show"); }, 2600);
  });

  let touchX = null;
  document.addEventListener("touchstart", (e) => { touchX = e.touches[0].clientX; }, { passive: true });
  document.addEventListener("touchend", (e) => {
    if (touchX === null) return;
    const dx = e.changedTouches[0].clientX - touchX;
    touchX = null;
    if (Math.abs(dx) > 50) { e.preventDefault(); dx < 0 ? next() : prev(); }
  });

  function fromHash() {
    const [s, p] = location.hash.slice(1).split(".").map(Number);
    go((s || 1) - 1, p || 0, false);
  }
  addEventListener("hashchange", fromHash);
  fromHash();
})();
