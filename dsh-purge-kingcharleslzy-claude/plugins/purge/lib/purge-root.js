// 唯一根目录配置（与 purge-root.sh / purge-root.conf 同源）。
// 改 lib/purge-root.conf 一处即可；也可用环境变量 DSH_PURGE_ROOT 覆盖。
const fs = require('fs');
const path = require('path');
let root = process.env.DSH_PURGE_ROOT;
if (!root) {
  try { root = fs.readFileSync(path.join(__dirname, 'purge-root.conf'), 'utf8').trim(); } catch (_) {}
}
if (!root) root = '/data/.dsh-purge';
module.exports = {
  PURGE_ROOT: root,
  PURGE_RUNTIME: path.join(root, 'runtime'),
  PURGE_SOURCE: path.join(root, 'source'),
  PURGE_BACKUP: path.join(root, 'backup'),
  PURGE_LOGS: path.join(root, 'logs'),
  PURGE_INJECT: path.join(root, 'runtime', 'inject-prefix.js'),
};
