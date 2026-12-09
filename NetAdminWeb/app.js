let selectedIp = null;

function $(id) { return document.getElementById(id); }
function toast(msg) {
  const t = $('toast'); t.textContent = msg; t.classList.add('show');
  setTimeout(() => t.classList.remove('show'), 2800);
}
function setStatus(s) { $('status').textContent = s; }
function setResult(s) { $('result').textContent = s; }

function renderCommands() {
  const box = $('commands'); box.innerHTML = '';
  COMMANDS.forEach(c => {
    const el = document.createElement('div');
    el.className = 'cmdcard';
    el.innerHTML = '<div class="t"></div><div class="d"></div><div class="c"></div>';
    el.querySelector('.t').textContent = c.name;
    el.querySelector('.d').textContent = c.desc;
    el.querySelector('.c').textContent = c.cmd;
    el.addEventListener('click', () => { $('command').value = c.cmd; setStatus('Команда: ' + c.name); });
    box.appendChild(el);
  });
}

function renderPcs() {
  const list = $('list'); list.innerHTML = '';
  $('pcCount').textContent = '(' + IPS.length + ')';
  IPS.forEach(ip => {
    const row = document.createElement('div');
    row.className = 'row'; row.dataset.ip = ip;
    row.innerHTML = '<div class="box"></div><div class="info"><div class="name"></div><div class="ip"></div></div>';
    row.querySelector('.name').textContent = nameOf(ip);
    row.querySelector('.ip').textContent = ip;
    list.appendChild(row);
    row.addEventListener('click', () => {
      if (selectedIp === ip) { selectedIp = null; }
      else if (selectedIp) { toast('Можно выбрать только 1 компьютер'); return; }
      else { selectedIp = ip; }
      document.querySelectorAll('.row').forEach(r => r.classList.toggle('sel', r.dataset.ip === selectedIp));
      setStatus(selectedIp ? 'Выбран: ' + nameOf(selectedIp) + ' (' + selectedIp + ')' : 'Выберите один компьютер');
    });
  });
}

function chatId() {
  const tg = window.Telegram && window.Telegram.WebApp;
  if (tg && tg.initDataUnsafe && tg.initDataUnsafe.user) return tg.initDataUnsafe.user.id;
  const v = $('chatId').value.trim();
  if (v) return v;
  const ids = SETTINGS.AllowedChatIds || [];
  return ids.length ? ids[0] : null;
}

function addHistory(text) {
  const el = $('history');
  if (el.textContent === 'Пусто.') el.textContent = '';
  const line = '[' + new Date().toLocaleTimeString() + '] ' + text + '\n';
  el.textContent = line + el.textContent;
  try { localStorage.setItem('netadmin-history', el.textContent); } catch (e) {}
}

async function execute() {
  if (!selectedIp) { toast('Сначала выберите компьютер'); return; }
  const cmd = $('command').value.trim();
  if (!cmd) { toast('Введите команду'); return; }
  const token = SETTINGS.BotToken;
  if (!token) { setResult('Нет токена бота. Проверьте settings.json или ?t='); return; }
  const chat = chatId();
  if (!chat) { setResult('Нет chat_id. Впишите его в поле.'); return; }
  const text = 'CKEXEC|' + selectedIp + '|' + cmd;
  try {
    const res = await fetch('https://api.telegram.org/bot' + token + '/sendMessage', {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({ chat_id: String(chat), text: text })
    });
    if (!res.ok) throw new Error('HTTP ' + res.status);
    setResult('Отправлено на ' + nameOf(selectedIp) + '\n' + cmd + '\n\nОтвет придёт в чат с ботом.');
    addHistory(nameOf(selectedIp) + ' :: ' + cmd);
  } catch (e) { setResult('Ошибка: ' + e.message); }
}

document.addEventListener('DOMContentLoaded', async () => {
  renderCommands();
  renderPcs();
  await loadSettings();
  const q = new URLSearchParams(location.search);
  if (q.get('chat')) $('chatId').value = q.get('chat');
  try {
    const saved = localStorage.getItem('netadmin-history');
    if (saved) $('history').textContent = saved;
  } catch (e) {}
  $('run').addEventListener('click', execute);
  $('clearHistory').addEventListener('click', () => {
    $('history').textContent = 'Пусто.';
    try { localStorage.removeItem('netadmin-history'); } catch (e) {}
  });
  const tg = window.Telegram && window.Telegram.WebApp;
  if (tg) { try { tg.ready(); tg.expand(); } catch (e) {} }
  setStatus('Выберите один компьютер и команду');
});
