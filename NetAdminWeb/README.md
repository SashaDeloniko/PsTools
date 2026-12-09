# NetAdmin Web — GitHub Pages + Telegram

Отдельный проект для хостинга Web App на **GitHub Pages**. Локально нужен только бот, который принимает команды из Web App и выполняет их на ПК.

## Структура

```
NetAdminWeb\
├── index.html      Web App (главная страница)
├── styles.css      оформление
├── data.js         список ПК и каталог команд
├── config.js       загрузка settings.json
├── app.js          логика: выбор ПК, команды, отправка
├── settings.json   токен бота, chat_id, путь к RemoteAdminToolkit
├── bot.ps1         локальный бот-исполнитель
├── Start-Bot.bat   запуск бота
├── Stop-Bot.bat    остановка бота
└── README.md
```

## Запуск

### 1. Lokalno (только бот)

Запустите `Start-Bot.bat`. Бот висит в long polling и ждёт сообщений вида `CKEXEC|<IP>|<команда>`.

### 2. GitHub Pages

1. Создайте репозиторий, загрузите **все файлы проекта** в корень.
2. Settings → Pages → Source: `main / root` → Save.
3. Адрес вида `https://<логин>.github.io/<репозиторий>/`.
4. В @BotFather: `/myapps` → ваше приложение → **Edit Web App → Web App URL** → вставьте адрес → **Menu Button → ON**.

## Как это работает

1. В Web App выбираете **один** ПК (вторая галочка → ошибка) и команду из каталога или свою.
2. Web App отправляет через Bot API сообщение `CKEXEC|IP|команда`.
3. Локальный `bot.ps1` получает его и вызывает `RemoteAdminToolkit\scripts\run-command.ps1`.
4. Ответ команды приходит в чат с ботом.

## Токен и chat_id

Они сохранены в `settings.json`:

```json
{
  "BotToken": "9066917705:AAEkkLLsdZd4LHMrzCLVURQdZ3caoVgbfN8",
  "AllowedChatIds": ["7525715855", "752571585", "-7525715855"]
}
```

⚠️ Если репозиторий публичный — токен виден всем. Держите репозиторий приватным или передавайте токен параметром `?t=` и убирайте его из `settings.json`.

## Список ПК и команд

Редактируются в `data.js`: массив `IPS`, словарь `NAME_MAP`, каталог `COMMANDS`. После изменений — commit/push.
