// Загружаем токен и chat_id из settings.json (тот же-origin на GitHub Pages).
let SETTINGS = { BotToken: "", AllowedChatIds: [], ToolkitRoot: "" };
async function loadSettings() {
  try {
    const res = await fetch('settings.json', { cache: 'no-store' });
    if (!res.ok) throw new Error('HTTP ' + res.status);
    SETTINGS = await res.json();
  } catch (e) {
    // Fallback: токен можно передать в URL ?t=...
    const q = new URLSearchParams(location.search);
    SETTINGS.BotToken = q.get('t') || '';
    SETTINGS.AllowedChatIds = q.get('chat') ? [q.get('chat')] : [];
  }
  return SETTINGS;
}
