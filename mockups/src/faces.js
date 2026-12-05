/* Olivine Faces — eight visual languages for the same session. Registers renderers on window.OLIVINE. */
(() => {
  const C = window.OLIVINE;
  const { f2, clamp, glyph } = C;

  let seq = 0;
  const uid = () => `fx${++seq}`;
  const rng = seed => () => {
    seed = (seed + 0x6d2b79f5) | 0;
    let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
  const P = (x, y) => `${f2(x)} ${f2(y)}`;
  const polar = (cx, cy, r, a) => [cx + r * Math.cos(a), cy + r * Math.sin(a)];
  const rad = d => (d * Math.PI) / 180;

  // The gallery shows a deeper moment than the earlier boards: 07:18 left in the block.
  const ST = {
    focus: { mode: 'focus', p: 17.7 / 25, over: 0, time: '07:18', label: 'Focus', min: '07', sec: ':18', day: '2h 01m' },
    flow: { mode: 'flow', p: 1, over: 3.2, time: '+03:12', label: 'Flow', min: '+3', sec: ':12', day: '2h 11m' },
    break: { mode: 'break', p: 0.15, over: 0, time: '04:15', label: 'Break', min: '04', sec: ':15', day: '2h 11m' },
  };

  /* ---------- Materials ---------- */
  const METAL = {
    focus: ['#6E5020', '#B88A3A', '#F2D894', '#C89A48', '#E6C57A', '#8C6A2A'],
    flow: ['#8C6A2A', '#E2B95E', '#FFF0C2', '#EDCB7A', '#F8E2A6', '#A88032'],
    break: ['#2F3824', '#6F8250', '#C2D29C', '#7C8F58', '#9FB27A', '#3A4530'],
  };
  const DOME = {
    focus: ['#FFF1C4', '#E2BC66', '#B8893A', '#7A5A22'],
    flow: ['#FFF8E1', '#F6DC97', '#E5BE6C', '#A88032'],
    break: ['#EEF5DA', '#B4C68E', '#7C8F58', '#4A5838'],
  };
  const GLOW = { focus: '#E5BE6C', flow: '#FFE3A0', break: '#A3B87C' };
  const FLAT = { focus: '#D4A853', flow: '#F0CF7E', break: '#A3B87C' };

  const grad = (tag, id, stops, attrs = '') =>
    `<${tag} id="${id}" ${attrs}>${stops.map(([o, c, a = 1]) => `<stop offset="${o}" stop-color="${c}" stop-opacity="${a}"/>`).join('')}</${tag}>`;
  const metal = (id, mode, attrs = 'x1="0" y1="0" x2="1" y2="0"') =>
    grad('linearGradient', id, METAL[mode].map((c, i) => [[0, 0.2, 0.42, 0.58, 0.8, 1][i], c]), attrs);
  const dome = (id, mode) =>
    grad('radialGradient', id, DOME[mode].map((c, i) => [[0, 0.35, 0.75, 1][i], c]), 'cx=".36" cy=".3" r=".78"');
  const blur = (id, s) => `<filter id="${id}" x="-60%" y="-60%" width="220%" height="220%"><feGaussianBlur stdDeviation="${s}"/></filter>`;

  const glyphAt = (mode, x, y, s = 11) =>
    `<g transform="translate(${f2(x)} ${f2(y)}) scale(${f2(s / 12)})" style="color:var(--accent);fill:currentColor">${C.GLYPH[mode]}</g>`;

  const txt = {
    time: (x, y, s, t, anchor = 'middle', fill = 'var(--ink-1)') =>
      `<text x="${f2(x)}" y="${f2(y)}" text-anchor="${anchor}" style="font-family:var(--font-text);font-size:${s}px;font-weight:600;letter-spacing:${f2(-s * 0.028)}px;font-variant-numeric:tabular-nums;fill:${fill}">${t}</text>`,
    serif: (x, y, s, t, anchor = 'middle') => {
      const lines = t.split('\n');
      return `<text x="${f2(x)}" y="${f2(y)}" text-anchor="${anchor}" style="font-family:var(--font-serif);font-style:italic;font-size:${s}px;fill:var(--ink-2)">${lines.map((l, i) => `<tspan x="${f2(x)}" dy="${i ? s * 1.25 : 0}">${l}</tspan>`).join('')}</text>`;
    },
    caps: (x, y, t, anchor = 'start', fill = 'var(--accent)') =>
      `<text x="${f2(x)}" y="${f2(y)}" text-anchor="${anchor}" style="font-family:var(--font-text);font-size:10.5px;font-weight:700;letter-spacing:1.15px;fill:${fill}">${t.toUpperCase()}</text>`,
    mono: (x, y, t, anchor = 'middle', s = 9, fill = 'var(--ink-2)') =>
      `<text x="${f2(x)}" y="${f2(y)}" text-anchor="${anchor}" style="font-family:var(--font-mono);font-size:${s}px;font-weight:500;fill:${fill}">${t}</text>`,
  };

  const CAP = {
    eclipse: { focus: 'Totality in 7 minutes', flow: 'Totality. You’re in flow.', break: 'The light returns at 10:51' },
    tide: { focus: '7 minutes\nto the brim', flow: 'Brimming over,\n5 min banked', break: 'Draining your\nearned rest' },
    dots: { focus: '18 of 25 minutes lit', flow: 'Spilling into the sixth column', break: 'Each dot is twelve seconds' },
    rings: { focus: 'Five rings, one still forming', flow: 'A wide ring: you drifted', break: 'An olive line is forming' },
    ascent: { focus: '7 minutes to the summit', flow: 'Walking the ridge', break: 'Down into the valley' },
    flap: { focus: 'Seven minutes to departure', flow: 'Delayed: you’re in flow', break: 'Boarding again at 10:51' },
    sundial: { focus: 'Shadow at minute eighteen', flow: 'Past the hour line', break: 'Weathering to verdigris' },
    type: { focus: 'minutes left in the block', flow: 'minutes past, still going', break: 'minutes of rest left' },
  };

  /* ---------- 01 Eclipse ---------- */
  function eclipse(st, bare) {
    const id = uid();
    const m = st.mode;
    const cx = 150;
    const cy = bare ? 150 : 120;
    const Rs = bare ? 90 : 68;
    const travel = 2.05 * Rs;
    const mx = m === 'focus' ? cx - (1 - st.p) * travel : m === 'flow' ? cx : cx + st.p * travel;
    const sunStops = {
      focus: [[0, '#FFF3CC'], [0.5, '#EDCB7A'], [0.85, '#D4A853'], [1, '#A77A2C']],
      flow: [[0, '#FFF8E1'], [0.5, '#F6DC97'], [0.85, '#E5BE6C'], [1, '#B8862F']],
      break: [[0, '#F3F8E4'], [0.5, '#C6D6A0'], [0.85, '#8FA368'], [1, '#5E6E43']],
    }[m];
    const g = GLOW[m];
    const r = rng(7);
    let stars = '';
    for (let i = 0; i < 60; i++) {
      const x = r() * 300;
      const y = r() * 300;
      const s = 0.45 + r() * 1.05;
      if (Math.hypot(x - cx, y - cy) < Rs * 1.55) continue;
      if (!bare && y > 215 && Math.abs(x - cx) < 120) continue;
      stars += `<circle cx="${f2(x)}" cy="${f2(y)}" r="${f2(s)}" style="fill:var(--ink-1);opacity:calc(var(--star-op) * ${f2(0.15 + r() * 0.55)})"/>`;
    }
    let halo = '';
    if (m === 'flow') {
      const rr = rng(11);
      let rays = '';
      for (let i = 0; i < 110; i++) {
        const a = (i / 110) * Math.PI * 2 + rr() * 0.04;
        const len = Rs * (0.1 + rr() * rr() * 0.75) * (0.85 + st.over / 10);
        const [x1, y1] = polar(cx, cy, Rs * 0.98, a);
        const [x2, y2] = polar(cx, cy, Rs + len, a);
        rays += `<line x1="${f2(x1)}" y1="${f2(y1)}" x2="${f2(x2)}" y2="${f2(y2)}" stroke="${g}" stroke-width="${f2(0.5 + rr() * 1.3)}" stroke-opacity="${f2(0.2 + rr() * 0.55)}" stroke-linecap="round"/>`;
      }
      halo = `<circle cx="${cx}" cy="${cy}" r="${f2(Rs * 2)}" fill="url(#${id}h)"/>
        <g filter="url(#${id}b)">${rays}</g><g opacity=".75">${rays}</g>`;
    } else {
      const strength = m === 'focus' ? 1 - st.p * 0.6 : 0.35 + st.p;
      halo = `<circle cx="${cx}" cy="${cy}" r="${f2(Rs * 1.75)}" fill="url(#${id}h)" opacity="${f2(strength)}"/>`;
    }
    let flare = '';
    if (m === 'flow') {
      const [dx, dy] = polar(cx, cy, Rs, -0.78);
      flare = `<circle cx="${f2(dx)}" cy="${f2(dy)}" r="11" fill="#FFF6D8" filter="url(#${id}B)" opacity=".95"/>
        <circle cx="${f2(dx)}" cy="${f2(dy)}" r="3.4" fill="#FFFDF4"/>
        <path d="M${P(dx - 26, dy)}H${f2(dx + 26)}M${P(dx, dy - 26)}V${f2(dy + 26)}" stroke="#FFF6D8" stroke-width=".9" stroke-linecap="round" opacity=".85"/>
        <circle cx="${cx}" cy="${cy}" r="${f2(Rs + 0.6)}" fill="none" stroke="#FFE7AE" stroke-width="1.2" opacity=".9"/>`;
    }
    const track = bare ? '' : `
      <line x1="10" y1="${cy}" x2="290" y2="${cy}" style="stroke:var(--tick-faint)" stroke-width="1" stroke-dasharray="1.5 5"/>
      <circle cx="${f2(cx - travel)}" cy="${cy}" r="2.2" style="fill:var(--ink-2)"/>
      <circle cx="${f2(cx + travel)}" cy="${cy}" r="2.2" style="fill:var(--ink-2)"/>
      <circle cx="${f2(mx)}" cy="${cy}" r="${Rs}" fill="none" style="stroke:var(--ink-1)" stroke-opacity=".09"/>`;
    const text = bare ? '' : `${txt.time(cx, 250, 46, st.time)}${txt.serif(cx, 277, 14, CAP.eclipse[m])}`;
    return `<defs>
        ${grad('radialGradient', `${id}s`, sunStops, 'cx=".42" cy=".38" r=".62"')}
        ${grad('radialGradient', `${id}h`, [[0, g, 0.6], [0.42, g, 0.16], [1, g, 0]])}
        ${grad('radialGradient', `${id}m`, [[0, '#1E201C'], [1, '#070807']], 'cx=".42" cy=".36" r=".7"')}
        ${blur(`${id}b`, 2.6)}${blur(`${id}B`, 8)}
        <clipPath id="${id}c"><circle cx="${cx}" cy="${cy}" r="${f2(Rs + 0.6)}"/></clipPath>
      </defs>
      ${stars}${track}${halo}
      <circle cx="${cx}" cy="${cy}" r="${Rs}" fill="url(#${id}s)"/>
      <g clip-path="url(#${id}c)"><circle cx="${f2(mx)}" cy="${cy}" r="${f2(Rs * 1.004)}" fill="url(#${id}m)"/></g>
      ${flare}${text}`;
  }

  /* ---------- 02 Tide (Liquid Glass vial) ---------- */
  function tide(st, bare) {
    const id = uid();
    const m = st.mode;
    const vw = bare ? 108 : 86;
    const vx = bare ? 150 - vw / 2 : 56;
    const vy = bare ? 32 : 44;
    const vh = bare ? 236 : 214;
    const ix = vx + 6;
    const iw = vw - 12;
    const iy = vy + 6;
    const ih = vh - 12;
    const bottom = iy + ih - 3;
    const top = iy + 24;
    const L = m === 'focus' ? st.p : m === 'flow' ? 1 : 1 - st.p;
    const yL = m === 'flow' ? iy + 10 : bottom - L * (bottom - top);
    let surf = '';
    for (let x = ix - 2; x <= ix + iw + 2; x += 2) {
      const y = yL + 2.3 * Math.sin(((x - ix) / iw) * Math.PI * 2.3 + 0.8);
      surf += `${surf ? 'L' : 'M'}${P(x, y)}`;
    }
    const liquid = `${surf}L${P(ix + iw + 2, iy + ih + 4)}L${P(ix - 2, iy + ih + 4)}Z`;
    const r = rng(5);
    let bubbles = '';
    for (let i = 0; i < 9; i++) {
      const by = yL + 10 + r() * (bottom - yL - 16);
      if (by > bottom - 4) continue;
      bubbles += `<circle cx="${f2(ix + 8 + r() * (iw - 16))}" cy="${f2(by)}" r="${f2(0.8 + r() * 2.2)}" fill="none" stroke="#FFFFFF" stroke-opacity=".38" stroke-width=".8"/>`;
    }
    let spill = '';
    if (m === 'flow') {
      const cx = ix + iw / 2;
      spill = `<path d="M${P(ix + 1, iy + 10)}Q${P(cx, iy - 20)} ${P(ix + iw - 1, iy + 10)}Z" fill="url(#${id}l)"/>
        <path d="M${P(ix + 6, iy + 4)}Q${P(cx, iy - 14)} ${P(ix + iw - 6, iy + 4)}" fill="none" stroke="#FFF6D8" stroke-width="1.4" stroke-opacity=".9" stroke-linecap="round"/>
        <path d="M${P(vx + vw - 12, vy + 2)}C${P(vx + vw + 2, vy + 4)} ${P(vx + vw + 1, vy + 18)} ${P(vx + vw + 1, vy + 34)}V${f2(vy + 62)}" fill="none" stroke="url(#${id}l)" stroke-width="4" stroke-linecap="round"/>
        <circle cx="${f2(vx + vw + 1)}" cy="${f2(vy + 66)}" r="3.6" fill="#E9C77B"/>
        <path d="M${P(vx + 12, vy + 2)}C${P(vx - 2, vy + 4)} ${P(vx - 1, vy + 16)} ${P(vx - 1, vy + 28)}V${f2(vy + 36)}" fill="none" stroke="url(#${id}l)" stroke-width="3.4" stroke-linecap="round"/>
        <circle cx="${f2(vx - 1)}" cy="${f2(vy + 40)}" r="3" fill="#E9C77B"/>`;
    }
    let grads = '';
    if (!bare) {
      const N = m === 'break' ? 10 : 25;
      const major = m === 'break' ? 2 : 5;
      for (let i = 0; i <= N; i++) {
        const y = bottom - (i / N) * (bottom - top);
        const isMaj = i % major === 0;
        grads += `<line x1="${f2(vx - 7)}" y1="${f2(y)}" x2="${f2(vx - (isMaj ? 17 : 12))}" y2="${f2(y)}" style="stroke:var(--ink-2)" stroke-opacity="${isMaj ? 0.9 : 0.45}" stroke-width="${isMaj ? 1.2 : 0.8}"/>`;
        if (isMaj) grads += txt.mono(vx - 22, y + 3, m === 'break' ? i / 2 : i, 'end', 9);
      }
    }
    const x0 = 164;
    const text = bare ? '' : `${glyphAt(m, x0, 98, 11)}${txt.caps(x0 + 17, 107, st.label)}
      ${txt.time(x0, 152, 40, st.time, 'start')}${txt.serif(x0, 178, 14, CAP.tide[m], 'start')}`;
    return `<defs>
        ${metal(`${id}l`, m)}
        ${grad('linearGradient', `${id}d`, [[0, '#000', 0], [1, '#000', 0.28]], 'x1="0" y1="0" x2="0" y2="1"')}
        ${grad('linearGradient', `${id}g`, [[0, '#FFFFFF', 0.55], [1, '#FFFFFF', 0]], 'x1="0" y1="0" x2="0" y2="1"')}
        ${blur(`${id}b`, 5)}
        <clipPath id="${id}v"><rect x="${ix}" y="${iy}" width="${iw}" height="${ih}" rx="${iw / 2}"/></clipPath>
      </defs>
      <ellipse cx="${vx + vw / 2}" cy="${vy + vh + 10}" rx="${vw * 0.55}" ry="7" fill="#000" opacity=".32" filter="url(#${id}b)"/>
      ${grads}
      <rect x="${vx}" y="${vy}" width="${vw}" height="${vh}" rx="${vw / 2}" style="fill:var(--glass-body);stroke:var(--hair-2)" stroke-width="1.2"/>
      <g clip-path="url(#${id}v)">
        <path d="${liquid}" fill="url(#${id}l)"/>
        <path d="${liquid}" fill="url(#${id}d)"/>
        ${bubbles}
        <path d="${surf}" fill="none" stroke="#FFF6D8" stroke-opacity=".85" stroke-width="1.4"/>
      </g>
      ${spill}
      <rect x="${ix}" y="${iy}" width="${iw}" height="${ih}" rx="${iw / 2}" fill="none" style="stroke:var(--hair)"/>
      <rect x="${vx + 10}" y="${vy + 24}" width="6" height="${vh - 76}" rx="3" fill="url(#${id}g)"/>
      <ellipse cx="${vx + vw - 17}" cy="${vy + 34}" rx="3.2" ry="11" fill="#FFFFFF" opacity=".28"/>
      ${text}`;
  }

  /* ---------- 03 Dot matrix ---------- */
  const F57 = {
    0: ['01110', '10001', '10001', '10001', '10001', '10001', '01110'],
    1: ['00100', '01100', '00100', '00100', '00100', '00100', '01110'],
    2: ['01110', '10001', '00001', '00010', '00100', '01000', '11111'],
    3: ['11111', '00010', '00100', '00010', '00001', '10001', '01110'],
    4: ['00010', '00110', '01010', '10010', '11111', '00010', '00010'],
    5: ['11111', '10000', '11110', '00001', '00001', '10001', '01110'],
    6: ['00110', '01000', '10000', '11110', '10001', '10001', '01110'],
    7: ['11111', '00001', '00010', '00100', '01000', '01000', '01000'],
    8: ['01110', '10001', '10001', '01110', '10001', '10001', '01110'],
    9: ['01110', '10001', '10001', '01111', '00001', '00010', '01100'],
    ':': ['0', '0', '1', '0', '1', '0', '0'],
    '+': ['00000', '00100', '00100', '11111', '00100', '00100', '00000'],
  };

  function dotText(t, cx, y, pitch, rOn, rOff) {
    const gl = [...t].map(ch => F57[ch]);
    const cols = gl.reduce((a, g) => a + g[0].length, 0) + gl.length - 1;
    let x = cx - ((cols - 1) * pitch) / 2;
    let s = '';
    gl.forEach(g => {
      g.forEach((row, ri) => [...row].forEach((b, ci) => {
        const px = x + ci * pitch;
        const py = y + ri * pitch;
        s += b === '1'
          ? `<circle cx="${f2(px)}" cy="${f2(py)}" r="${rOn}" style="fill:var(--ink-1)"/>`
          : `<circle cx="${f2(px)}" cy="${f2(py)}" r="${rOff}" style="fill:var(--dot-off)"/>`;
      }));
      x += (g[0].length + 1) * pitch;
    });
    return s;
  }

  function dots(st, bare) {
    const id = uid();
    const m = st.mode;
    const pitch = bare ? 46 : 29;
    const rr = bare ? 16 : 10;
    const flow = m === 'flow';
    const span = flow ? 5 * pitch + 10 : 4 * pitch;
    const gx0 = 150 - span / 2 + (flow ? 0 : 0);
    const gy0 = bare ? (flow ? 58 : 58) : 40;
    const filled = m === 'flow' ? 25 : st.p * 25;
    const fillMode = m === 'break' ? 'break' : 'focus';
    let s = '';
    const dot = (cx, cy, frac, mode, glow) => {
      let out = '';
      if (frac < 1) out += `<circle cx="${f2(cx)}" cy="${f2(cy)}" r="${rr}" style="fill:var(--dot-off);stroke:var(--tick-faint)" stroke-width=".9"/>`;
      if (frac <= 0) return out;
      if (glow || frac < 1) out += `<circle cx="${f2(cx)}" cy="${f2(cy)}" r="${f2(rr * 1.7)}" fill="${GLOW[mode]}" opacity=".32" filter="url(#${id}b)"/>`;
      if (frac >= 1) out += `<circle cx="${f2(cx)}" cy="${f2(cy)}" r="${rr}" fill="url(#${id}${mode})"/>`;
      else {
        const a1 = -Math.PI / 2 + frac * Math.PI * 2;
        const [ex, ey] = polar(cx, cy, rr, a1);
        out += `<path d="M${P(cx, cy)}L${P(cx, cy - rr)}A${rr} ${rr} 0 ${frac > 0.5 ? 1 : 0} 1 ${P(ex, ey)}Z" fill="url(#${id}${mode})"/>`;
      }
      out += `<ellipse cx="${f2(cx - rr * 0.33)}" cy="${f2(cy - rr * 0.4)}" rx="${f2(rr * 0.3)}" ry="${f2(rr * 0.18)}" fill="#FFFFFF" opacity="${frac >= 1 ? 0.5 : 0}"/>`;
      return out;
    };
    for (let i = 0; i < 25; i++) {
      const cx = gx0 + (i % 5) * pitch;
      const cy = gy0 + Math.floor(i / 5) * pitch;
      s += dot(cx, cy, clamp(filled - i, 0, 1), fillMode, false);
    }
    if (flow) {
      const ox = gx0 + 5 * pitch + 10;
      s += `<line x1="${f2(ox - pitch / 2 - 5)}" y1="${f2(gy0 - rr)}" x2="${f2(ox - pitch / 2 - 5)}" y2="${f2(gy0 + 4 * pitch + rr)}" style="stroke:var(--ink-2)" stroke-opacity=".5" stroke-dasharray="2 3"/>`;
      for (let j = 0; j < 5; j++) s += dot(ox, gy0 + j * pitch, clamp(st.over - j, 0, 1), 'flow', true);
    }
    const timeStr = st.time.replace('+0', '+');
    const text = bare ? '' : `${dotText(timeStr, 150, 184, 5.8, 2.4, 0.8)}${txt.serif(150, 268, 14, CAP.dots[m])}`;
    return `<defs>${dome(`${id}focus`, 'focus')}${dome(`${id}flow`, 'flow')}${dome(`${id}break`, 'break')}${blur(`${id}b`, 3.2)}</defs>${s}${text}`;
  }

  /* ---------- 04 Growth rings (the day as a cross-section) ---------- */
  function rings(st, bare) {
    const id = uid();
    const m = st.mode;
    const cx = 150;
    const cy = bare ? 150 : 128;
    const Rmax = bare ? 138 : 100;
    const r0 = bare ? 9 : 7;
    const bands = [];
    [[29, 5], [25, 5], [17, 3], [32, 6]].forEach(([d, b]) => {
      bands.push({ k: 'focus', d: Math.min(d, 25) });
      if (d > 25) bands.push({ k: 'flow', d: d - 25 });
      bands.push({ k: 'break', d: b });
    });
    if (m === 'focus') bands.push({ k: 'focus', d: 25, frac: st.p, forming: true });
    else {
      bands.push({ k: 'focus', d: 25 });
      bands.push({ k: 'flow', d: st.over, forming: m === 'flow' });
    }
    if (m === 'break') bands.push({ k: 'break', d: 5, frac: st.p, forming: true });
    const total = bands.reduce((a, b) => a + b.d, 0);
    const k = (Rmax - r0) / total;
    const W = (r, a) => r * (1 + 0.02 * Math.sin(3 * a + 0.7) + 0.011 * Math.sin(5 * a + 2.1) + 0.005 * Math.sin(11 * a + 0.4));
    const loopPts = (r, a0, a1, n) => {
      const pts = [];
      for (let i = 0; i <= n; i++) {
        const a = a0 + ((a1 - a0) * i) / n;
        pts.push(polar(cx, cy, W(r, a), a));
      }
      return pts;
    };
    const path = pts => pts.map((p, i) => `${i ? 'L' : 'M'}${P(p[0], p[1])}`).join('');
    const A0 = -Math.PI / 2;
    const FILL = { focus: ['#C9A052', '#B98E40'], flow: ['#EDCB7A', '#EDCB7A'], break: ['#7C8F58', '#8FA368'] };
    const LATE = { focus: '#3E2E10', flow: '#6E5020', break: '#2A3220' };
    let s = '';
    let rIn = r0;
    let alt = 0;
    let stylus = '';
    bands.forEach(b => {
      const rOut = rIn + b.d * k;
      const frac = b.frac ?? 1;
      const n = Math.max(10, Math.round(200 * frac));
      const a1 = A0 + frac * Math.PI * 2;
      const outer = loopPts(rOut, A0, a1, n);
      const inner = loopPts(rIn, A0, a1, n);
      const col = FILL[b.k][alt++ % 2];
      if (frac >= 1) {
        s += `<path d="${path(outer)}Z${path(inner.slice().reverse())}Z" fill="${col}" fill-rule="evenodd"/>`;
      } else {
        s += `<path d="${path(loopPts(rOut, A0, A0 + Math.PI * 2, 200))}Z" fill="none" style="stroke:var(--ink-2)" stroke-opacity=".45" stroke-width=".9" stroke-dasharray="2 3"/>`;
        s += `<path d="${path(outer)}${path(inner.slice().reverse()).replace('M', 'L')}Z" fill="${col}"/>`;
      }
      if (b.k === 'focus' && rOut - rIn > 4) {
        [0.36, 0.7].forEach(t => {
          s += `<path d="${path(loopPts(rIn + (rOut - rIn) * t, A0, a1, n))}${frac >= 1 ? 'Z' : ''}" fill="none" stroke="#7A5A22" stroke-opacity=".32" stroke-width=".6"/>`;
        });
      }
      s += `<path d="${path(outer)}${frac >= 1 ? 'Z' : ''}" fill="none" stroke="${LATE[b.k]}" stroke-opacity=".5" stroke-width=".9"/>`;
      if (b.forming) {
        const mid = (rIn + rOut) / 2;
        const [sx, sy] = polar(cx, cy, W(mid, a1), a1);
        stylus = `<circle cx="${f2(sx)}" cy="${f2(sy)}" r="${bare ? 13 : 10}" fill="${GLOW[b.k]}" opacity=".55" filter="url(#${id}b)"/>
          <circle cx="${f2(sx)}" cy="${f2(sy)}" r="${bare ? 5 : 3.8}" fill="#FFF8E1"/>`;
      }
      rIn = rOut;
    });
    const checks = [1.15, 3.9, 5.2].map((a, i) => {
      const [x1, y1] = polar(cx, cy, r0 + 2, a);
      const [x2, y2] = polar(cx, cy, Rmax * [0.55, 0.42, 0.3][i], a + 0.04);
      return `<path d="M${P(x1, y1)}L${P(x2, y2)}" stroke="#2A1E08" stroke-opacity=".35" stroke-width=".9" stroke-linecap="round"/>`;
    }).join('');
    const text = bare ? '' : `${txt.time(cx, 262, 32, st.day)}${txt.serif(cx, 284, 13, CAP.rings[m])}`;
    return `<defs>${blur(`${id}b`, 4)}${blur(`${id}s`, 7)}</defs>
      <circle cx="${cx + 4}" cy="${cy + 8}" r="${Rmax}" fill="#000" opacity=".28" filter="url(#${id}s)"/>
      ${s}${checks}
      <circle cx="${cx}" cy="${cy}" r="${r0}" fill="#4A3612"/>
      <circle cx="${cx - 1.5}" cy="${cy - 1.5}" r="${f2(r0 * 0.35)}" fill="#E2BC66" opacity=".5"/>
      ${stylus}${text}`;
  }

  /* ---------- 05 Ascent (topographic climb) ---------- */
  function spline(pts, seg = 18) {
    const out = [];
    for (let i = 0; i < pts.length - 1; i++) {
      const p0 = pts[i - 1] || pts[i];
      const p1 = pts[i];
      const p2 = pts[i + 1];
      const p3 = pts[i + 2] || p2;
      for (let j = 0; j < seg; j++) {
        const t = j / seg;
        const t2 = t * t;
        const t3 = t2 * t;
        out.push([0, 1].map(d => 0.5 * (2 * p1[d] + (-p0[d] + p2[d]) * t + (2 * p0[d] - 5 * p1[d] + 4 * p2[d] - p3[d]) * t2 + (-p0[d] + 3 * p1[d] - 3 * p2[d] + p3[d]) * t3)));
      }
    }
    out.push(pts[pts.length - 1]);
    return out;
  }

  function partial(pts, frac) {
    const seg = [0];
    for (let i = 1; i < pts.length; i++) seg.push(seg[i - 1] + Math.hypot(pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1]));
    const target = seg[seg.length - 1] * clamp(frac, 0, 1);
    const out = [pts[0]];
    for (let i = 1; i < pts.length; i++) {
      if (seg[i] <= target) out.push(pts[i]);
      else {
        const t = (target - seg[i - 1]) / (seg[i] - seg[i - 1]);
        out.push([pts[i - 1][0] + (pts[i][0] - pts[i - 1][0]) * t, pts[i - 1][1] + (pts[i][1] - pts[i - 1][1]) * t]);
        break;
      }
    }
    return out;
  }

  function ascent(st, bare) {
    const id = uid();
    const m = st.mode;
    const S = [204, 98];
    let topo = '';
    for (let i = 1; i <= 15; i++) {
      const rr = 10.5 * i;
      const ccx = S[0] - i * 4;
      const ccy = S[1] + i * 3.4;
      let d = '';
      for (let j = 0; j <= 96; j++) {
        const a = (j / 96) * Math.PI * 2;
        const rad2 = rr * (1 + 0.17 * Math.sin(2 * a + i * 0.35) + 0.07 * Math.sin(5 * a + 1.3 + i * 0.2) + 0.03 * Math.sin(9 * a + i));
        d += `${j ? 'L' : 'M'}${P(ccx + rad2 * Math.cos(a), ccy + rad2 * Math.sin(a))}`;
      }
      const index = i % 4 === 0;
      topo += `<path d="${d}Z" fill="none" style="stroke:var(${index ? '--topo-2' : '--topo'})" stroke-width="${index ? 1.3 : 0.8}"/>`;
    }
    const climb = spline([[30, 270], [66, 248], [56, 216], [98, 200], [112, 170], [146, 162], [150, 132], [182, 120], S]);
    const ridge = spline([S, [226, 88], [250, 86], [280, 72]]);
    const desc = spline([S, [228, 122], [240, 160], [264, 190], [272, 234]]);
    const line = (pts, extra) => `<path d="${pts.map((p, i) => `${i ? 'L' : 'M'}${P(p[0], p[1])}`).join('')}" fill="none" stroke-linecap="round" stroke-linejoin="round" ${extra}/>`;
    let paths = line(climb, 'style="stroke:var(--ink-2)" stroke-opacity=".7" stroke-width="1.4" stroke-dasharray="3 4"');
    const climbDone = partial(climb, m === 'focus' ? st.p : 1);
    paths += line(climbDone, `stroke="${GLOW.focus}" stroke-width="9" stroke-opacity=".22" filter="url(#${id}b)"`);
    paths += line(climbDone, `style="stroke:var(--brass)" stroke-width="3.2" ${m === 'break' ? 'stroke-opacity=".55"' : ''}`);
    let head = climbDone[climbDone.length - 1];
    if (m === 'flow') {
      paths += line(ridge, 'style="stroke:var(--ink-2)" stroke-opacity=".5" stroke-width="1.2" stroke-dasharray="2 4"');
      const r = partial(ridge, st.over / 8);
      paths += line(r, 'style="stroke:var(--flow)" stroke-width="3.6" stroke-dasharray=".1 6.5"');
      head = r[r.length - 1];
    }
    if (m === 'break') {
      paths += line(desc, 'style="stroke:var(--ink-2)" stroke-opacity=".6" stroke-width="1.3" stroke-dasharray="3 4"');
      const d = partial(desc, st.p);
      paths += line(d, `style="stroke:var(--olive)" stroke-width="3.2"`);
      head = d[d.length - 1];
    }
    const summit = `<path d="M${P(S[0], S[1] - 10)}L${P(S[0] + 8.5, S[1] + 4)}L${P(S[0] - 8.5, S[1] + 4)}Z" style="fill:var(--ink-1)"/>${bare ? '' : txt.mono(S[0] + 12, S[1] - 12, '25:00', 'start', 9.5)}`;
    const marker = `<circle cx="${f2(head[0])}" cy="${f2(head[1])}" r="${bare ? 18 : 13}" fill="none" style="stroke:var(--accent)" stroke-opacity=".4" stroke-width="1.2"/>
      <circle cx="${f2(head[0])}" cy="${f2(head[1])}" r="${bare ? 9 : 6.5}" style="fill:var(--accent);stroke:var(--canvas)" stroke-width="2"/>`;
    const camp = `<rect x="26" y="266" width="8" height="8" rx="1.5" style="fill:var(--ink-2)"/>`;
    const text = bare ? '' : `${glyphAt(m, 24, 34, 11)}${txt.caps(41, 43, st.label)}${txt.time(24, 90, 44, st.time, 'start')}${txt.serif(24, 114, 14, CAP.ascent[m], 'start')}`;
    return `<defs>${blur(`${id}b`, 3)}${grad('radialGradient', `${id}h`, [[0, '#FFFFFF', 0.07], [1, '#FFFFFF', 0]], `cx="${f2(S[0] / 300)}" cy="${f2(S[1] / 300)}" r=".6"`)}</defs>
      <rect width="300" height="300" fill="url(#${id}h)"/>${topo}${camp}${paths}${summit}${marker}${text}`;
  }

  /* ---------- 06 Split-flap ---------- */
  function flap(st, bare) {
    const id = uid();
    const m = st.mode;
    const digits = st.time.replace('+', '').replace(':', '').split('');
    const accent = FLAT[m];
    const tile = (x, y, w, h, ch, fs) => {
      const hy = y + h / 2;
      return `<rect x="${f2(x + 1)}" y="${f2(y + 4)}" width="${w}" height="${h}" rx="${f2(w * 0.11)}" fill="#000" opacity=".6" filter="url(#${id}s)"/>
        <rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${f2(w * 0.11)}" fill="url(#${id}t)" stroke="#FFFFFF" stroke-opacity=".08"/>
        <text x="${f2(x + w / 2)}" y="${f2(hy + fs * 0.36)}" text-anchor="middle" style="font-family:var(--font-text);font-size:${fs}px;font-weight:700;letter-spacing:-1px;font-variant-numeric:tabular-nums" fill="#F5F3EE">${ch}</text>
        <rect x="${x}" y="${f2(hy)}" width="${w}" height="${f2(h / 2)}" rx="${f2(w * 0.11)}" fill="#000" opacity=".18"/>
        <rect x="${x}" y="${f2(hy - 1)}" width="${w}" height="2" fill="#050505"/>
        <rect x="${f2(x - 2)}" y="${f2(hy - 5)}" width="3" height="10" rx="1" fill="#B8893A"/>
        <rect x="${f2(x + w - 1)}" y="${f2(hy - 5)}" width="3" height="10" rx="1" fill="#B8893A"/>`;
    };
    const housing = (x, y, w, h, r) => `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="url(#${id}hs)" stroke="#FFFFFF" stroke-opacity=".07"/>
      <rect x="${x + 1}" y="${y + 1}" width="${w - 2}" height="6" rx="3" fill="#000" opacity=".5"/>`;
    let s = '';
    if (bare) {
      const w = 98;
      const h = 146;
      s += housing(34, 64, 232, 172, 22);
      s += tile(46, 77, w, h, digits[0], 112) + tile(156, 77, w, h, digits[1], 112);
    } else {
      const w = 58;
      const h = 88;
      const y = 92;
      const xs = [18, 82, 160, 224];
      s += housing(8, 82, 284, 108, 14);
      digits.forEach((d, i) => { s += tile(xs[i], y, w, h, d, 68); });
      s += `<circle cx="150" cy="${y + 30}" r="4.2" fill="${accent}"/><circle cx="150" cy="${y + 58}" r="4.2" fill="${accent}"/>`;
      const mini = (x, ch, col) => `<rect x="${x}" y="38" width="20" height="28" rx="3" fill="url(#${id}t)"/><rect x="${x}" y="51.5" width="20" height="1" fill="#050505"/>
        <text x="${x + 10}" y="58" text-anchor="middle" style="font-family:var(--font-text);font-size:15px;font-weight:700" fill="${col}">${ch}</text>`;
      const word = (m === 'flow' ? 'FLOW+' : st.label.toUpperCase()).split('');
      word.forEach((ch, i) => { s += mini(18 + i * 23, ch, accent); });
      ['C', 'O', 'D', 'E'].forEach((ch, i) => { s += mini(190 + i * 23, ch, '#F5F3EE'); });
      const filled = m === 'flow' ? 25 : st.p * 25;
      s += housing(14, 198, 272, 38, 9);
      for (let i = 0; i < 25; i++) {
        const x = 21 + i * 10.4;
        const f = clamp(filled - i, 0, 1);
        const col = m === 'break' ? 'b' : m === 'flow' ? 'w' : 'a';
        s += `<rect x="${f2(x)}" y="204" width="8.4" height="26" rx="1.6" fill="url(#${id}t)"/>`;
        if (f >= 1) s += `<rect x="${f2(x)}" y="204" width="8.4" height="26" rx="1.6" fill="url(#${id}${col})"/>`;
        else if (f > 0) s += `<rect x="${f2(x)}" y="204" width="8.4" height="13" rx="1.6" fill="url(#${id}${col})"/>`;
        s += `<rect x="${f2(x)}" y="216.5" width="8.4" height="1" fill="#050505" opacity=".7"/>`;
      }
      s += txt.serif(150, 270, 14, CAP.flap[m]);
    }
    return `<defs>
        ${grad('linearGradient', `${id}t`, [[0, '#3A3C36'], [0.5, '#262823'], [0.5, '#1C1E1A'], [1, '#121311']], 'x1="0" y1="0" x2="0" y2="1"')}
        ${grad('linearGradient', `${id}hs`, [[0, '#030303'], [1, '#0B0C0B']], 'x1="0" y1="0" x2="0" y2="1"')}
        ${grad('linearGradient', `${id}a`, [[0, '#EDCB7A'], [0.5, '#D4A853'], [0.5, '#B8893A'], [1, '#9C7430']], 'x1="0" y1="0" x2="0" y2="1"')}
        ${grad('linearGradient', `${id}w`, [[0, '#FFF0C2'], [0.5, '#F0CF7E'], [0.5, '#E2B95E'], [1, '#C99B45']], 'x1="0" y1="0" x2="0" y2="1"')}
        ${grad('linearGradient', `${id}b`, [[0, '#C2D29C'], [0.5, '#A3B87C'], [0.5, '#8FA368'], [1, '#6F8250']], 'x1="0" y1="0" x2="0" y2="1"')}
        ${blur(`${id}s`, 3)}
      </defs>${s}`;
  }

  /* ---------- 07 Sundial (spun brass, verdigris on break) ---------- */
  function sundial(st, bare) {
    const id = uid();
    const m = st.mode;
    const cx = 150;
    const cy = bare ? 150 : 144;
    const Rp = bare ? 138 : 116;
    const brk = m === 'break';
    const N = brk ? 10 : 25;
    const major = brk ? 2 : 5;
    const a0 = 150;
    const sweep = 240;
    const ang = t => rad(a0 + t * sweep);
    let lathe = '';
    for (let r = 6; r < Rp; r += 2.4) lathe += `<circle cx="${cx}" cy="${cy}" r="${f2(r)}" fill="none" stroke="#FFFFFF" stroke-opacity="${Math.round(r / 2.4) % 2 ? 0.05 : 0.02}" stroke-width=".6"/>`;
    let scale = '';
    for (let i = 0; i <= N; i++) {
      const a = ang(i / N);
      const isMaj = i % major === 0;
      const [x1, y1] = polar(cx, cy, Rp * (isMaj ? 0.64 : 0.7), a);
      const [x2, y2] = polar(cx, cy, Rp * 0.8, a);
      scale += `<line x1="${f2(x1 + 0.7)}" y1="${f2(y1 + 0.7)}" x2="${f2(x2 + 0.7)}" y2="${f2(y2 + 0.7)}" stroke="#FFF1C4" stroke-opacity=".5" stroke-width="${isMaj ? 1.6 : 1}"/>
        <line x1="${f2(x1)}" y1="${f2(y1)}" x2="${f2(x2)}" y2="${f2(y2)}" stroke="#3E2E10" stroke-opacity=".85" stroke-width="${isMaj ? 1.6 : 1}"/>`;
      if (isMaj && !bare) {
        const [tx, ty] = polar(cx, cy, Rp * 0.5, a);
        const label = brk ? i / 2 : i;
        scale += `<text x="${f2(tx + 0.6)}" y="${f2(ty + 4.6)}" text-anchor="middle" style="font-family:var(--font-mono);font-size:11px;font-weight:600" fill="#FFF1C4" fill-opacity=".55">${label}</text>
          <text x="${f2(tx)}" y="${f2(ty + 4)}" text-anchor="middle" style="font-family:var(--font-mono);font-size:11px;font-weight:600" fill="#3E2E10">${label}</text>`;
      }
    }
    let drift = '';
    let cur = ang(m === 'flow' ? 1 : st.p);
    if (m === 'flow') {
      for (let d = 4; d <= 44; d += 4) {
        const [x, y] = polar(cx, cy, Rp * 0.75, rad(a0 + sweep + d));
        drift += `<circle cx="${f2(x)}" cy="${f2(y)}" r="1.4" fill="#3E2E10" opacity=".75"/>`;
      }
      cur = rad(a0 + sweep + (st.over / 8) * 44);
    }
    const lit = (() => {
      const [x1, y1] = polar(cx, cy, Rp * 0.75, ang(0));
      const [x2, y2] = polar(cx, cy, Rp * 0.75, cur);
      const large = cur - ang(0) > Math.PI ? 1 : 0;
      return `<path d="M${P(x1, y1)}A${f2(Rp * 0.75)} ${f2(Rp * 0.75)} 0 ${large} 1 ${P(x2, y2)}" fill="none" stroke="#FFFFFF" stroke-opacity=".2" stroke-width="12" stroke-linecap="round"/>`;
    })();
    const [tipX, tipY] = polar(cx, cy, Rp * 0.88, cur);
    const [l1x, l1y] = polar(cx, cy, 13, cur - 0.5);
    const [l2x, l2y] = polar(cx, cy, 13, cur + 0.5);
    const shadow = `<path d="M${P(l1x + 4, l1y + 5)}L${P(tipX + 4, tipY + 5)}L${P(l2x + 4, l2y + 5)}Z" fill="#1A1208" opacity=".55" filter="url(#${id}b)"/>
      <path d="M${P(l1x, l1y)}L${P(tipX, tipY)}L${P(l2x, l2y)}Z" fill="#2A1E08" opacity=".78"/>`;
    const timeY = cy + Rp * 0.6;
    const engraved = bare ? '' : `
      <text x="${cx}" y="${f2(timeY + 1)}" text-anchor="middle" style="font-family:var(--font-text);font-size:25px;font-weight:700;letter-spacing:-.4px;font-variant-numeric:tabular-nums" fill="#FFF1C4" fill-opacity=".55">${st.time}</text>
      <text x="${cx}" y="${f2(timeY)}" text-anchor="middle" style="font-family:var(--font-text);font-size:25px;font-weight:700;letter-spacing:-.4px;font-variant-numeric:tabular-nums" fill="#33250C">${st.time}</text>`;
    const caption = bare ? '' : txt.serif(cx, 290, 13, CAP.sundial[m]);
    return `<defs>
        ${grad('radialGradient', `${id}p`, [[0, '#FBE7B0'], [0.35, '#E2BC66'], [0.78, '#B98E40'], [1, '#7A5A22']], 'cx=".38" cy=".32" r=".8"')}
        ${grad('linearGradient', `${id}e`, [[0, '#FFF1C4'], [0.5, '#9C7430'], [1, '#3E2E10']], 'x1="0" y1="0" x2="1" y2="1"')}
        ${grad('radialGradient', `${id}hub`, [[0, '#2A2C28'], [1, '#070807']], 'cx=".35" cy=".3" r=".8"')}
        ${blur(`${id}b`, 3)}${blur(`${id}s`, 8)}
        <filter id="${id}v" x="0" y="0" width="100%" height="100%">
          <feTurbulence type="fractalNoise" baseFrequency=".026" numOctaves="4" seed="3"/>
          <feColorMatrix type="matrix" values="0 0 0 0 .37  0 0 0 0 .47  0 0 0 0 .28  2.6 0 0 0 -.95"/>
        </filter>
        <filter id="${id}w" x="0" y="0" width="100%" height="100%">
          <feTurbulence type="fractalNoise" baseFrequency=".06" numOctaves="3" seed="9"/>
          <feColorMatrix type="matrix" values="0 0 0 0 .64  0 0 0 0 .72  0 0 0 0 .49  2.4 0 0 0 -1.05"/>
        </filter>
        <clipPath id="${id}c"><circle cx="${cx}" cy="${cy}" r="${Rp}"/></clipPath>
      </defs>
      <circle cx="${cx + 5}" cy="${cy + 10}" r="${Rp}" fill="#000" opacity=".38" filter="url(#${id}s)"/>
      <circle cx="${cx}" cy="${cy}" r="${Rp}" fill="url(#${id}p)"/>
      <g clip-path="url(#${id}c)">${lathe}
        ${brk ? `<rect x="${cx - Rp}" y="${cy - Rp}" width="${Rp * 2}" height="${Rp * 2}" filter="url(#${id}v)"/><rect x="${cx - Rp}" y="${cy - Rp}" width="${Rp * 2}" height="${Rp * 2}" filter="url(#${id}w)" opacity=".8"/>` : ''}
      </g>
      ${lit}${scale}${drift}${shadow}
      <circle cx="${cx}" cy="${cy}" r="${Rp - 1.5}" fill="none" stroke="url(#${id}e)" stroke-width="3"/>
      <circle cx="${cx}" cy="${cy}" r="14" fill="url(#${id}hub)"/>
      <circle cx="${cx}" cy="${cy}" r="14" fill="none" stroke="url(#${id}e)" stroke-width="2"/>
      <circle cx="${cx - 4}" cy="${cy - 5}" r="3" fill="#FFFFFF" opacity=".22"/>
      ${engraved}${caption}`;
  }

  /* ---------- 08 Monolith (numerals filled with molten brass) ---------- */
  function type(st, bare) {
    const id = uid();
    const m = st.mode;
    const fs = bare ? 232 : 186;
    const base = bare ? 236 : 194;
    const capTop = base - fs * 0.72;
    const L = m === 'focus' ? st.p : m === 'flow' ? 1 : 1 - st.p;
    const yF = base + 2 - L * (base + 2 - capTop);
    const T = (attrs = '') => `<text x="150" y="${base}" text-anchor="middle" style="font-family:var(--font-text);font-size:${fs}px;font-weight:800;letter-spacing:${f2(-fs * 0.05)}px;font-variant-numeric:tabular-nums" ${attrs}>${st.min}</text>`;
    let wave = '';
    for (let x = 0; x <= 300; x += 3) wave += `${x ? 'L' : 'M'}${P(x, yF + 3 * Math.sin(x / 19 + 0.6))}`;
    const glow = m === 'flow' ? `<g filter="url(#${id}b)" opacity=".6">${T(`fill="${GLOW.flow}"`)}</g>` : '';
    const text = bare ? '' : `${txt.time(150, 240, 26, st.sec, 'middle', 'var(--accent)')}${txt.serif(150, 268, 14, CAP.type[m])}`;
    return `<defs>
        ${metal(`${id}l`, m, 'x1="0" y1="0" x2="1" y2="1"')}
        ${grad('linearGradient', `${id}d`, [[0, '#000', 0], [1, '#000', 0.3]], 'x1="0" y1="0" x2="0" y2="1"')}
        ${blur(`${id}b`, 10)}
        <clipPath id="${id}c">${T()}</clipPath>
      </defs>
      ${glow}
      <g style="fill:var(--type-empty)">${T()}</g>
      <g clip-path="url(#${id}c)">
        <path d="${wave}L300 300L0 300Z" fill="url(#${id}l)"/>
        <path d="${wave}L300 300L0 300Z" fill="url(#${id}d)"/>
        <path d="${wave}" fill="none" stroke="#FFF6D8" stroke-opacity=".85" stroke-width="1.6"/>
      </g>
      <g style="fill:none;stroke:var(--topo-2)" stroke-width="1">${T()}</g>
      ${text}`;
  }

  const FACES = { eclipse, tide, dots, rings, ascent, flap, sundial, type };
  const NAMES = {
    eclipse: 'Eclipse', tide: 'Tide', dots: 'Dot matrix', rings: 'Growth rings',
    ascent: 'Ascent', flap: 'Split-flap', sundial: 'Sundial', type: 'Monolith',
  };

  function faceSvg(face, state, size, bare) {
    const st = ST[state];
    const label = face === 'rings' ? `Today, ${st.day} focused` : `${NAMES[face]} face, ${st.label} ${st.time}`;
    return `<svg class="face" data-state="${state}" width="${size}" height="${size}" viewBox="0 0 300 300" role="img" aria-label="${label}">${FACES[face](st, bare)}</svg>`;
  }

  /* ---------- Menu bar template glyphs (monochrome, per HIG) ---------- */
  function mbGlyph(face, size = 16) {
    const id = uid();
    const G = {
      eclipse: `<mask id="${id}"><rect width="16" height="16" fill="#fff"/><circle cx="5.4" cy="8" r="5.6" fill="#000"/></mask>
        <circle cx="8" cy="8" r="6" fill="currentColor" mask="url(#${id})"/><circle cx="8" cy="8" r="6" fill="none" stroke="currentColor" stroke-width="1.1" opacity=".55"/>`,
      tide: `<rect x="4.6" y="1.4" width="6.8" height="13.2" rx="3.4" fill="none" stroke="currentColor" stroke-width="1.2"/><path d="M6.2 7.2q1.8-1 3.6 0V12a1.8 1.8 0 0 1-3.6 0Z" fill="currentColor"/>`,
      dots: [0, 1, 2].map(r => [0, 1, 2].map(c => `<circle cx="${3 + c * 5}" cy="${3 + r * 5}" r="1.7" fill="${r * 3 + c < 6 ? 'currentColor' : 'none'}" stroke="currentColor" stroke-width=".9"/>`).join('')).join(''),
      rings: `<circle cx="8" cy="8" r="6.3" fill="none" stroke="currentColor" stroke-width="1.2" stroke-dasharray="28 12" transform="rotate(-90 8 8)"/><circle cx="8" cy="8" r="3.6" fill="none" stroke="currentColor" stroke-width="1.2"/><circle cx="8" cy="8" r="1.2" fill="currentColor"/>`,
      ascent: `<path d="M1.5 13.5 6.2 5l2.6 4.3 1.8-2.6 3.9 6.8Z" fill="none" stroke="currentColor" stroke-width="1.2" stroke-linejoin="round"/><circle cx="6.2" cy="5" r="1.6" fill="currentColor"/>`,
      flap: `<rect x="1.5" y="2.5" width="5.8" height="11" rx="1.2" fill="currentColor"/><rect x="8.7" y="2.5" width="5.8" height="11" rx="1.2" fill="currentColor"/><path d="M1.5 8h13" stroke="var(--canvas)" stroke-width="1"/>`,
      sundial: `<path d="M1.8 11.5a6.2 6.2 0 0 1 12.4 0Z" fill="none" stroke="currentColor" stroke-width="1.2" stroke-linejoin="round"/><path d="M8 11.5 11.4 6.4" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"/><path d="M1 13.6h14" stroke="currentColor" stroke-width="1.2" stroke-linecap="round"/>`,
      type: `<text x="8" y="12.2" text-anchor="middle" style="font-family:var(--font-text);font-size:10.5px;font-weight:800;letter-spacing:-.6px" fill="currentColor">07</text>`,
    };
    return `<svg class="icon" width="${size}" height="${size}" viewBox="0 0 16 16" aria-hidden="true">${G[face]}</svg>`;
  }

  /* ---------- Face widgets ---------- */
  function faceWidget(face, size, state) {
    const st = ST[state];
    const isDay = face === 'rings';
    const cap = CAP[face][state].replace('\n', ' ');
    const eyebrow = isDay ? '<span class="eyebrow neutral">Today</span>' : `<span class="eyebrow">${glyph(state, 10)}${st.label} · Code</span>`;
    const big = isDay ? st.day : st.time;
    const btns = `<div class="w-btns">${C.primary(state)}${C.secondary(state)}${C.skipUnlessFlow(state)}</div>`;
    if (size === 'large') {
      return `<div class="widget large fw-l" data-state="${state}"><div class="fw-face">${faceSvg(face, state, 300, false)}</div>${isDay ? '' : btns}</div>`;
    }
    if (size === 'medium') {
      return `<div class="widget medium fw-m" data-state="${state}">
        <div class="fw-face-m">${faceSvg(face, state, 138, true)}</div>
        <div class="fw-info">${eyebrow}<span class="w-clock m">${big}</span><span class="fw-cap">${isDay ? '5 sessions · 19m rested' : cap}</span>${isDay ? '' : btns}</div>
      </div>`;
    }
    return `<div class="widget small fw-s" data-state="${state}">
      <div class="fw-face-s">${faceSvg(face, state, 108, true)}</div>
      <div class="fw-row"><span class="fw-time">${big}</span>${isDay ? '' : glyph(state, 11)}</div>
    </div>`;
  }

  function island(face, state) {
    const st = ST[state];
    const pct = state === 'flow' ? 100 : st.p * 100;
    return `<div class="island" data-theme="dark" data-state="${state}">
      <span class="isl-l">${faceSvg(face, state, 22, true)}<span>${st.label}</span></span>
      <span class="isl-r">${st.time}</span>
      <span class="isl-bar"><i style="width:${f2(pct)}%"></i></span>
    </div>`;
  }

  Object.assign(C.R, {
    face: el => faceSvg(el.dataset.face, C.resolveState(el), Number(el.dataset.size || 300), el.dataset.bare === '1'),
    mbglyph: el => mbGlyph(el.dataset.face, Number(el.dataset.size || 16)),
    facewidget: el => faceWidget(el.dataset.face, el.dataset.size, C.resolveState(el)),
    island: el => island(el.dataset.face, C.resolveState(el)),
    facetime: el => `<span class="tnum">${ST[C.resolveState(el)].time}</span>`,
    heroclock: el => `<span class="mb-clock">Fri 4 Dec&nbsp;&nbsp;${{ focus: '10:35', flow: '10:46', break: '10:47' }[C.resolveState(el)]}</span>`,
  });
})();
