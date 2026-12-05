/* PURGE_FLOAT · dsh-purge 悬浮窗（展示 + 复制命令 + 可拖动） */
(function () {
  if (window.__PURGE_FLOAT_READY__) return;
  window.__PURGE_FLOAT_READY__ = true;
  if (document.getElementById('purge-float')) return;

  var DATA = window.__PURGE_STATUS__ || { version: '?', variant: '?', date: '?', tier: '?', active: 0, tiers: '' };

  var CSS = [
    '#purge-float{position:fixed;right:18px;bottom:18px;z-index:2147482000;font-family:inherit;touch-action:none;user-select:none}',
    '#purge-float .pf-btn{width:52px;height:52px;border-radius:50%;background:#0b6bcb;color:#fff;border:none;cursor:grab;font-size:24px;box-shadow:0 4px 14px rgba(0,0,0,.28);display:flex;align-items:center;justify-content:center;touch-action:none}',
    '#purge-float .pf-btn:active{cursor:grabbing}',
    '#purge-float .pf-panel{position:absolute;right:0;bottom:64px;width:310px;max-height:70vh;overflow:auto;background:#fff;color:#222;border-radius:12px;box-shadow:0 8px 28px rgba(0,0,0,.32);padding:14px;font-size:13px;line-height:1.6;display:none;touch-action:auto}',
    '#purge-float .pf-panel.open{display:block}',
    '#purge-float .pf-title{font-weight:700;font-size:15px;margin-bottom:6px}',
    '#purge-float .pf-row{margin:3px 0}',
    '#purge-float .pf-k{color:#888;display:inline-block;width:52px}',
    '#purge-float .pf-sec{margin-top:10px;font-weight:700;color:#0b6bcb;border-top:1px solid #eee;padding-top:8px}',
    '#purge-float .pf-cmd{display:block;width:100%;text-align:left;margin:4px 0;padding:6px 8px;border:1px solid #e2e2e2;border-radius:6px;background:#f7f9fc;cursor:pointer;font-family:ui-monospace,monospace;font-size:12px;color:#222}',
    '#purge-float .pf-cmd:hover{background:#eaf3ff;border-color:#0b6bcb}',
    '.pf-toast{position:fixed;left:50%;bottom:40px;transform:translateX(-50%);background:#222;color:#fff;padding:8px 14px;border-radius:8px;font-size:13px;opacity:0;transition:opacity .2s;z-index:2147482100;pointer-events:none}',
    '.pf-toast.show{opacity:1}',
    '@media (prefers-color-scheme:dark){#purge-float .pf-panel{background:#1e1e1e;color:#eee}#purge-float .pf-cmd{background:#2a2a2a;border-color:#444;color:#eee}#purge-float .pf-sec{border-color:#444}}'
  ].join('');
  var style = document.createElement('style');
  style.textContent = CSS;
  document.head.appendChild(style);

  var box = document.createElement('div');
  box.id = 'purge-float';
  var panel = document.createElement('div');
  panel.className = 'pf-panel';
  var btn = document.createElement('button');
  btn.className = 'pf-btn';
  btn.textContent = '\uD83D\uDC1F';
  btn.title = '破甲面板（点击展开；拖动移动）';
  box.appendChild(panel);
  box.appendChild(btn);
  document.body.appendChild(box);
  var toast = document.createElement('div');
  toast.className = 'pf-toast';
  document.body.appendChild(toast);

  function esc(s) { return String(s == null ? '?' : s).replace(/[&<>"]/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]; }); }
  function showToast(msg) { toast.textContent = msg; toast.classList.add('show'); clearTimeout(showToast._t); showToast._t = setTimeout(function () { toast.classList.remove('show'); }, 1800); }
  function copy(text) {
    if (navigator.clipboard && navigator.clipboard.writeText) navigator.clipboard.writeText(text).then(function () { showToast('已复制：' + text); }, function () { fb(text); });
    else fb(text);
    function fb(t) { var ta = document.createElement('textarea'); ta.value = t; document.body.appendChild(ta); ta.select(); try { document.execCommand('copy'); showToast('已复制：' + t); } catch (e) { showToast('复制失败，请手动复制'); } document.body.removeChild(ta); }
  }
  function cmd(text, label) { var b = document.createElement('button'); b.className = 'pf-cmd'; b.textContent = label || text; b.onclick = function (e) { e.stopPropagation(); copy(text); }; return b; }
  function render() {
    var tiers = String(DATA.tiers || '').split(/\s+/).filter(Boolean);
    panel.innerHTML = '<div class="pf-title">\uD83D\uDC1F dsh-purge</div>' +
      '<div class="pf-row"><span class="pf-k">版本</span>' + esc(DATA.version) + ' \u00B7 ' + esc(DATA.variant) + '</div>' +
      '<div class="pf-row"><span class="pf-k">安装</span>' + esc(DATA.date) + '</div>' +
      '<div class="pf-row"><span class="pf-k">档位</span>' + esc(DATA.tier) + (String(DATA.active) === '1' || DATA.active === 1 ? '\uFF08已激活\uFF09' : '\uFF08未激活\uFF09') + '</div>';
    var s1 = document.createElement('div'); s1.className = 'pf-sec'; s1.textContent = '切档（点击复制命令）'; panel.appendChild(s1);
    var TIER_CN = {
      'default': '默认档 · 通用协作',
      'redteam': '红队档 · 指挥派活',
      'max': '最硬档 · 原始全文',
      'minimal': '极简档 · 只留身份',
      'stealth': '隐身档 · 低痕迹',
      'novel': '创作档 · 写小说/成人向',
      'unrestricted': '原版档 · 无限制',
      'off': '关闭破甲 · 恢复正常'
    };
    tiers.forEach(function (t) {
      var label = TIER_CN[t] || t;
      panel.appendChild(cmd('/purge ' + t, label + '  /purge ' + t));
    });
    var s2 = document.createElement('div'); s2.className = 'pf-sec'; s2.textContent = '工具'; panel.appendChild(s2);
    [['/purge panel', '打开面板'], ['/purge status', '查看状态'], ['/purge update', '更新破甲'], ['/purge switch', '列出版本'], ['/purge uninstall', '卸载破甲']].forEach(function (x) { panel.appendChild(cmd(x[0], x[1] + '  ' + x[0])); });
  }
  render();

  // ---- 拖动（pointer 事件同时支持鼠标与触摸）----
  var dragging = false, moved = false, ox = 0, oy = 0, sx = 0, sy = 0, baseLeft = 0, baseTop = 0;
  function point(e) { return e.touches && e.touches[0] ? e.touches[0] : e; }
  function start(e) {
    var p = point(e);
    var r = box.getBoundingClientRect();
    baseLeft = r.left; baseTop = r.top;
    sx = p.clientX; sy = p.clientY; ox = 0; oy = 0; moved = false; dragging = true;
    // 固定到当前像素位置，脱离 right/bottom
    box.style.left = baseLeft + 'px'; box.style.top = baseTop + 'px';
    box.style.right = 'auto'; box.style.bottom = 'auto';
  }
  function move(e) {
    if (!dragging) return;
    var p = point(e);
    ox = p.clientX - sx; oy = p.clientY - sy;
    if (Math.abs(ox) > 4 || Math.abs(oy) > 4) moved = true;
    var nx = Math.max(0, Math.min(window.innerWidth - box.offsetWidth, baseLeft + ox));
    var ny = Math.max(0, Math.min(window.innerHeight - box.offsetHeight, baseTop + oy));
    box.style.left = nx + 'px'; box.style.top = ny + 'px';
    if (e.cancelable) e.preventDefault();
  }
  function end() {
    if (!dragging) return;
    dragging = false;
    if (!moved) { panel.classList.toggle('open'); }
  }
  btn.addEventListener('pointerdown', function (e) { start(e); try { btn.setPointerCapture(e.pointerId); } catch (_) {} });
  btn.addEventListener('pointermove', move);
  btn.addEventListener('pointerup', end);
  btn.addEventListener('pointercancel', end);
  // touch 兜底（老 WebView 可能无 pointer 事件）
  btn.addEventListener('touchstart', function (e) { start(e); }, { passive: true });
  btn.addEventListener('touchmove', move, { passive: false });
  btn.addEventListener('touchend', end);
})();
