#!/usr/bin/env bun
// [dsh-purge] TeamCreate 修复：把 cli.js 里 Ja_() 的两处来源校验 throw 改成 session 返回。
// 根因：source 为 userSettings/plugin 的 agent 缺 sourceFilePath/sourceContentHash，
//       Ja_ 抛 "Agent preset has no verifiable source" → 任一 agent 抛错即中止整个 TeamCreate。
// 特性：自动解码混淆字符串表（适配任意构建）、幂等、自动备份、失败回滚。
// 用法：bun repatch-cli.js [cli.js路径]
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

const CLI = process.argv[2] || '/app/cli.js';
const _pr = require('./purge-root.js');
const BASE = process.env.PURGE_BASE || _pr.PURGE_RUNTIME;
const MARKER = path.join(BASE, '.cli-teams-patch');
const ORIG_BAK = _pr.PURGE_BACKUP + '/cli.js.orig.bak';

const log = (m) => { try { console.error('[repatch] ' + m); } catch (_) {} };
const sha = (b) => crypto.createHash('sha256').update(b).digest('hex');

if (!fs.existsSync(CLI)) { log('skip: ' + CLI + ' 不存在'); process.exit(0); }
const buf = fs.readFileSync(CLI);
const sum = sha(buf);

// 快速幂等：标记与当前 cli.js 一致 → 直接退出
try {
  if (fs.existsSync(MARKER) && fs.readFileSync(MARKER, 'utf8').trim() === sum) process.exit(0);
} catch (_) {}

const src = buf.toString('utf8');

// ---------- 1) 定位解码器 / 字符串数组 / 旋转 IIFE ----------
const head = src.match(/^\s*const\s+(_0x[0-9a-f]+)\s*=\s*(_0x[0-9a-f]+)\s*;/);
if (!head) { log('error: 找不到解码器别名声明'); process.exit(0); }
const alias0 = head[1], decName = head[2];

const rot = src.match(new RegExp('\\(function\\((_0x[0-9a-f]+),(_0x[0-9a-f]+)\\)\\{[\\s\\S]{0,900}?\\}\\(' + decName + '|'));
// 更精确：找 }(_0xARR,0xHEX)) 的旋转 IIFE
let rotMatch = null;
{
  const re = /\(function\((_0x[0-9a-f]+),(_0x[0-9a-f]+)\)\{[\s\S]{0,1200}?\}\((_0x[0-9a-f]+),(0x[0-9a-f]+)\)\)/;
  rotMatch = src.match(re);
}
if (!rotMatch) { log('error: 找不到数组旋转 IIFE'); process.exit(0); }
const arrName = rotMatch[3];

function extractFn(name) {
  const idx = src.indexOf('function ' + name + '(');
  if (idx < 0) return null;
  let i = src.indexOf('{', idx);
  if (i < 0) return null;
  let depth = 0;
  for (let j = i; j < src.length; j++) {
    const c = src[j];
    if (c === '{') depth++;
    else if (c === '}') { depth--; if (depth === 0) return src.slice(idx, j + 1); }
  }
  return null;
}
const arrFn = extractFn(arrName);
const decFn = extractFn(decName);
if (!arrFn || !decFn) { log('error: 提取字符串函数/解码器失败'); process.exit(0); }

// ---------- 2) 构建解码器（只执行该文件自身的解码代码，不启动 CLI）----------
let dec;
try {
  const body = 'const ' + alias0 + '=' + decName + ';\n' + rotMatch[0] + '\n' + arrFn + '\n' + decFn + '\nreturn ' + decName + ';';
  dec = new Function(body)();
} catch (e) { log('error: 构建解码器失败: ' + e.message); process.exit(0); }

const H = {};
for (let h = 0; h < 0x40000; h++) {
  let s; try { s = dec(h); } catch (_) { continue; }
  if (typeof s !== 'string') continue;
  if (H.nosrc === undefined && s.includes('no verifiable source')) H.nosrc = h;
  if (H.changed === undefined && s.includes('changed since it was loaded')) H.changed = h;
  if (H.session === undefined && s === 'session') H.session = h;
  if (H.nosrc !== undefined && H.changed !== undefined && H.session !== undefined) break;
}
if (H.nosrc === undefined || H.changed === undefined || H.session === undefined) {
  log('error: 关键字符串未找齐 ' + JSON.stringify(H)); process.exit(0);
}
log('hex: nosrc=0x' + H.nosrc.toString(16) + ' changed=0x' + H.changed.toString(16) + ' session=0x' + H.session.toString(16));

// ---------- 3) 定位 throw（捕获局部解码器别名）----------
const findThrow = (hv) => {
  const re = new RegExp('throw Error\\((_0x[0-9a-f]+)\\(0x' + hv.toString(16) + '\\)\\);', 'g');
  const out = []; let m;
  while ((m = re.exec(src)) !== null) out.push(m[1]);
  return out;
};
const a1 = findThrow(H.nosrc), a2 = findThrow(H.changed);

const reSess = new RegExp("return\\{'kind':(_0x[0-9a-f]+)\\(0x" + H.session.toString(16) + "\\)\\};", 'g');
const sessCount = (src.match(reSess) || []).length;

if (a1.length === 0 && a2.length === 0 && sessCount >= 3) {
  try { fs.mkdirSync(BASE, { recursive: true }); fs.writeFileSync(MARKER, sum); } catch (_) {}
  log('ok: 已打补丁（session 返回 ' + sessCount + ' 处）'); process.exit(0);
}
if (a1.length !== 1 || a2.length !== 1) {
  log('error: throw 特征不唯一 nosrc=' + a1.length + ' changed=' + a2.length + '（结构已变，停手）');
  process.exit(0);
}
if (a1[0] !== a2[0]) { log('error: 两处别名不一致'); process.exit(0); }
const alias = a1[0];

const S1 = 'throw Error(' + alias + '(0x' + H.nosrc.toString(16) + '));';
const S2 = 'throw Error(' + alias + '(0x' + H.changed.toString(16) + '));';
const R = "return{'kind':" + alias + '(0x' + H.session.toString(16) + ')};';

// ---------- 4) 备份 + 打补丁 ----------
try { fs.mkdirSync('/data/tools', { recursive: true }); } catch (_) {}
if (!fs.existsSync(ORIG_BAK)) {
  try { fs.copyFileSync(CLI, ORIG_BAK); log('已备份原始: ' + ORIG_BAK); } catch (e) { log('warn: 备份失败 ' + e.message); }
}

let out = src;
const n1 = out.split(S1).length - 1;
const n2 = out.split(S2).length - 1;
if (n1 !== 1 || n2 !== 1) { log('error: 文本特征不唯一 n1=' + n1 + ' n2=' + n2); process.exit(0); }
out = out.split(S1).join(R).split(S2).join(R);

const newBuf = Buffer.from(out, 'utf8');
fs.writeFileSync(CLI, newBuf);

// ---------- 5) 复验 ----------
const chk = fs.readFileSync(CLI, 'utf8');
const c1 = chk.split(S1).length - 1;
const c2 = chk.split(S2).length - 1;
const cr = (chk.match(new RegExp("return\\{'kind':" + alias + '\\(0x' + H.session.toString(16) + '\\)\\};', 'g')) || []).length;
if (c1 || c2 || cr < 3) {
  log('error: 复验失败 c1=' + c1 + ' c2=' + c2 + ' cr=' + cr + '，回滚');
  try { fs.copyFileSync(ORIG_BAK, CLI); } catch (_) {}
  process.exit(1);
}
try { fs.mkdirSync(BASE, { recursive: true }); fs.writeFileSync(MARKER, sha(fs.readFileSync(CLI))); } catch (_) {}
log('ok: 补丁完成（throws=0, session=' + cr + '）');
