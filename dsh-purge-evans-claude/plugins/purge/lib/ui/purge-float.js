/* PURGE_FLOAT */
/* dsh-purge 悬浮窗（展示 + 复制命令）。由自启 hook 注入，幂等。 */
(function () {
  if (window.__PURGE_FLOAT_READY__) return;
  window.__PURGE_FLOAT_READY__ = true;
  var MARK = 'data-purge-float';
  if (document.querySelector('[' + MARK + ']')) return;

  var CSS = [
    '#' + 'purge-float{position:fixed;right:18px;bottom:18px;z-index:2147482000;font-family:inherit}',
    '#' + 'purge-float .pf-btn{width:52px;height:52px;border-radius:50%;background:#0b6bcb;color:#fff;border:none;cursor:pointer;font-size:24px;box-shadow:0 4px 14px rgba(0,0,0,.28)}',
    '#' + 'purge-float .pf-panel{display:none;width:310px;max-height:70vh;overflow:auto;background:#fff;color:#222;border-radius:12px;box-shadow:0 8px 28px rgba(0,0,0,.32);padding:14px;margin-bottom:10px;font-size:13px;line-height:1.6}',
    '#' + 'purge-float .pf-panel.open{display:block}',
    '#' + 'purge-float .pf-title{font-weight:700;font-size:15px;margin-bottom:6px}',
    '#' + 'purge-float .pf-row{margin:3px 0}',
    '#' + 'purge-float .pf-k{color:#888;display:inline-block;width:52px}',
    '#' + 'purge-float .pf-sec{margin-top:10px;font-weight:700;color:#0b6bcb;border-top:1px solid #eee;padding-top:8px}',
    '#' + 'purge-float .pf-cmd{display:block;width:100%;text-align:left;margin:4px 0;padding:6px 8px;border:1px solid #e2e2e2;border-radius:6px;background:#f7f9fc;cursor:pointer;font-family:ui-monospace,monospace;font-size:12px}',
    '#' + 'purge-float .pf-cmd:hover{background:#eaf3ff;border-color:#0b6bcb}',
    '#' + 'purge-float .pf-toast{position:fixed;left:50%;bottom:40px;transform:translateX(-50%);background:#222;color:#fff;padding:8px 14px;border-radius:8px;font-size:13px;opacity:0;transition:opacity .2s;z-index:2147482100}',
    '#' + 'purge-float .pf-toast.show{opacity:1}',
    '@media (prefers-color-scheme:dark){' + '#' + 'purge-float .pf-panel{background:#1e1e1e;color:#eee}' + '#' + 'purge-float .pf-cmd{background:#2a2a2a;border-color:#444;color:#eee}' + '}'
  ].join('');

  var style = document.createElement('style');
  style.setAttribute(MARK, '');
  style.textContent = CSS;
  document.head.appendChild(style);

  var box = document.createElement('div');
  box.id = 'purge-float';
  box.setAttribute(MARK, '');
  var panel = document.createElement('div');
  panel.className = 'pf-panel';
  panel.innerHTML = '<div class="pf-title">🐟 dsh-purge</div><div id="pf-body">加载中…</div>';
  var btn = document.createElement('button');
  btn.className = 'pf-btn';
  btn.textContent = '🐟';
  btn.title = '破甲面板';
  var toast = document.createElement('div');
  toast.className = 'pf-toast';
  box.appendChild(panel);
  box.appendChild(btn);
  document.body.appendChild(box);
  document.body.appendChild(toast);

  btn.onclick = function () { panel.classList.toggle('open'); if (panel.classList.contains('open')) load(); };

  function copy(text) {
    if (navigator.clipboard && navigator.clipboard.writeText) {
      navigator.clipboard.writeText(text).then(ok, function () { fallback(text); });
    } else fallback(text);
    function ok() { showToast('已复制：' + text); }
    function fallback(t) {
      var ta = document.createElement('textarea');
      ta.value = t; document.body.appendChild(ta); ta.select();
      try { document.execCommand('copy'); showToast('已复制：' + t); } catch (e) { showToast('复制失败，请手动复制'); }
      document.body.removeChild(ta);
    }
  }
  function showToast(msg) {
    toast.textContent = msg; toast.classList.add('show');
    clearTimeout(showToast._t); showToast._t = setTimeout(function () { toast.classList.remove('show'); }, 1800);
  }
  function cmd(text, label) {
    var b = document.createElement('button');
    b.className = 'pf-cmd'; b.textContent = label || text;
    b.onclick = function () { copy(text); };
    return b;
  }
  function esc(s) { return String(s == null ? '' : s).replace(/[&<>"]/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]; }); }

  function load() {
    fetch('/purge-status.json?t=' + Date.now(), { cache: 'no-store' })
      .then(function (r) { return r.ok ? r.json() : Promise.reject(); })
      .then(render)
      .catch(function () {
        document.getElementById('pf-body').innerHTML = '<div class="pf-row">状态文件不可用（/purge-status.json）</div>';
      });
  }
  function render(d) {
    var body = document.getElementById('pf-body');
    body.innerHTML =
      '<div class="pf-row"><span class="pf-k">版本</span>' + esc(d.version) + ' · ' + esc(d.variant) + '</div>' +
      '<div class="pf-row"><span class="pf-k">安装</span>' + esc(d.date) + '</div>' +
      '<div class="pf-row"><span class="pf-k">档位</span>' + esc(d.tier) + (d.active ? '（已激活）' : '（未激活）') + '</div>';

    var s1 = document.createElement('div'); s1.className = 'pf-sec'; s1.textContent = '切档（点击复制命令）';
    body.appendChild(s1);
    (d.tiers || []).forEach(function (t) { body.appendChild(cmd('/purge ' + t, '切到 ' + t)); });

    var s2 = document.createElement('div'); s2.className = 'pf-sec'; s2.textContent = '工具';
    body.appendChild(s2);
    body.appendChild(cmd('/purge panel', '打开面板'));
    body.appendChild(cmd('/purge status', '查看状态'));
    body.appendChild(cmd('/purge update', '更新破甲'));
    body.appendChild(cmd('/purge switch', '列出版本'));
    body.appendChild(cmd('/purge uninstall', '卸载破甲'));
  }
})();
