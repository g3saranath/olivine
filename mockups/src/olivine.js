/* Olivine mockups — component renderer. Pages declare placeholders with data-render. */
(() => {
  const q = new URLSearchParams(location.search);
  const theme = q.get('theme') === 'light' ? 'light' : 'dark';
  const pageState = q.get('state') || 'focus';
  const flag = name => q.get(name) === '1';
  document.documentElement.dataset.theme = theme;

  const clamp = (v, a, b) => Math.min(b, Math.max(a, v));
  const f2 = n => Number(n).toFixed(2);

  // One coherent day: focus started 10:18, 1 min of rest banked per 5 focused.
  const D = {
    focus: { label: 'Focus', time: '18:42', total: 25, elapsed: 6.3, overflow: 0, pill: 'Code', eyebrow: 'Focus · Code', note: '1m rest banked', noteRest: true, clock: '10:24', today: '1h 49m', rested: '19m', flowed: '+11m' },
    flow: { label: 'Flow', time: '+03:12', total: 25, elapsed: 25, overflow: 3.2, pill: '5m rest', eyebrow: 'Flow drift · Code', note: '5m rest banked', noteRest: true, clock: '10:46', today: '2h 11m', rested: '19m', flowed: '+14m' },
    break: { label: 'Break', time: '04:15', total: 5, elapsed: 0.75, overflow: 0, pill: 'Look 20 ft away', eyebrow: 'Break · Earned 5m', note: 'Back at 10:51', noteRest: false, clock: '10:47', today: '2h 11m', rested: '20m', flowed: '+14m' },
    paused: { label: 'Paused', time: '18:42', total: 25, elapsed: 6.3, overflow: 0, pill: 'Paused', eyebrow: 'Paused · Code', note: '1m rest banked', noteRest: true, clock: '10:31', today: '1h 49m', rested: '19m', flowed: '+11m' },
  };

  const GLYPH = {
    focus: '<path d="M6 .9 11.1 6 6 11.1.9 6Z"/>',
    flow: '<path d="M6 0c.45 3.1 2.45 5.1 6 6-3.55.9-5.55 2.9-6 6-.45-3.1-2.45-5.1-6-6 3.55-.9 5.55-2.9 6-6Z"/>',
    break: '<circle cx="6" cy="6" r="4.1" fill="none" stroke="currentColor" stroke-width="2.2"/>',
    paused: '<rect x="2.2" y="1.5" width="2.6" height="9" rx="1"/><rect x="7.2" y="1.5" width="2.6" height="9" rx="1"/>',
  };
  const glyph = (s, size = 12) =>
    `<svg class="glyph" width="${size}" height="${size}" viewBox="0 0 12 12" fill="currentColor" aria-hidden="true">${GLYPH[s]}</svg>`;

  const S = 'fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"';
  const ICON = {
    pause: '<rect x="3.5" y="2.5" width="3" height="11" rx="1"/><rect x="9.5" y="2.5" width="3" height="11" rx="1"/>',
    play: '<path d="M4.5 2.6v10.8c0 .5.55.8.97.53l8.3-5.4a.62.62 0 0 0 0-1.06l-8.3-5.4a.62.62 0 0 0-.97.53Z"/>',
    plus: `<path d="M8 3v10M3 8h10" ${S} stroke-width="1.8"/>`,
    skip: '<path d="M2.5 3.2v9.6c0 .45.5.72.88.47l7.12-4.77a.56.56 0 0 0 0-.94L3.38 2.73a.56.56 0 0 0-.88.47Z"/><rect x="11.5" y="2.8" width="2.2" height="10.4" rx="1"/>',
    capsule: `<rect x="1.5" y="4.5" width="13" height="7" rx="3.5" ${S} stroke-width="1.4"/><circle cx="5" cy="8" r="1.4"/>`,
    sound: `<path d="M2 6h2.4L8 3v10L4.4 10H2a.5.5 0 0 1-.5-.5v-3A.5.5 0 0 1 2 6Z"/><path d="M10.5 5.5a3.5 3.5 0 0 1 0 5M12.4 3.6a6.2 6.2 0 0 1 0 8.8" ${S} stroke-width="1.3"/>`,
    moon: '<path d="M13 9.6A5.6 5.6 0 0 1 6.4 3a5.6 5.6 0 1 0 6.6 6.6Z"/>',
    calendar: `<rect x="2" y="3" width="12" height="11" rx="2.2" ${S} stroke-width="1.4"/><path d="M2 6.5h12M5.5 1.6v2.8M10.5 1.6v2.8" ${S} stroke-width="1.4"/>`,
    wifi: `<circle cx="8" cy="12.2" r="1.3"/><path d="M4.8 9.2a4.6 4.6 0 0 1 6.4 0M2.5 6.6a7.9 7.9 0 0 1 11 0" ${S} stroke-width="1.5"/>`,
    battery: `<rect x="1" y="4.5" width="12" height="7" rx="2" ${S} stroke-width="1.1" opacity=".55"/><rect x="2.4" y="5.9" width="7.6" height="4.2" rx="1"/><path d="M14.3 6.8v2.4" ${S} stroke-width="1.3" opacity=".55"/>`,
    search: `<circle cx="7" cy="7" r="4.3" ${S} stroke-width="1.5"/><path d="m10.2 10.2 3.4 3.4" ${S} stroke-width="1.6"/>`,
    control: `<rect x="1.5" y="2.6" width="13" height="4.6" rx="2.3" ${S} stroke-width="1.2"/><circle cx="11.6" cy="4.9" r="1.3"/><rect x="1.5" y="8.8" width="13" height="4.6" rx="2.3" ${S} stroke-width="1.2"/><circle cx="4.4" cy="11.1" r="1.3"/>`,
    folder: '<path d="M1.5 4.2c0-.66.54-1.2 1.2-1.2h3.4l1.5 1.6h5.7c.66 0 1.2.54 1.2 1.2v6.5c0 .66-.54 1.2-1.2 1.2H2.7c-.66 0-1.2-.54-1.2-1.2V4.2Z"/>',
    file: `<path d="M4 1.8h5l3.2 3.2v9.2H4Z" ${S} stroke-width="1.2"/><path d="M9 1.8V5h3.2" ${S} stroke-width="1.2"/>`,
    chevron: `<path d="m6 4 3.5 4L6 12" ${S} stroke-width="1.6"/>`,
    chevronDown: `<path d="m4 6 4 3.5L12 6" ${S} stroke-width="1.6"/>`,
    scroll: `<rect x="3.6" y="1.5" width="3.2" height="7.6" rx="1.6"/><rect x="9.2" y="1.5" width="3.2" height="7.6" rx="1.6"/><path d="M5.2 11.5v3M10.8 11.5v3M3.8 13l1.4 1.5L6.6 13M9.4 13l1.4 1.5 1.4-1.5" ${S} stroke-width="1.2"/>`,
    pencil: `<path d="M10.8 2.4a1.5 1.5 0 0 1 2.1 0l.7.7a1.5 1.5 0 0 1 0 2.1L6 12.8l-3.5.7.7-3.5Z" ${S} stroke-width="1.3"/>`,
    arrow: `<path d="M2 8h11M9 4l4 4-4 4" ${S} stroke-width="1.6"/>`,
    check: `<path d="m3.6 8.4 2.9 2.9 5.9-6.6" ${S} stroke-width="2"/>`,
    keyboard: `<rect x="1.5" y="4" width="13" height="8.5" rx="2" ${S} stroke-width="1.3"/><path d="M4.2 6.8h.1M6.7 6.8h.1M9.2 6.8h.1M11.7 6.8h.1M5 9.7h6" ${S} stroke-width="1.4"/>`,
    timer: `<circle cx="8" cy="9" r="5.4" ${S} stroke-width="1.4"/><path d="M8 9V6.2M6.4 1.8h3.2" ${S} stroke-width="1.4"/>`,
    gear: `<circle cx="8" cy="8" r="2.3" ${S} stroke-width="1.4"/><path d="M8 1.6v2M8 12.4v2M1.6 8h2M12.4 8h2M3.5 3.5l1.4 1.4M11.1 11.1l1.4 1.4M3.5 12.5l1.4-1.4M11.1 4.9l1.4-1.4" ${S} stroke-width="1.4"/>`,
    updown: `<path d="m5 6 3-3 3 3M5 10l3 3 3-3" ${S} stroke-width="1.4"/>`,
  };
  const icon = (n, s = 14) =>
    `<svg class="icon" width="${s}" height="${s}" viewBox="0 0 16 16" fill="currentColor" aria-hidden="true">${ICON[n]}</svg>`;

  /* ---------- Vernier scale: ticks + brass hairline needle ---------- */
  function vernier({ state, w = 110, h = 20, labels = false }) {
    const d = D[state];
    const brk = state === 'break';
    const dense = w >= 160;
    const unit = brk ? 0.5 : dense ? 1 : 2.5;
    const overUnit = dense ? 1 : 2;
    const major = brk ? 1 : 5;
    const cap = state === 'flow' ? 8 : 0;
    const span = d.total + cap;
    const pad = labels ? 6 : 2;
    const lh = labels ? 12 : 0;
    const th = h - lh;
    const X = m => pad + (m / span) * (w - pad * 2);
    const cur = d.elapsed + d.overflow;
    let s = '';
    const n = Math.round(d.total / unit);
    for (let i = 0; i <= n; i++) {
      const m = i * unit;
      const isMajor = Math.abs(m / major - Math.round(m / major)) < 1e-6;
      const len = isMajor ? th * 0.72 : th * 0.4;
      const passed = m <= d.elapsed + 1e-6;
      s += `<rect x="${f2(X(m) - 0.65)}" y="${f2((th - len) / 2)}" width="1.3" height="${f2(len)}" rx=".65" style="fill:${passed ? 'var(--accent)' : 'var(--tick)'}"/>`;
      if (labels && isMajor) s += `<text class="v-label" x="${f2(X(m))}" y="${h - 1}">${m}</text>`;
    }
    if (cap) {
      // The soft horizon: planned end of the block, after which flow drift is measured.
      s += `<rect x="${f2(X(d.total) - 0.9)}" y="0" width="1.8" height="${th}" rx=".9" style="fill:var(--ink-1);opacity:.75"/>`;
      for (let i = overUnit; i <= cap; i += overUnit) {
        const m = d.total + i;
        const len = th * 0.34;
        const on = m <= cur + 1e-6;
        s += `<rect x="${f2(X(m) - 0.65)}" y="${f2((th - len) / 2)}" width="1.3" height="${f2(len)}" rx=".65" style="fill:${on ? 'var(--accent)' : 'var(--tick-faint)'}"/>`;
      }
      if (labels) s += `<text class="v-label" x="${f2(X(span))}" y="${h - 1}">+${cap}</text>`;
    }
    const nx = X(Math.min(cur, span));
    s += `<rect x="${f2(nx - 3.5)}" y="-1" width="7" height="${th + 2}" rx="3.5" style="fill:var(--accent);opacity:.22"/>`;
    s += `<rect x="${f2(nx - 1)}" y="-1" width="2" height="${th + 2}" rx="1" style="fill:var(--accent)"/>`;
    return `<svg class="vernier" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" aria-hidden="true">${s}</svg>`;
  }

  /* ---------- Optical aperture: brass iris that tightens with focus ---------- */
  const APER = { focus: 0.36, flow: 0.2, break: 0.8, paused: 0.36 };
  function aperture(state, size = 26) {
    const c = size / 2;
    const R = size / 2 - 1;
    const r = R * APER[state];
    const n = 6;
    const rot = -Math.PI / 2 + 0.35;
    const V = [...Array(n)].map((_, i) => {
      const a = rot + (i * 2 * Math.PI) / n;
      return [c + r * Math.cos(a), c + r * Math.sin(a)];
    });
    let blades = '';
    for (let i = 0; i < n; i++) {
      const [x1, y1] = V[i];
      const [x2, y2] = V[(i + 1) % n];
      let dx = x2 - x1;
      let dy = y2 - y1;
      const L = Math.hypot(dx, dy);
      dx /= L;
      dy /= L;
      const px = x2 - c;
      const py = y2 - c;
      const b = px * dx + py * dy;
      const t = -b + Math.sqrt(b * b - (px * px + py * py - R * R));
      blades += `M${f2(x1)} ${f2(y1)}L${f2(x2 + t * dx)} ${f2(y2 + t * dy)}`;
    }
    const poly = 'M' + V.map(p => `${f2(p[0])} ${f2(p[1])}`).join('L') + 'Z';
    const circ = `M${f2(c - R)} ${f2(c)}a${f2(R)} ${f2(R)} 0 1 0 ${f2(2 * R)} 0a${f2(R)} ${f2(R)} 0 1 0 ${f2(-2 * R)} 0Z`;
    return `<svg class="aperture" width="${size}" height="${size}" viewBox="0 0 ${size} ${size}" aria-hidden="true">
      <path d="${circ}${poly}" fill-rule="evenodd" style="fill:color-mix(in srgb, var(--accent) 30%, transparent)"/>
      <path d="${blades}" fill="none" stroke-width="1" stroke-linecap="round" style="stroke:var(--accent)"/>
      <circle cx="${c}" cy="${c}" r="${f2(R)}" fill="none" stroke-width="1.4" style="stroke:var(--accent)"/></svg>`;
  }

  /* ---------- Field ledger: 5-minute blocks, olive rest pips ---------- */
  function blocksFor(state) {
    const d = D[state];
    if (state === 'break') return { pips: [...Array(5)].map((_, i) => clamp(d.elapsed - i, 0, 1)) };
    return {
      blocks: [...Array(5)].map((_, i) => clamp((d.elapsed - i * 5) / 5, 0, 1)),
      over: state === 'flow' ? [clamp(d.overflow / 5, 0, 1)] : [],
    };
  }

  function blocksHtml(blocks, over) {
    return blocks.map(f => `<i class="lb${f >= 1 ? ' full' : ''}" style="--f:${f}"></i>`).join('')
      + over.map(f => `<i class="lb over" style="--f:${f}"></i>`).join('');
  }

  function ledgerStrip(state, size = '') {
    const b = blocksFor(state);
    if (b.pips) return `<span class="ledger ${size}">${b.pips.map(f => `<i class="lp" style="--f:${f}"></i>`).join('')}</span>`;
    return `<span class="ledger ${size}">${blocksHtml(b.blocks, b.over)}</span>`;
  }

  function dayRows(state) {
    const rows = [
      { t: '8:12', b: [1, 1, 1, 1, 1], over: [0.8], label: 'Code', min: '29m', rest: 1 },
      { t: '8:46', b: [1, 1, 1, 1, 1], over: [], label: 'Write', min: '25m', rest: 1 },
      { t: '9:17', b: [1, 1, 1, 0.4, 0], over: [], label: 'Review', min: '17m', rest: 1 },
      { t: '9:41', b: [1, 1, 1, 1, 1], over: [1, 0.4], label: 'Code', min: '32m', rest: 1 },
    ];
    const cur = blocksFor(state === 'break' ? 'flow' : state);
    rows.push({
      t: '10:18', b: cur.blocks, over: cur.over, label: 'Code',
      min: state === 'break' ? '28m' : 'now', rest: state === 'break' ? 0.15 : 0, now: state !== 'break',
    });
    return rows;
  }

  function dayLedger(state) {
    return `<div class="day">${dayRows(state).map(r => `
      <div class="day-row${r.now ? ' now' : ''}">
        <span class="t">${r.t}</span>
        <span class="ledger sm" data-state="focus">${blocksHtml(r.b, r.over)}</span>
        <span class="ledger sm" data-state="break">${r.rest || r.now ? `<i class="lp" style="--f:${r.rest}${r.now ? ';opacity:.35' : ''}"></i>` : ''}</span>
        <span class="l">${r.label}</span>
        <span class="m">${r.min}</span>
      </div>`).join('')}</div>`;
  }

  function compactLedger(state) {
    return `<div class="po-ledger">${dayRows(state).map(r => `
      <span class="po-group"><span class="ledger xs" data-state="focus">${blocksHtml(r.b, r.over)}</span>${r.rest ? `<span class="ledger xs" data-state="break"><i class="lp" style="--f:${r.rest}"></i></span>` : ''}</span>`).join('')}</div>`;
  }

  /* ---------- Buttons ---------- */
  const PRIMARY = {
    focus: [icon('pause', 10), 'Pause'],
    flow: [glyph('break', 10), 'Break'],
    break: [icon('play', 10), 'Resume'],
    paused: [icon('play', 10), 'Resume'],
  };
  const primary = (state, cls = '') => `<span class="btn primary ${cls}">${PRIMARY[state].join('')}</span>`;
  const glassBtn = (content, cls = '') => `<span class="btn ${cls}">${content}</span>`;
  // Flow has no end time to extend, so its secondary action is "end session".
  const secondary = (state, cls = '') =>
    state === 'flow' ? glassBtn(icon('skip', 11), `sq ${cls}`) : glassBtn(state === 'break' ? '+1m' : '+5m', cls);
  const skipUnlessFlow = (state, cls = '') => (state === 'flow' ? '' : glassBtn(icon('skip', 11), `sq ${cls}`));

  /* ---------- Floating pill (4 twists) ---------- */
  function pill({ twist = 'vernier', state = 'focus', expanded = false, compact = false, width = 300 }) {
    const d = D[state];
    const intentCls = state === 'flow' ? 'intent rest' : 'intent';
    const intentText = state === 'flow' ? `${glyph('break', 9)}${d.pill}` : d.pill;
    const intent = compact ? '' : `<span class="${intentCls}">${intentText}</span>`;

    if (twist === 'split') {
      const p = state === 'flow' ? 1 : d.elapsed / d.total;
      const content = `${glyph(state, 11)}<span class="time">${d.time}</span><span class="grow"></span>${intent}`;
      return `<div class="pill split" data-state="${state}" style="width:${width}px" role="timer" aria-label="${d.label}, ${d.time}">
        <div class="split-layer base">${content}</div>
        <div class="split-layer fill" style="clip-path:inset(0 ${f2(100 - p * 100)}% 0 0)">${content}</div>
      </div>`;
    }

    let parts = '';
    if (twist === 'vernier') parts = `${glyph(state)}<span class="time">${d.time}</span>${vernier({ state, w: compact ? 78 : 100, h: 20 })}${intent}`;
    if (twist === 'aperture') parts = `${aperture(state)}<span class="time">${d.time}</span>${intent}`;
    if (twist === 'ledger') parts = `${ledgerStrip(state)}<span class="time">${d.time}</span>${intent}`;
    const actions = expanded
      ? `<span class="sep"></span><span class="actions">${primary(state)}${secondary(state)}${skipUnlessFlow(state)}</span>`
      : '';
    return `<div class="pill${expanded ? ' expanded' : ''}" data-state="${state}" role="timer" aria-label="${d.label}, ${d.time}">${parts}${actions}</div>`;
  }

  /* ---------- WidgetKit widgets ---------- */
  function widget({ size, state, tinted }) {
    const d = D[state];
    const cls = `widget ${size}${tinted ? ' tinted' : ''}`;
    const note = d.noteRest ? `<span class="w-note rest">${glyph('break', 9)}${d.note}</span>` : `<span class="w-note dim">${d.note}</span>`;
    if (size === 'small') {
      return `<div class="${cls}" data-state="${state}">
        <div class="w-top"><span class="eyebrow">${glyph(state, 10)}${d.label}</span><span class="dim">${state === 'break' ? '5m' : 'Code'}</span></div>
        <div class="w-clock s">${d.time}</div>
        ${vernier({ state, w: 138, h: 14 })}
        <div class="w-btns">${primary(state, 'grow')}${secondary(state)}</div>
      </div>`;
    }
    if (size === 'medium') {
      return `<div class="${cls}" data-state="${state}">
        <div class="w-top"><span class="eyebrow">${glyph(state, 10)}${d.eyebrow}</span>${note}</div>
        <div class="w-mid"><span class="w-clock m">${d.time}</span>
          <span class="w-btns">${primary(state)}${secondary(state)}${skipUnlessFlow(state)}</span></div>
        ${vernier({ state, w: 332, h: 26, labels: true })}
      </div>`;
    }
    // Large: ledger-first "Today" widget with a compact live strip.
    return `<div class="${cls}" data-state="${state}">
      <div class="w-top"><span class="eyebrow neutral">Today</span><span class="dim">Fri 4 Dec</span></div>
      <div class="w-big"><span class="w-clock m">${d.today}</span><span class="dim">focused</span></div>
      <div class="w-live">${glyph(state, 10)}<span class="w-live-l">${d.label}</span><span class="w-live-t">${d.time}</span>
        ${vernier({ state, w: 118, h: 16 })}<span class="btn primary sq" aria-label="${PRIMARY[state][1]}">${PRIMARY[state][0]}</span></div>
      <div class="w-divider"></div>
      ${dayLedger(state)}
      <div class="w-stats">
        <div class="w-stat"><b>5</b><span>Sessions</span></div>
        <div class="w-stat"><b>${d.rested}</b><span>Rested</span></div>
        <div class="w-stat"><b>${d.flowed}</b><span>Flow drift</span></div>
      </div>
    </div>`;
  }

  /* ---------- Menu bar popover ---------- */
  function popover(state) {
    const d = D[state];
    const note = d.noteRest ? `<span class="rest">${glyph('break', 9)}${d.note}</span>` : `<span class="dim">${d.note}</span>`;
    return `<div class="popover" data-state="${state}">
      <div class="po-head"><span class="eyebrow">${glyph(state, 10)}${d.label}</span><span class="seg"><span class="on">Flow</span><span>Strict</span></span></div>
      <div class="po-clock">${d.time}</div>
      <div class="po-intent"><span class="chip sel">Code</span><span>Finish the timeline provider</span></div>
      ${vernier({ state, w: 308, h: 32, labels: true })}
      <div class="po-meta">${note}<span class="dim">Session 5 today</span></div>
      <div class="po-actions">${primary(state, 'lg grow')}${secondary(state, 'lg')}${skipUnlessFlow(state, 'lg')}</div>
      <div class="po-sep"></div>
      <div class="po-today"><span class="eyebrow neutral">Today</span><span class="dim">${d.today} focused</span></div>
      ${compactLedger(state)}
      <div class="po-sep"></div>
      <div class="po-row">${icon('capsule', 15)}Floating pill<span class="switch on"></span></div>
      <div class="po-row">${icon('moon', 15)}Turn on Work Focus<span class="switch on"></span></div>
      <div class="po-row">${icon('sound', 15)}Brown noise<span class="switch"></span></div>
      <div class="po-sep"></div>
      <div class="po-foot"><span>Settings…</span><span class="kbd">⌘,</span></div>
    </div>`;
  }

  /* ---------- App icon, notification, cursor ---------- */
  function appIcon() {
    let ticks = '';
    for (let i = 0; i <= 10; i++) {
      const x = 12 + i * 4;
      const major = i % 5 === 0;
      ticks += `<rect x="${x - 0.75}" y="${major ? 40 : 43}" width="1.5" height="${major ? 12 : 6}" rx=".75" fill="#F5F3EE" opacity="${i <= 5 ? 0.95 : 0.4}"/>`;
    }
    return `<svg viewBox="0 0 64 64" width="100%" height="100%" aria-hidden="true">
      <defs><linearGradient id="ai-bg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1E201C"/><stop offset="1" stop-color="#0A0B0A"/></linearGradient></defs>
      <rect x="2" y="2" width="60" height="60" rx="14" fill="url(#ai-bg)"/>
      <rect x="2.5" y="2.5" width="59" height="59" rx="13.5" fill="none" stroke="rgba(255,255,255,.14)"/>
      ${ticks}
      <rect x="30.5" y="12" width="3" height="40" rx="1.5" fill="#D4A853"/>
      <circle cx="47" cy="20" r="4.2" fill="none" stroke="#A3B87C" stroke-width="2.4"/></svg>`;
  }

  function notification() {
    return `<div class="notification" data-state="break">
      <div class="app-icon">${appIcon()}</div>
      <div style="flex:1">
        <div class="nt-top"><strong>Olivine</strong><span>now</span></div>
        <div class="nt-title">Break started · 5 min earned</div>
        <div class="nt-text">You stayed in flow 3 min past your block. Look 20 feet away.</div>
      </div></div>`;
  }

  const cursor = () =>
    `<svg class="cursor" width="22" height="30" viewBox="0 0 22 30" aria-hidden="true"><path d="M2 2v21.5l5.3-5.1 3.6 8.4 3.9-1.7-3.6-8.2h7.4Z" fill="#000" stroke="#fff" stroke-width="1.6" stroke-linejoin="round"/></svg>`;

  function statusItem(state, active) {
    const d = D[state];
    return `<span class="mb-item${active ? ' active' : ''}" data-state="${state}" id="status-item">${glyph(state, 10)}<span>${d.time}</span></span>`;
  }

  /* ---------- Wallpaper contours (field-map texture) ---------- */
  function contours(w = 1600, h = 1000) {
    let paths = '';
    for (let k = -4; k < Math.ceil(h / 44) + 4; k++) {
      let p = '';
      for (let x = -20; x <= w + 20; x += 16) {
        const y = k * 44 + 38 * Math.sin(x / 270 + k * 0.33) + 22 * Math.sin(x / 113 + k * 0.9) + 0.06 * x;
        p += `${x === -20 ? 'M' : 'L'}${f2(x)} ${f2(y)}`;
      }
      paths += `<path d="${p}"/>`;
    }
    return `<svg class="contours" width="100%" height="100%" viewBox="0 0 ${w} ${h}" preserveAspectRatio="xMidYMid slice" aria-hidden="true"><g fill="none" stroke="currentColor" stroke-width="1">${paths}</g></svg>`;
  }

  /* ---------- Xcode-like editor window ---------- */
  const CODE = [
    'import Foundation',
    '',
    '/// Drift-free: derived from timestamps,',
    '/// never from a counter ticking in the background.',
    'struct TimerEngine: Codable, Sendable {',
    '    var startedAt: Date?',
    '    var plannedFocus: TimeInterval = 25 * 60',
    '    var paused: TimeInterval = 0',
    '',
    '    func elapsed(at now: Date) -> TimeInterval {',
    '        guard let startedAt else { return 0 }',
    '        return now.timeIntervalSince(startedAt) - paused',
    '    }',
    '',
    '    /// Past 00:00 we drift into flow. No alarm.',
    '    func phase(at now: Date) -> Phase {',
    '        elapsed(at: now) < plannedFocus ? .focus : .flow',
    '    }',
    '',
    '    /// Bank 1 min of rest for every 5 focused.',
    '    func earnedRest(at now: Date) -> TimeInterval {',
    '        (elapsed(at: now) / 300).rounded(.down) * 60',
    '    }',
    '}',
    '',
    'enum Phase: String, Codable, Sendable {',
    '    case idle, focus, flow, rest, paused',
    '}',
  ];
  const KW = new Set(['import', 'struct', 'var', 'let', 'func', 'guard', 'else', 'return', 'enum', 'case']);
  const esc = s => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');

  function highlight(line) {
    if (/^\s*\/\//.test(line)) return `<span class="c-cm">${esc(line)}</span>`;
    const re = /(\.[a-z]\w*)|([A-Za-z_]\w*)|(\d+)|([<>&])|([^A-Za-z_\d<>&.]+|\.)/g;
    let out = '';
    let prev = '';
    let m;
    while ((m = re.exec(line))) {
      if (m[1]) out += `<span class="c-fn">${m[1]}</span>`;
      else if (m[2]) {
        const w = m[2];
        const cls = KW.has(w) ? 'c-kw' : /^[A-Z]/.test(w) ? 'c-ty' : prev === 'func' ? 'c-fd' : '';
        out += cls ? `<span class="${cls}">${w}</span>` : w;
        prev = w;
      } else if (m[3]) out += `<span class="c-num">${m[3]}</span>`;
      else out += esc(m[0]);
    }
    return out;
  }

  function editor(active) {
    const tree = [
      ['folder', 0, 'Olivine', 'chevronDown'],
      ['folder', 1, 'OlivineCore', 'chevronDown'],
      ['folder', 2, 'Engine', 'chevronDown'],
      ['file', 3, 'TimerEngine.swift', '', true],
      ['file', 3, 'FlowDrift.swift'],
      ['folder', 2, 'Models', 'chevron'],
      ['folder', 2, 'Theme', 'chevron'],
      ['folder', 1, 'OlivineApp', 'chevron'],
      ['folder', 1, 'OlivineWidget', 'chevron'],
    ];
    const rows = tree.map(([kind, depth, name, chev, sel]) => `
      <div class="tree-row${kind === 'folder' ? ' folder' : ''}${sel ? ' sel' : ''}" style="padding-left:${8 + depth * 14}px">
        ${chev ? icon(chev, 10) : '<span style="width:10px"></span>'}
        ${kind === 'folder' ? `<svg class="icon f" width="14" height="14" viewBox="0 0 16 16" fill="currentColor" aria-hidden="true">${ICON.folder}</svg>` : icon('file', 14)}
        <span>${name}</span></div>`).join('');
    const code = CODE.map((l, i) => {
      const cur = i === 21;
      return `<div class="code-line${cur ? ' cur' : ''}"><span class="ln">${i + 1}</span><span>${highlight(l)}${cur ? '<i class="caret"></i>' : ''}</span></div>`;
    }).join('');
    return `<section class="window${active ? ' active' : ''}">
      <div class="win-side"><div class="traffic"><i></i><i></i><i></i></div><div class="tree">${rows}</div></div>
      <div class="win-main">
        <div class="win-toolbar"><div class="win-title">Olivine<span>TimerEngine.swift</span></div><span class="win-scheme">OlivineApp › My Mac</span></div>
        <div class="tabs"><span class="tab on">TimerEngine.swift</span><span class="tab">OlivineWidget.swift</span><span class="tab">PillPanel.swift</span></div>
        <div class="code">${code}</div>
      </div></section>`;
  }

  /* ---------- Palette legend ---------- */
  function palette() {
    const P = theme === 'dark'
      ? [['#0D0E0D', 'Obsidian', 'canvas'], ['#F5F3EE', 'Ivory', '17.4:1'], ['#D4A853', 'Brass', '8.8:1 focus'], ['#A3B87C', 'Olive', '8.9:1 rest']]
      : [['#F6F5F0', 'Alabaster', 'canvas'], ['#111210', 'Carbon', '17.2:1'], ['#7A5612', 'Brass', '6.1:1 focus'], ['#435429', 'Olive', '7.6:1 rest']];
    return `<div class="palette">${P.map(([hex, name, note]) => `<div class="sw"><i style="background:${hex}"></i><div><b>${name}</b><span>${hex} · ${note}</span></div></div>`).join('')}</div>`;
  }

  /* ---------- Bezel dial (idea card) ---------- */
  function bezelDial() {
    const W = 316, H = 176, cx = W / 2, cy = 168, R = 128;
    const ang = m => (200 + ((m - 5) / 55) * 140) * Math.PI / 180;
    let s = '';
    for (let m = 5; m <= 60; m += 1) {
      const a = ang(m);
      const major = m % 5 === 0;
      const len = major ? 13 : 6;
      const x1 = cx + R * Math.cos(a), y1 = cy + R * Math.sin(a);
      const x2 = cx + (R - len) * Math.cos(a), y2 = cy + (R - len) * Math.sin(a);
      const passed = m <= 35;
      s += `<line x1="${f2(x1)}" y1="${f2(y1)}" x2="${f2(x2)}" y2="${f2(y2)}" stroke-width="${major ? 1.6 : 1.1}" stroke-linecap="round" style="stroke:${passed ? 'var(--brass)' : 'var(--tick)'}"/>`;
      if ([15, 25, 35, 45, 60].includes(m)) {
        const lx = cx + (R + 13) * Math.cos(a), ly = cy + (R + 13) * Math.sin(a);
        s += `<text x="${f2(lx)}" y="${f2(ly + 3)}" class="v-label" style="font-size:10px${m === 35 ? ';fill:var(--ink-1);font-weight:700' : ''}">${m}</text>`;
      }
    }
    const a = ang(35);
    const tx = cx + (R - 22) * Math.cos(a), ty = cy + (R - 22) * Math.sin(a);
    const bx = cx + (R + 3) * Math.cos(a), by = cy + (R + 3) * Math.sin(a);
    s += `<line x1="${f2(tx)}" y1="${f2(ty)}" x2="${f2(bx)}" y2="${f2(by)}" stroke-width="2.4" stroke-linecap="round" style="stroke:var(--brass)"/>`;
    s += `<text x="${cx}" y="${cy - 52}" text-anchor="middle" style="font-family:var(--font-round);font-size:44px;font-weight:600;letter-spacing:-1px;fill:var(--ink-1)">35</text>`;
    s += `<text x="${cx}" y="${cy - 32}" text-anchor="middle" style="font-size:11px;font-weight:600;letter-spacing:1.2px;fill:var(--ink-2)">MIN · FOCUS</text>`;
    return `<svg width="${W}" height="${H}" viewBox="0 0 ${W} ${H}" aria-hidden="true" style="display:block;margin:0 auto">${s}</svg>`;
  }

  /* ---------- Render placeholders ---------- */
  function resolveState(el) {
    const s = el.dataset.state;
    return !s || s === 'auto' ? pageState : s;
  }

  const R = {
    pill: el => pill({
      twist: el.dataset.twist,
      state: resolveState(el),
      expanded: el.dataset.expanded === 'hover' ? flag('hover') : el.dataset.expanded === '1',
      compact: el.dataset.compact === '1',
      width: Number(el.dataset.width || 300),
    }),
    widget: el => widget({ size: el.dataset.size, state: resolveState(el), tinted: el.dataset.tinted === '1' }),
    popover: el => popover(resolveState(el)),
    vernier: el => vernier({ state: resolveState(el), w: Number(el.dataset.w), h: Number(el.dataset.h), labels: el.dataset.labels === '1' }),
    ledger: el => ledgerStrip(resolveState(el), el.dataset.size || ''),
    day: el => dayLedger(resolveState(el)),
    glyph: el => glyph(resolveState(el), Number(el.dataset.size || 12)),
    icon: el => icon(el.dataset.name, Number(el.dataset.size || 14)),
    primary: el => primary(resolveState(el), el.dataset.cls || ''),
    status: el => statusItem(resolveState(el), flag('popover')),
    clock: el => `<span class="mb-clock">Fri 4 Dec&nbsp;&nbsp;${D[resolveState(el)].clock}</span>`,
    contours: el => contours(Number(el.dataset.w || 1600), Number(el.dataset.h || 1000)),
    editor: () => editor(!flag('popover')),
    notification: () => notification(),
    cursor: () => cursor(),
    palette: () => palette(),
    appicon: () => appIcon(),
    dial: () => bezelDial(),
  };

  // Shared with faces.js, which registers additional renderers before DOMContentLoaded.
  window.OLIVINE = {
    R, D, GLYPH, glyph, icon, primary, glassBtn, secondary, skipUnlessFlow,
    contours, appIcon, palette, resolveState, flag, clamp, f2, theme,
  };

  function render() {
    document.querySelectorAll('[data-if]').forEach(el => {
      if (!flag(el.dataset.if)) el.remove();
    });
    let el;
    while ((el = document.querySelector('[data-render]'))) {
      const fn = R[el.dataset.render];
      const html = fn ? fn(el) : '';
      const tpl = document.createElement('template');
      tpl.innerHTML = html.trim();
      const node = tpl.content.firstElementChild;
      if (node && el.dataset.class) node.classList.add(...el.dataset.class.split(' '));
      if (node && el.dataset.style) node.setAttribute('style', `${node.getAttribute('style') || ''};${el.dataset.style}`);
      el.replaceWith(tpl.content);
    }
    layoutScene();
  }

  // Anchor floating layers in the desktop scene to the elements they belong to.
  function layoutScene() {
    const desk = document.querySelector('.desktop');
    if (!desk) return;
    const origin = desk.getBoundingClientRect();
    const item = document.getElementById('status-item');
    const pop = document.querySelector('.desktop > .popover');
    if (item && pop) {
      const r = item.getBoundingClientRect();
      const left = Math.min(r.left + r.width / 2 - origin.left - 170, 1600 - 340 - 12);
      Object.assign(pop.style, { position: 'absolute', top: '42px', left: `${left}px`, zIndex: 10 });
    }
    const note = document.querySelector('.desktop > .notification');
    if (note) Object.assign(note.style, { position: 'absolute', top: '44px', right: '14px', zIndex: 10 });
    const cur = document.querySelector('.desktop > .cursor');
    const target = document.querySelector('.pill-dock .btn.primary');
    if (cur && target) {
      const r = target.getBoundingClientRect();
      Object.assign(cur.style, { left: `${r.left - origin.left + r.width * 0.8}px`, top: `${r.top - origin.top + r.height * 0.6}px` });
    }
  }

  document.addEventListener('DOMContentLoaded', render);
})();
