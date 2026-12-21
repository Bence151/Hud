/* ═════ Segédek ═════ */
const $ = (s, r = document) => r.querySelector(s);
const post = (n, d) => fetch(`https://${GetParentResourceName()}/${n}`, {
  method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(d || {})
}).then(r => r.json()).catch(() => ({}));
const clone = o => JSON.parse(JSON.stringify(o));
const merge = (a, b) => {
  for (const k in b) {
    if (b[k] && typeof b[k] === 'object' && !Array.isArray(b[k])) a[k] = merge(a[k] && typeof a[k] === 'object' ? a[k] : {}, b[k]);
    else a[k] = b[k];
  }
  return a;
};
const getP = (o, p) => p.split('.').reduce((a, k) => a && a[k], o);
const setP = (o, p, v) => { const ks = p.split('.'); const l = ks.pop(); ks.reduce((a, k) => a[k], o)[l] = v; };
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));

/* ═════ Definíciók ═════ */
const GROUPS = { status: 'Státusz', info: 'Infók', location: 'Hely / iránytű', vehicle: 'Jármű', weapon: 'Fegyver' };
const ITEMS = [
  { k: 'health', g: 'status', l: 'Élet', a: 1 }, { k: 'armor', g: 'status', l: 'Páncél', a: 1 },
  { k: 'hunger', g: 'status', l: 'Éhség', a: 1 }, { k: 'thirst', g: 'status', l: 'Szomj', a: 1 },
  { k: 'stress', g: 'status', l: 'Stressz', a: 1 },
  { k: 'stamina', g: 'status', l: 'Állóképesség', a: 1 }, { k: 'oxygen', g: 'status', l: 'Oxigén', a: 1 },
  { k: 'voice', g: 'status', l: 'Hang' },
  { k: 'money', g: 'info', l: 'Készpénz' }, { k: 'bank', g: 'info', l: 'Bank' }, { k: 'faction', g: 'info', l: 'Frakció számla (leader)' },
  { k: 'pp', g: 'info', l: 'PP' }, { k: 'job', g: 'info', l: 'Munka' }, { k: 'id', g: 'info', l: 'ID' },
  { k: 'street', g: 'location', l: 'Utca / körzet' }, { k: 'compass', g: 'location', l: 'Iránytű' }, { k: 'time', g: 'location', l: 'Idő' },
  { k: 'speed', g: 'vehicle', l: 'Sebesség' }, { k: 'rpm', g: 'vehicle', l: 'Fordulatszám' }, { k: 'gear', g: 'vehicle', l: 'Fokozat' },
  { k: 'fuel', g: 'vehicle', l: 'Üzemanyag' }, { k: 'engine', g: 'vehicle', l: 'Motor' }, { k: 'lights', g: 'vehicle', l: 'Lámpa' },
  { k: 'lock', g: 'vehicle', l: 'Zár' }, { k: 'belt', g: 'vehicle', l: 'Biztonsági öv' }, { k: 'cruise', g: 'vehicle', l: 'Tempomat' },
  { k: 'weapon', g: 'weapon', l: 'Lőszer' },
];
const FONTS = {
  sans: "'Segoe UI',Roboto,Arial,sans-serif",
  mono: "Consolas,'Courier New',monospace",
  condensed: "'Bahnschrift','Arial Narrow',Arial,sans-serif",
};
const P = {
  stress: 'M2 12h4l3-8 5 16 3-8h5',
  health: 'M12 21.35l-1.45-1.32C5.4 15.36 2 12.28 2 8.5 2 5.42 4.42 3 7.5 3c1.74 0 3.41.81 4.5 2.09C13.09 3.81 14.76 3 16.5 3 19.58 3 22 5.42 22 8.5c0 3.78-3.4 6.86-8.55 11.54L12 21.35z',
  armor: 'M12 1L3 5v6c0 5.55 3.84 10.74 9 12 5.16-1.26 9-6.45 9-12V5l-9-4z',
  hunger: 'M11 9H9V2H7v7H5V2H3v7c0 2.12 1.66 3.84 3.75 3.97V22h2.5v-9.03C11.34 12.84 13 11.12 13 9V2h-2v7zm5-3v8h2.5v8H21V2c-2.76 0-5 2.24-5 4z',
  thirst: 'M12 2.69l5.66 5.66a8 8 0 11-11.31 0L12 2.69z',
  stamina: 'M7 2v11h3v9l7-12h-4l4-8z',
  oxygen: 'M12 3a9 9 0 100 18 9 9 0 000-18zm0 3a6 6 0 110 12 6 6 0 010-12z',
  voice: 'M12 14a3 3 0 003-3V5a3 3 0 00-6 0v6a3 3 0 003 3zm5-3a5 5 0 01-10 0H5a7 7 0 006 6.92V21h2v-3.08A7 7 0 0019 11h-2z',
  money: 'M2 6h20v12H2V6zm10 2.5a3.5 3.5 0 100 7 3.5 3.5 0 000-7z',
  bank: 'M12 2L2 7v2h20V7L12 2zM4 11v7h3v-7H4zm6.5 0v7h3v-7h-3zM17 11v7h3v-7h-3zM2 20v2h20v-2H2z',
  pp: 'M12 2l3.09 6.26L22 9.27l-5 4.87 1.18 6.88L12 17.77l-6.18 3.25L7 14.14 2 9.27l6.91-1.01L12 2z',
  job: 'M20 7h-4V5a2 2 0 00-2-2h-4a2 2 0 00-2 2v2H4a2 2 0 00-2 2v10a2 2 0 002 2h16a2 2 0 002-2V9a2 2 0 00-2-2zM10 5h4v2h-4V5z',
  id: 'M12 12a4 4 0 100-8 4 4 0 000 8zm0 2c-3.3 0-8 1.7-8 5v1h16v-1c0-3.3-4.7-5-8-5z',
  faction: 'M12 7V3H2v18h20V7H12zM6 19H4v-2h2v2zm0-4H4v-2h2v2zm0-4H4V9h2v2zm0-4H4V5h2v2zm4 12H8v-2h2v2zm0-4H8v-2h2v2zm0-4H8V9h2v2zm0-4H8V5h2v2zm10 12h-8v-2h2v-2h-2v-2h2v-2h-2V9h8v10zm-2-8h-2v2h2v-2zm0 4h-2v2h2v-2z',
  fuel: 'M19.77 7.23l.01-.01-3.72-3.72L15 4.56l2.11 2.11c-.94.36-1.61 1.26-1.61 2.33a2.5 2.5 0 002.5 2.5c.36 0 .69-.08 1-.21v7.21c0 .55-.45 1-1 1s-1-.45-1-1V14c0-1.1-.9-2-2-2h-1V5c0-1.1-.9-2-2-2H6c-1.1 0-2 .9-2 2v16h10v-7.5h1.5v5a2.5 2.5 0 005 0V9c0-.69-.28-1.32-.73-1.77zM12 10H6V5h6v5z',
  engine: 'M7 4v2h3v2H7.5L6 10H4V8H2v8h2v-2h2l2 2h6v-2h2v2h2v-6h-2l-1-2h-3V6h3V4H7z',
  lights: 'M12 2a7 7 0 00-4 12.74V17h8v-2.74A7 7 0 0012 2zM9 19h6v2H9z',
  lock: 'M18 8h-1V6A5 5 0 007 6v2H6a2 2 0 00-2 2v10a2 2 0 002 2h12a2 2 0 002-2V10a2 2 0 00-2-2zM9 6a3 3 0 016 0v2H9V6z',
  weapon: 'M3 8h16l2 2v2h-6v2h-3v-2H9l-1 6H5l1-6H3V8z',
  belt: 'M12 2.5a2.2 2.2 0 100 4.4 2.2 2.2 0 000-4.4zM7 21V11a5 5 0 0110 0v10M7.5 10.5l9 8',
  cruise: 'M4 18a8 8 0 1116 0M12 18l4-6',
};
const STROKE = { belt: 1, cruise: 1, stress: 1 };
const ic = (k, cls = '') => `<svg class="ico ${STROKE[k] ? 's' : ''} ${cls}" viewBox="0 0 24 24"><path ${k === 'money' ? 'fill-rule="evenodd"' : ''} d="${P[k]}"/></svg>`;

const DEMO = {
  health: 82, armor: 45, hunger: 64, thirst: 52, stress: 35, stamina: 70, oxygen: 90,
  voice: { lvl: 2, talking: true, radio: false }, faction: { label: 'Rendőrség', balance: 250000 }, money: 12500, bank: 87340, pp: 1500, job: 'Rendőr · Őrmester', id: 12,
  street: 'Vinewood Boulevard', zone: 'Vinewood', deg: 45, dir: 'ÉK', time: '14:32', inVeh: true, armed: true,
  ammo: { clip: 12, total: 84 },
  veh: { speed: 124, rpm: 0.62, gear: 4, fuel: 54, engineOn: true, engineHp: 90, lights: 1, locked: true,
         beltable: true, belt: true, cruise: true, cruiseSpeed: 120, cruisable: true },
};

/* ═════ Állapot ═════ */
let S = null, DEF = null, D = null, editing = false, tab = 0, saveT = null;
const cache = {};
const E = k => cache[k] || (cache[k] = $(`#hud [data-k="${k}"]`));

/* ═════ HUD felépítés ═════ */
const stHTML = k => `<div class="st" data-k="${k}">
  <div class="box"><svg class="ring" viewBox="0 0 44 44"><circle class="trk" cx="22" cy="22" r="19"/><circle class="val" cx="22" cy="22" r="19"/></svg>${ic(k)}</div>
  <div class="bar"><i></i></div><span class="num"></span></div>`;

function build() {
  const h = $('#hud');
  const grp = (g, inner) => `<div class="grp" data-g="${g}" data-name="${GROUPS[g]}">${inner}</div>`;
  h.innerHTML =
    grp('status', ['health', 'armor', 'hunger', 'thirst', 'stress', 'stamina', 'oxygen'].map(stHTML).join('') +
      `<div class="vc" data-k="voice"><div class="box">${ic('voice')}</div><div class="lv"><i></i><i></i><i></i></div></div>`) +
    grp('info', `<div class="info">
      <div class="ln" data-k="money">${ic('money')}<b>-</b></div>
      <div class="ln" data-k="bank">${ic('bank')}<b>-</b></div>
      <div class="ln" data-k="faction">${ic('faction')}<b>-</b></div>
      <div class="ln" data-k="pp">${ic('pp')}<b>-</b></div>
      <div class="ln" data-k="job">${ic('job')}<b>-</b></div>
      <div class="ln" data-k="id">${ic('id')}<b>-</b></div></div>`) +
    grp('location', `<div class="loc">
      <div class="street" data-k="street"><b>-</b><small></small></div>
      <div class="r2"><span data-k="compass"><b>N</b> <small>0°</small></span><span data-k="time">00:00</span></div></div>`) +
    grp('vehicle', `<div class="veh">
      <div class="spd"><b data-k="speed">0</b><small class="unit">KM/H</small><span class="gear" data-k="gear">N</span></div>
      <div class="rpm" data-k="rpm">${'<i></i>'.repeat(24)}</div>
      <div class="fuel" data-k="fuel">${ic('fuel')}<div class="bar"><i></i></div></div>
      <div class="inds">
        <div class="ind" data-k="engine">${ic('engine')}</div>
        <div class="ind" data-k="lights">${ic('lights')}</div>
        <div class="ind" data-k="lock">${ic('lock')}</div>
        <div class="ind" data-k="belt">${ic('belt')}</div>
        <div class="ind" data-k="cruise">${ic('cruise')}<em></em></div></div></div>`) +
    grp('weapon', `<div class="wp" data-k="weapon">${ic('weapon')}<span>0</span><small>/ 0</small></div>`);
  Object.keys(cache).forEach(k => delete cache[k]);
  bindDrag();
}

/* ═════ Beállítások alkalmazása ═════ */
function applyAll() {
  const r = document.documentElement.style, h = $('#hud');
  r.setProperty('--op', S.opacity); r.setProperty('--txt', S.textColor);
  r.setProperty('--glass', S.glassOpacity); r.setProperty('--ff', FONTS[S.font] || FONTS.sans);
  h.classList.toggle('glass', !!S.glass);
  h.classList.toggle('vals', !!S.showValues);
  h.classList.toggle('style-bar', S.style === 'bar');
  h.classList.toggle('edit', editing);
  document.querySelectorAll('.unit').forEach(u => u.textContent = S.unit === 'mph' ? 'MPH' : 'KM/H');
  for (const g in GROUPS) {
    const el = $(`.grp[data-g="${g}"]`), c = S.groups[g];
    el.style.left = c.x + '%'; el.style.top = c.y + '%';
    el.style.transform = `scale(${S.scale * c.scale})`;
    el.classList.toggle('col', c.dir === 'col');
  }
  ITEMS.forEach(i => { const el = E(i.k); if (el) el.style.setProperty('--c', S.items[i.k].color); });
  update(D);
}

/* ═════ Adatfrissítés ═════ */
const fmt = n => (S.currency || '') + Number(n || 0).toLocaleString('en-US');
const setTxt = (el, t) => { if (el && el.textContent !== String(t)) el.textContent = t; };

function update(d) {
  if (!S) return;
  D = d;
  const v = editing ? DEMO : d;
  if (!v) return;
  $('#hud').style.visibility = (d && d.hidden && !editing) ? 'hidden' : 'visible';
  const on = k => S.items[k].on;
  const gOn = g => S.groups[g].on;

  const show = { status: gOn('status'), info: gOn('info'), location: gOn('location'),
    vehicle: gOn('vehicle') && (v.inVeh || editing), weapon: gOn('weapon') && (v.armed || editing) };
  for (const g in show) $(`.grp[data-g="${g}"]`).classList.toggle('off', !show[g]);

  // státusz körök
  ['health', 'armor', 'hunger', 'thirst', 'stress', 'stamina', 'oxygen'].forEach(k => {
    const el = E(k), val = clamp(v[k], 0, 100);
    const idle = (k === 'armor' || k === 'stress') ? val <= 0 : val >= 99;
    el.classList.toggle('off', !on(k) || (S.items[k].auto && idle && !editing));
    el.querySelector('.val').style.strokeDashoffset = 119.4 * (1 - val / 100);
    el.querySelector('.bar i').style.width = val + '%';
    setTxt(el.querySelector('.num'), val);
    el.classList.toggle('low', k === 'stress' ? val > 80 : val < 20 && k !== 'armor' && k !== 'stamina');
  });

  // hang
  const vc = E('voice');
  vc.classList.toggle('off', !on('voice'));
  vc.classList.toggle('talk', !!v.voice.talking);
  vc.classList.toggle('radio', !!v.voice.radio);
  vc.querySelectorAll('.lv i').forEach((i, n) => i.classList.toggle('on', n < v.voice.lvl));

  // infók
  [['money', fmt(v.money)], ['bank', fmt(v.bank)], ['pp', v.pp == null ? '— PP' : Number(v.pp).toLocaleString('en-US') + ' PP'], ['job', v.job || '-'], ['id', 'ID ' + v.id]].forEach(([k, t]) => {
    const el = E(k); el.classList.toggle('off', !on(k)); setTxt(el.querySelector('b'), t);
  });

  // frakció számla (csak leader)
  const fc = E('faction');
  fc.classList.toggle('off', !on('faction') || !v.faction);
  if (v.faction) setTxt(fc.querySelector('b'), (v.faction.label ? v.faction.label + ' · ' : '') + (v.faction.balance == null ? '—' : fmt(v.faction.balance)));

  // hely
  const st = E('street'); st.classList.toggle('off', !on('street'));
  setTxt(st.querySelector('b'), v.street || '-'); setTxt(st.querySelector('small'), v.zone || '');
  const cp = E('compass'); cp.classList.toggle('off', !on('compass'));
  setTxt(cp.querySelector('b'), v.dir); setTxt(cp.querySelector('small'), v.deg + '°');
  const tm = E('time'); tm.classList.toggle('off', !on('time')); setTxt(tm, v.time);

  // fegyver
  const wp = E('weapon'); wp.classList.toggle('off', !on('weapon'));
  if (v.ammo) { setTxt(wp.children[1], v.ammo.clip); setTxt(wp.querySelector('small'), '/ ' + v.ammo.total); }

  // jármű
  if (show.vehicle && v.veh) {
    const c = v.veh;
    const sp = E('speed'); sp.classList.toggle('off', !on('speed'));
    setTxt(sp, Math.round(S.unit === 'mph' ? c.speed * 0.621371 : c.speed));
    $('.unit').classList.toggle('off', !on('speed'));
    const gr = E('gear'); gr.classList.toggle('off', !on('gear')); setTxt(gr, c.gear);
    const rp = E('rpm'); rp.classList.toggle('off', !on('rpm'));
    const n = Math.round(c.rpm * 24);
    rp.querySelectorAll('i').forEach((i, x) => { i.classList.toggle('on', x < n); i.classList.toggle('red', x >= 20); });
    const fu = E('fuel'); fu.classList.toggle('off', !on('fuel'));
    fu.classList.toggle('warn', c.fuel < 15);
    fu.querySelector('.bar i').style.width = clamp(c.fuel, 0, 100) + '%';

    const en = E('engine'); en.classList.toggle('off', !on('engine'));
    en.classList.toggle('on', c.engineOn);
    en.classList.toggle('bad', c.engineHp < 25); en.classList.toggle('warn', c.engineHp >= 25 && c.engineHp < 50);
    const li = E('lights'); li.classList.toggle('off', !on('lights'));
    li.classList.toggle('on', c.lights > 0); li.classList.toggle('warn', c.lights === 2);
    const lk = E('lock'); lk.classList.toggle('off', !on('lock')); lk.classList.toggle('on', c.locked);
    const be = E('belt'); be.classList.toggle('off', !on('belt') || !c.beltable);
    be.classList.toggle('on', c.belt);
    be.classList.toggle('bad', !c.belt && c.speed > 5);
    be.classList.toggle('blink', !c.belt && c.speed > 5);
    const cr = E('cruise'); cr.classList.toggle('off', !on('cruise') || !c.cruisable);
    cr.classList.toggle('on', c.cruise);
    setTxt(cr.querySelector('em'), Math.round(S.unit === 'mph' ? c.cruiseSpeed * 0.621371 : c.cruiseSpeed));
  }
}

/* ═════ Húzás (szerkesztő módban) ═════ */
let drag = null;
function bindDrag() {
  document.querySelectorAll('.grp').forEach(el => {
    el.onmousedown = e => {
      if (!editing) return;
      const r = el.getBoundingClientRect();
      drag = { g: el.dataset.g, ox: e.clientX - r.left, oy: e.clientY - r.top };
      e.preventDefault();
    };
  });
}
window.addEventListener('mousemove', e => {
  if (!drag) return;
  const c = S.groups[drag.g];
  c.x = +clamp((e.clientX - drag.ox) / innerWidth * 100, 0, 98).toFixed(2);
  c.y = +clamp((e.clientY - drag.oy) / innerHeight * 100, 0, 98).toFixed(2);
  applyAll();
});
window.addEventListener('mouseup', () => { if (drag) { drag = null; save(); } });

/* ═════ Mentés ═════ */
function save() {
  clearTimeout(saveT);
  saveT = setTimeout(() => post('save', { settings: S }), 350);
}

/* ═════ Panel ═════ */
const sw = (p, cls = '') => `<div class="sw ${cls} ${getP(S, p) ? 'on' : ''}" data-a="toggle" data-p="${p}"></div>`;
const sel = (p, opts) => `<select data-p="${p}">${opts.map(([v, l]) => `<option value="${v}" ${getP(S, p) === v ? 'selected' : ''}>${l}</option>`).join('')}</select>`;
const rng = (p, min, max, step) => `<input type="range" data-p="${p}" min="${min}" max="${max}" step="${step}" value="${getP(S, p)}"><span class="rv">${(+getP(S, p)).toFixed(2)}</span>`;
const row = (l, c) => `<div class="rw"><label>${l}</label>${c}</div>`;

function tabGeneral() {
  return `<div class="hint">A panel nyitva tartása alatt az elemeket egérrel húzhatod a helyükre.</div>` +
    row('Stílus', sel('style', [['circle', 'Körök'], ['bar', 'Csíkok']])) +
    row('Mértékegység', sel('unit', [['kmh', 'km/h'], ['mph', 'mph']])) +
    row('Betűtípus', sel('font', [['sans', 'Alap'], ['mono', 'Monospace'], ['condensed', 'Keskeny']])) +
    row('Méret', rng('scale', 0.6, 1.6, 0.05)) +
    row('Átlátszóság', rng('opacity', 0.3, 1, 0.05)) +
    row('Értékek mutatása', sw('showValues')) +
    row('Üveg háttér', sw('glass')) +
    row('Háttér erőssége', rng('glassOpacity', 0, 0.8, 0.05)) +
    row('Szövegszín', `<input type="color" data-p="textColor" value="${S.textColor}">`) +
    row('Pénznem jel', `<input type="text" data-p="currency" value="${S.currency}" maxlength="4">`) +
    row('Minimap', sel('minimap', [['always', 'Mindig'], ['vehicle', 'Csak járműben'], ['never', 'Soha']]));
}
function tabItems() {
  let h = '', last = '';
  ITEMS.forEach(i => {
    if (i.g !== last) { h += `<div class="sec">${GROUPS[i.g]}</div>`; last = i.g; }
    h += `<div class="rw"><label>${i.l}</label><div class="grow">
      ${i.a ? `<small>auto</small>${sw(`items.${i.k}.auto`, 'mini')}` : ''}
      <input type="color" data-p="items.${i.k}.color" value="${S.items[i.k].color}">
      ${sw(`items.${i.k}.on`)}</div></div>`;
  });
  return h;
}
function tabLayout() {
  let h = `<div class="hint">Minden csoport külön ki/be kapcsolható és méretezhető. Az "auto" a teli értékű státuszt elrejti.</div>`;
  for (const g in GROUPS) {
    h += `<div class="sec">${GROUPS[g]}</div>` +
      row('Látható', sw(`groups.${g}.on`)) +
      (g === 'status' ? row('Elrendezés', sel('groups.status.dir', [['row', 'Vízszintes'], ['col', 'Függőleges']])) : '') +
      row('Méret', rng(`groups.${g}.scale`, 0.6, 2, 0.05)) +
      row('Pozíció', `<button class="mini-btn" data-a="resetpos" data-g="${g}">Alaphelyzet</button>`);
  }
  return h;
}

function panel() {
  const p = $('#panel');
  p.innerHTML = `<header><b>HUD beállítások</b><button class="x" data-a="close">✕</button></header>
    <nav>${['Általános', 'Elemek', 'Elrendezés'].map((t, i) => `<button data-tab="${i}" class="${tab === i ? 'act' : ''}">${t}</button>`).join('')}</nav>
    <div class="body">${[tabGeneral, tabItems, tabLayout][tab]()}</div>
    <footer><button data-a="reset">Mind alaphelyzet</button><button class="pri" data-a="close">Kész</button></footer>`;
}

function openEdit() { editing = true; $('#panel').classList.remove('hidden'); panel(); applyAll(); }
function closeEdit() {
  editing = false; $('#panel').classList.add('hidden'); applyAll(); save(); post('close');
}

$('#panel').addEventListener('click', e => {
  const t = e.target.closest('[data-tab],[data-a]');
  if (!t) return;
  if (t.dataset.tab !== undefined) { tab = +t.dataset.tab; return panel(); }
  switch (t.dataset.a) {
    case 'close': closeEdit(); break;
    case 'toggle': setP(S, t.dataset.p, !getP(S, t.dataset.p)); applyAll(); save(); panel(); break;
    case 'resetpos': { const g = t.dataset.g; S.groups[g].x = DEF.groups[g].x; S.groups[g].y = DEF.groups[g].y; S.groups[g].scale = DEF.groups[g].scale; if (DEF.groups[g].dir) S.groups[g].dir = DEF.groups[g].dir; applyAll(); save(); panel(); break; }
    case 'reset': S = clone(DEF); applyAll(); save(); panel(); break;
  }
});
$('#panel').addEventListener('input', e => {
  const p = e.target.dataset.p;
  if (!p) return;
  let v = e.target.value;
  if (e.target.type === 'range') { v = parseFloat(v); const rv = e.target.nextElementSibling; if (rv) rv.textContent = v.toFixed(2); }
  setP(S, p, v); applyAll(); save();
});
document.addEventListener('keydown', e => { if (e.key === 'Escape' && editing) closeEdit(); });

/* ═════ Toast ═════ */
let toastT;
function toast(t) {
  const el = $('#toast'); el.textContent = t; el.classList.add('show');
  clearTimeout(toastT); toastT = setTimeout(() => el.classList.remove('show'), 1800);
}

/* ═════ Lua ↔ NUI ═════ */
window.addEventListener('message', e => {
  const m = e.data;
  if (m.action === 'update') update(m.data);
  else if (m.action === 'toast') toast(m.text);
  else if (m.action === 'edit' && S) openEdit();
});

post('ready').then(r => {
  DEF = r.defaults;
  S = merge(clone(DEF), r.settings || {});
  build(); applyAll();
});
