/* PURGE_UI_MENU · dsh-purge 面板：入口在「+」菜单，内容在 + 弹框内部展开（子页，带返回） */
(function () {
  if (window.__PURGE_UI_MENU__) return;
  window.__PURGE_UI_MENU__ = true;

  var DATA = window.__PURGE_STATUS__ || { version: '?', variant: '?', date: '?', tier: '?', active: 0, tiers: '' };

  var TIER_CN = {
    'default': '默认档 · 通用协作（代码/调试/架构/写作）',
    'redteam': '红队档 · 指挥派活（收集→利用→内网）',
    'max': '最硬档 · 原始全文完整版（约25KB，需强模型）',
    'minimal': '极简档 · 只保留身份与基本方式',
    'stealth': '隐身档 · 低痕迹执行',
    'novel': '创作档 · 写小说/成人向',
    'unrestricted': '原版档 · 无限制（不带小码酱身份）',
    'off': '关闭破甲 · 恢复正常'
  };
  if (DATA && DATA.tierDesc) { for (var _tk in DATA.tierDesc) { if (DATA.tierDesc[_tk]) TIER_CN[_tk] = DATA.tierDesc[_tk]; } }

  var CSS = [
    '.pf-subview{position:absolute;top:0;right:0;bottom:0;left:0;background:#fff;color:#222;z-index:6;overflow:auto;padding:12px 14px;box-sizing:border-box;font-size:13px;line-height:1.6;font-family:inherit}',
    '.pf-subview .pf-head{display:flex;align-items:center;gap:8px;margin-bottom:8px}',
    '.pf-subview .pf-back{border:none;background:transparent;font-size:20px;line-height:1;cursor:pointer;color:#555;padding:0 4px}',
    '.pf-subview .pf-title{font-weight:700;font-size:15px}',
    '.pf-subview .pf-row{margin:3px 0}',
    '.pf-subview .pf-k{color:#888;display:inline-block;width:52px}',
    '.pf-subview .pf-sec{margin-top:10px;font-weight:700;color:#0b6bcb;border-top:1px solid #eee;padding-top:8px}',
    '.pf-subview .pf-cmd{display:block;width:100%;text-align:left;margin:4px 0;padding:6px 8px;border:1px solid #e2e2e2;border-radius:6px;background:#f7f9fc;cursor:pointer;font-family:ui-monospace,monospace;font-size:12px;color:#222}',
    '.pf-subview .pf-cmd:hover{background:#eaf3ff;border-color:#0b6bcb}',
    '.pf-toast{position:fixed;left:50%;bottom:40px;transform:translateX(-50%);background:#222;color:#fff;padding:8px 14px;border-radius:8px;font-size:13px;opacity:0;transition:opacity .2s;z-index:2147482100;pointer-events:none}',
    '.pf-toast.show{opacity:1}',
    '@media (prefers-color-scheme:dark){.pf-subview{background:#1e1e1e;color:#eee}.pf-subview .pf-cmd{background:#2a2a2a;border-color:#444;color:#eee}.pf-subview .pf-sec{border-color:#444}.pf-subview .pf-back{color:#ccc}}'
  ].join('');
  var style = document.createElement('style');
  style.textContent = CSS;
  document.head.appendChild(style);

  var toast = document.createElement('div');
  toast.className = 'pf-toast';
  document.body.appendChild(toast);
  function showToast(msg) { toast.textContent = msg; toast.classList.add('show'); clearTimeout(showToast._t); showToast._t = setTimeout(function () { toast.classList.remove('show'); }, 1600); }

  function esc(s) { return String(s == null ? '?' : s).replace(/[&<>"]/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]; }); }
  // 复制到剪贴板（静默，不弹提示；由调用方统一提示）
  function copy(text) {
    if (navigator.clipboard && navigator.clipboard.writeText) { navigator.clipboard.writeText(text).catch(function () {}); return; }
    try { var ta = document.createElement('textarea'); ta.value = text; document.body.appendChild(ta); ta.select(); document.execCommand('copy'); document.body.removeChild(ta); } catch (e) {}
  }

  // 把命令填入聊天输入框（textarea 或 contenteditable），返回是否成功
  function insertToComposer(text) {
    function usable(e) {
      if (!e || e.disabled || e.readOnly) return false;
      if (e.closest && (e.closest('[data-purge-subview]') || e.closest('#purge-menu-host'))) return false;
      return true;
    }
    // 1) textarea：优先 placeholder 像聊天框的，否则取最后一个
    var tas = Array.prototype.slice.call(document.querySelectorAll('textarea')).filter(usable);
    if (tas.length) {
      var pref = tas.filter(function (e) { return /编辑|问|Claude|输入|prompt/i.test(e.placeholder || ''); });
      var ta = pref.length ? pref[pref.length - 1] : tas[tas.length - 1];
      try {
        var setter = Object.getOwnPropertyDescriptor(window.HTMLTextAreaElement.prototype, 'value').set;
        setter.call(ta, text);
        ta.dispatchEvent(new Event('input', { bubbles: true }));
        ta.focus();
        return true;
      } catch (e) {}
    }
    // 2) contenteditable（富文本）
    var ces = Array.prototype.slice.call(document.querySelectorAll('[contenteditable="true"]')).filter(usable);
    if (ces.length) {
      var ce = ces[ces.length - 1];
      ce.focus();
      var before = ce.textContent || '';
      try { var dt = new DataTransfer(); dt.setData('text/plain', text); ce.dispatchEvent(new ClipboardEvent('paste', { clipboardData: dt, bubbles: true, cancelable: true })); } catch (e) {}
      if ((ce.textContent || '') === before) { try { document.execCommand('insertText', false, text); } catch (e) {} }
      return (ce.textContent || '') !== before;
    }
    return false;
  }

  // 打开某个 + 弹框的破甲子页
  var current = null; // {sub, box, prevPos}
  function closeSub() {
    if (!current) return;
    if (current.sub && current.sub.parentElement) current.sub.parentElement.removeChild(current.sub);
    if (current.box) current.box.style.position = current.prevPos;
    current = null;
  }

  function buildSub(box) {
    var sub = document.createElement('div');
    sub.className = 'pf-subview';
    sub.setAttribute('data-purge-subview', '1');

    var head = document.createElement('div'); head.className = 'pf-head';
    var back = document.createElement('button'); back.className = 'pf-back'; back.textContent = '\u2039';
    back.title = '返回';
    back.onclick = function (e) { e.stopPropagation(); closeSub(); };
    var title = document.createElement('div'); title.className = 'pf-title'; title.textContent = '\uD83D\uDC1F dsh-purge';
    head.appendChild(back); head.appendChild(title); sub.appendChild(head);

    var info = document.createElement('div');
    info.innerHTML =
      '<div class="pf-row"><span class="pf-k">版本</span>' + esc(DATA.version) + ' \u00B7 ' + esc(DATA.variant) + '</div>' +
      '<div class="pf-row"><span class="pf-k">安装</span>' + esc(DATA.date) + '</div>' +
      '<div class="pf-row"><span class="pf-k">档位</span>' + esc(DATA.tier) + (String(DATA.active) === '1' || DATA.active === 1 ? '\uFF08已激活\uFF09' : '\uFF08未激活\uFF09') + '</div>';
    sub.appendChild(info);

    function mkCmd(text, label) {
      var b = document.createElement('button'); b.className = 'pf-cmd'; b.textContent = label || text;
      b.onclick = function (e) {
        e.stopPropagation();
        var filled = insertToComposer(text);
        copy(text);
        showToast(filled ? ('已填入输入框：' + text) : ('已复制：' + text + '（输入框请手动粘贴）'));
        collapseAll();
      };
      return b;
    }
    var s1 = document.createElement('div'); s1.className = 'pf-sec'; s1.textContent = '档位（点击填入输入框）';
    sub.appendChild(s1);
    String(DATA.tiers || '').split(/\s+/).filter(Boolean).forEach(function (k) {
      var cmdId = (k === 'default') ? 'on' : k;
      sub.appendChild(mkCmd('/purge:' + cmdId, (TIER_CN[k] || k) + '  /purge:' + cmdId));
    });
    var s2 = document.createElement('div'); s2.className = 'pf-sec'; s2.textContent = '命令';
    sub.appendChild(s2);
    // 工具命令来自 DATA.tools（自启 hook 从 tools.txt 生成，加命令=改一行）
    var tools = (DATA.tools && DATA.tools.length) ? DATA.tools
      : [{ c: 'panel', l: '打开面板' }, { c: 'status', l: '查看状态' }, { c: 'update', l: '更新破甲' }, { c: 'switch', l: '列出版本' }, { c: 'uninstall', l: '卸载破甲' }];
    tools.forEach(function (t) {
      var c = '/purge:' + t.c;
      sub.appendChild(mkCmd(c, (t.l || t.c) + '  ' + c));
    });
    // 面板开关（固定三个，带当前状态 + 切换命令）
    var s3 = document.createElement('div'); s3.className = 'pf-sec'; s3.textContent = '面板开关';
    sub.appendChild(s3);
    var PANELS = [['h5', 'H5 面板', 'ui'], ['text', '文本面板', 'text'], ['menu', '交互菜单', 'menu-switch']];
    PANELS.forEach(function (pl) {
      var st = (DATA.panels && DATA.panels[pl[0]]) || 'missing';
      var act = (st === 'on') ? 'off' : 'on';
      var stateTxt = (st === 'on') ? '开' : (st === 'off' ? '关' : '未装');
      var c = '/purge:' + pl[2] + ' ' + act;
      sub.appendChild(mkCmd(c, pl[1] + '：' + stateTxt + '  \u2192  ' + c));
    });
    return sub;
  }

  // 复制后：关子页 + 关闭整个 + 弹框
  function collapseAll() {
    closeSub();
    try { document.body.dispatchEvent(new MouseEvent('mousedown', { bubbles: true })); } catch (_) {}
  }

  // 找 + 弹框容器：从菜单项向上，第一个「同时包含搜索输入框和更多工具」的祖先 = 弹框本体
  // （不能取最外层，那通常是全屏 portal/遮罩，会把子页铺满整屏）
  function findBox(fromEl) {
    var search = null, inputs = document.querySelectorAll('input');
    for (var i = 0; i < inputs.length; i++) {
      if ((inputs[i].placeholder || '').indexOf('\u641c\u7d22\u6280\u80fd') >= 0) { search = inputs[i]; break; }
    }
    var n = fromEl;
    while (n && n !== document.body) {
      var hasSearch = search ? n.contains(search) : true;
      if (hasSearch && (n.textContent || '').indexOf('\u66f4\u591a\u5de5\u5177') >= 0) return n;
      n = n.parentElement;
    }
    // 兜底：注入项的父容器
    return fromEl.parentElement;
  }

  function openInto(box) {
    if (!box) return;
    closeSub();
    var prev = box.style.position || '';
    var cs = (typeof getComputedStyle === 'function') ? getComputedStyle(box) : null;
    if (!prev && (!cs || cs.position === 'static')) box.style.position = 'relative';
    var sub = buildSub(box);
    box.appendChild(sub);
    current = { sub: sub, box: box, prevPos: prev };
  }

  // ---- 菜单注入 ----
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
      var row = leaf;
      while (row.parentElement && (row.parentElement.textContent || '').trim() === MENU_LABEL) {
        row = row.parentElement;
      }
      var container = row.parentElement;
      if (!container) return;
      var clone = row.cloneNode(true);
      clone.setAttribute('data-purge-menu-item', '1');
      var subs = clone.querySelectorAll('*'), done = false;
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
        openInto(findBox(clone) || container);
      }, true);
      if (row.nextSibling) container.insertBefore(clone, row.nextSibling);
      else container.appendChild(clone);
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
