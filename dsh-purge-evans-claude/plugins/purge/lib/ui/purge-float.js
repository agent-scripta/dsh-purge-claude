/* PURGE_FLOAT · dsh-purge 面板（入口在「+」菜单，无悬浮球） */
(function () {
  if (window.__PURGE_FLOAT_READY__) return;
  window.__PURGE_FLOAT_READY__ = true;
  if (document.getElementById('purge-panel')) return;

  var DATA = window.__PURGE_STATUS__ || { version: '?', variant: '?', date: '?', tier: '?', active: 0, tiers: '' };

  var CSS = [
    '#purge-panel{position:fixed;right:18px;bottom:80px;z-index:2147482000;width:310px;max-height:70vh;overflow:auto;background:#fff;color:#222;border-radius:12px;box-shadow:0 8px 28px rgba(0,0,0,.32);padding:14px;font-size:13px;line-height:1.6;display:none;font-family:inherit}',
    '#purge-panel.open{display:block}',
    '#purge-panel .pf-head{display:flex;align-items:center;justify-content:space-between;margin-bottom:6px}',
    '#purge-panel .pf-title{font-weight:700;font-size:15px}',
    '#purge-panel .pf-close{border:none;background:transparent;font-size:18px;line-height:1;cursor:pointer;color:#888;padding:0 2px}',
    '#purge-panel .pf-close:hover{color:#222}',
    '#purge-panel .pf-row{margin:3px 0}',
    '#purge-panel .pf-k{color:#888;display:inline-block;width:52px}',
    '#purge-panel .pf-sec{margin-top:10px;font-weight:700;color:#0b6bcb;border-top:1px solid #eee;padding-top:8px}',
    '#purge-panel .pf-cmd{display:block;width:100%;text-align:left;margin:4px 0;padding:6px 8px;border:1px solid #e2e2e2;border-radius:6px;background:#f7f9fc;cursor:pointer;font-family:ui-monospace,monospace;font-size:12px;color:#222}',
    '#purge-panel .pf-cmd:hover{background:#eaf3ff;border-color:#0b6bcb}',
    '.pf-toast{position:fixed;left:50%;bottom:40px;transform:translateX(-50%);background:#222;color:#fff;padding:8px 14px;border-radius:8px;font-size:13px;opacity:0;transition:opacity .2s;z-index:2147482100;pointer-events:none}',
    '.pf-toast.show{opacity:1}',
    '@media (prefers-color-scheme:dark){#purge-panel{background:#1e1e1e;color:#eee}#purge-panel .pf-cmd{background:#2a2a2a;border-color:#444;color:#eee}#purge-panel .pf-sec{border-color:#444}#purge-panel .pf-close:hover{color:#eee}}'
  ].join('');
  var style = document.createElement('style');
  style.textContent = CSS;
  document.head.appendChild(style);

  var panel = document.createElement('div');
  panel.id = 'purge-panel';
  panel.className = 'pf-panel';
  document.body.appendChild(panel);
  var toast = document.createElement('div');
  toast.className = 'pf-toast';
  document.body.appendChild(toast);

  function esc(s) { return String(s == null ? '?' : s).replace(/[&<>"]/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]; }); }
  function showToast(msg) { toast.textContent = msg; toast.classList.add('show'); clearTimeout(showToast._t); showToast._t = setTimeout(function () { toast.classList.remove('show'); }, 1800); }
  function copy(text) {
    if (navigator.clipboard && navigator.clipboard.writeText) {
      navigator.clipboard.writeText(text).then(function () { showToast('已复制：' + text); }, function () { fb(text); });
    } else fb(text);
    function fb(t) {
      var ta = document.createElement('textarea');
      ta.value = t; document.body.appendChild(ta); ta.select();
      try { document.execCommand('copy'); showToast('已复制：' + t); } catch (e) { showToast('复制失败，请手动复制'); }
      document.body.removeChild(ta);
    }
  }
  function cmd(text, label) {
    var b = document.createElement('button');
    b.className = 'pf-cmd';
    b.textContent = label || text;
    b.onclick = function (e) { e.stopPropagation(); copy(text); };
    return b;
  }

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

  function render() {
    var tiers = String(DATA.tiers || '').split(/\s+/).filter(Boolean);
    panel.innerHTML = '';
    var head = document.createElement('div'); head.className = 'pf-head';
    var t = document.createElement('div'); t.className = 'pf-title'; t.textContent = '\uD83D\uDC1F dsh-purge';
    var x = document.createElement('button'); x.className = 'pf-close'; x.textContent = '\u00D7';
    x.onclick = function (e) { e.stopPropagation(); panel.classList.remove('open'); };
    head.appendChild(t); head.appendChild(x); panel.appendChild(head);

    var info = document.createElement('div');
    info.innerHTML =
      '<div class="pf-row"><span class="pf-k">版本</span>' + esc(DATA.version) + ' \u00B7 ' + esc(DATA.variant) + '</div>' +
      '<div class="pf-row"><span class="pf-k">安装</span>' + esc(DATA.date) + '</div>' +
      '<div class="pf-row"><span class="pf-k">档位</span>' + esc(DATA.tier) + (String(DATA.active) === '1' || DATA.active === 1 ? '\uFF08已激活\uFF09' : '\uFF08未激活\uFF09') + '</div>';
    panel.appendChild(info);

    var s1 = document.createElement('div'); s1.className = 'pf-sec'; s1.textContent = '切档（点击复制命令）';
    panel.appendChild(s1);
    tiers.forEach(function (k) {
      var label = TIER_CN[k] || k;
      panel.appendChild(cmd('/purge ' + k, label + '  /purge ' + k));
    });

    var s2 = document.createElement('div'); s2.className = 'pf-sec'; s2.textContent = '工具';
    panel.appendChild(s2);
    [['/purge panel', '打开面板'], ['/purge status', '查看状态'], ['/purge update', '更新破甲'], ['/purge switch', '列出版本'], ['/purge uninstall', '卸载破甲']]
      .forEach(function (it) { panel.appendChild(cmd(it[0], it[1] + '  ' + it[0])); });
  }
  render();

  function toggle() { panel.classList.toggle('open'); }

  // ---- 注入到「+」菜单（技能 / 插件 / 更多工具 那个列表）----
  var MENU_LABEL = '\u66f4\u591a\u5de5\u5177'; // 更多工具
  var MY_LABEL = '\u7834\u7532\u9762\u677f';   // 破甲面板
  var injecting = false;

  function findLeafByText(text) {
    var nodes = document.querySelectorAll('*');
    for (var i = 0; i < nodes.length; i++) {
      var el = nodes[i];
      if (!el.children || el.children.length === 0) {
        if ((el.textContent || '').trim() === text) return el;
      }
    }
    return null;
  }

  function injectMenuItem() {
    if (injecting) return;
    if (document.querySelector('[data-purge-menu-item]')) return;
    var leaf = findLeafByText(MENU_LABEL);
    if (!leaf) return;
    injecting = true;
    try {
      // 纯结构找"行"和"列表"（不依赖布局/高度，jsdom 与真机都适用）
      var row = leaf, list = null;
      for (var d = 0; d < 7 && row.parentElement; d++) {
        var par = row.parentElement;
        var kids = Array.prototype.slice.call(par.children);
        if (kids.length >= 3) {
          var slim = kids.filter(function (k) {
            var tx = (k.textContent || '').trim();
            return tx.length > 0 && tx.length <= 14 && tx.indexOf('\n') < 0;
          });
          if (slim.length === kids.length) { list = par; break; }
        }
        row = par;
      }
      if (!list) return;
      var clone = row.cloneNode(true);
      clone.setAttribute('data-purge-menu-item', '1');
      var subs = clone.querySelectorAll('*');
      var done = false;
      for (var j = 0; j < subs.length; j++) {
        var n = subs[j];
        if (!n.children || n.children.length === 0) {
          if ((n.textContent || '').trim() === MENU_LABEL) { n.textContent = MY_LABEL; done = true; break; }
        }
      }
      if (!done) clone.textContent = MY_LABEL;
      clone.style.cursor = 'pointer';
      clone.addEventListener('click', function (e) {
        e.preventDefault();
        e.stopPropagation();
        try { document.body.dispatchEvent(new MouseEvent('mousedown', { bubbles: true })); } catch (_) {}
        toggle();
      }, true);
      list.appendChild(clone);
    } finally {
      injecting = false;
    }
  }

  if (typeof MutationObserver !== 'undefined' && document.body) {
    var pending = 0;
    var mo = new MutationObserver(function () {
      if (pending) return;
      pending = setTimeout(function () { pending = 0; injectMenuItem(); }, 150);
    });
    mo.observe(document.body, { childList: true, subtree: true });
  }
})();
