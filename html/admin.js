(() => {
  const q = s => document.querySelector(s);
  const call = (n, d) => fetch(`https://${GetParentResourceName()}/${n}`, {
    method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(d || {})
  }).then(r => r.json()).catch(() => ({}));
  const esc = s => String(s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

  const root = q('#fadmin');
  let jobs = [], L = {}, filter = '', onlySet = false;

  function open(m) {
    jobs = Array.isArray(m.jobs) ? m.jobs : [];
    L = (m.leaders && !Array.isArray(m.leaders)) ? m.leaders : {};
    filter = ''; onlySet = false;
    q('#fa-search').value = ''; q('#fa-only').checked = false;
    root.classList.remove('hidden');
    render();
  }

  function close() { root.classList.add('hidden'); call('fadminClose'); }

  function row(j) {
    const c = L[j.name];
    const on = !!c && c.enabled !== false;
    const known = !c || j.grades.some(g => g.grade === c.grade);
    const opts = j.grades.map(g =>
      `<option value="${g.grade}" ${c && c.grade === g.grade ? 'selected' : ''}>${g.grade} · ${esc(g.label)}</option>`).join('');
    return `<div class="fa-row ${on ? 'on' : ''}" data-j="${esc(j.name)}">
      <div class="fa-n"><b>${esc(j.label)}</b><small>${esc(j.name)}</small></div>
      <select data-a="grade"><option value="">— nincs leader —</option>${opts}</select>
      <div class="fa-seg ${c ? '' : 'dis'}">
        <button data-a="mode" data-m="min" class="${c && !c.exact ? 'act' : ''}">Ettől felfelé</button>
        <button data-a="mode" data-m="exact" class="${c && c.exact ? 'act' : ''}">Csak ez</button>
      </div>
      <div class="fa-sw ${on ? 'on' : ''} ${c ? '' : 'dis'}" data-a="toggle"></div>
      ${known ? '' : '<div class="fa-warn">⚠ A beállított rang már nem létezik ennél a frakciónál.</div>'}
    </div>`;
  }

  function render() {
    const f = filter.toLowerCase();
    const list = jobs.filter(j => (j.label + ' ' + j.name).toLowerCase().includes(f) && (!onlySet || L[j.name]));
    q('#fa-list').innerHTML = list.map(row).join('') || '<div class="fa-empty">Nincs találat</div>';
    const n = Object.values(L).filter(c => c.enabled !== false).length;
    q('#fa-count').textContent = n + ' beállított frakció';
  }

  q('#fa-list').addEventListener('change', e => {
    if (e.target.dataset.a !== 'grade') return;
    const name = e.target.closest('.fa-row').dataset.j;
    if (e.target.value === '') delete L[name];
    else L[name] = { grade: Number(e.target.value), exact: (L[name] && L[name].exact) || false, enabled: true };
    render();
  });

  q('#fa-list').addEventListener('click', e => {
    const t = e.target.closest('[data-a]');
    if (!t || t.tagName === 'SELECT') return;
    const name = t.closest('.fa-row').dataset.j;
    const c = L[name];
    if (!c) return;
    if (t.dataset.a === 'mode') c.exact = t.dataset.m === 'exact';
    else if (t.dataset.a === 'toggle') c.enabled = c.enabled === false;
    render();
  });

  q('#fa-search').addEventListener('input', e => { filter = e.target.value; render(); });
  q('#fa-only').addEventListener('change', e => { onlySet = e.target.checked; render(); });
  q('#fa-save').addEventListener('click', () => call('fadminSave', { leaders: L }));
  q('#fa-close').addEventListener('click', close);
  q('#fa-x').addEventListener('click', close);
  document.addEventListener('keydown', e => { if (e.key === 'Escape' && !root.classList.contains('hidden')) close(); });

  let t;
  window.addEventListener('message', e => {
    const m = e.data;
    if (m.action === 'fadmin') open(m);
    else if (m.action === 'fadminSaved') {
      const el = q('#fa-toast'); el.classList.add('show');
      clearTimeout(t); t = setTimeout(() => el.classList.remove('show'), 1800);
    }
  });
})();
