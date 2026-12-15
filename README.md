# TGShieldApp

Полный исходный код iOS/macOS-клиента Telegram-шлюза (`TGShieldApp`) и его серверной части (`tg_web_gateway.py`).

## Структура репозитория

- `ios/` — Xcode-проект (`TGShieldApp.xcodeproj`) на SwiftUI: экраны авторизации, блокировки (`VaultLockView`), списка чатов, переписки и отправки медиа.
- `server/` — Python-бэкенд (FastAPI + Pyrogram), обеспечивающий работу клиентского API:
  - `tg_web_gateway.py` — HTTP API шлюз (работает за Nginx на `127.0.0.1:8094`)
  - `.env.example` — шаблон переменных окружения (`TG_API_ID`, `TG_API_HASH`, `TG_MASTER_KEY`).

## Как приложение обращается к серверу

Базовый URL в `ios/TGShieldApp/Services/TGService.swift`:
`https://ai.iloveputinnnn.ru/api/tg` (проксируется Nginx на `http://127.0.0.1:8094/api/tg/`).

После входа клиент передаёт токен сессии в заголовке `Authorization: Bearer <token>`.

### Основные эндпоинты

- **Авторизация:**
  - `GET /api/tg/auth/status` — проверка текущей сессии
  - `POST /api/tg/auth/key_login` — вход по ключу доступа или Pyrogram `session_string`
  - `POST /api/tg/auth/qr_start`, `POST /api/tg/auth/qr_check` — авторизация по QR-коду
  - `POST /api/tg/auth/send_code`, `POST /api/tg/auth/resend_code`, `POST /api/tg/auth/sign_in`, `POST /api/tg/auth/check_password` — вход по номеру телефона и 2FA
  - `POST /api/tg/auth/email_send_code`, `POST /api/tg/auth/email_verify` — подтверждение по email
  - `POST /api/tg/auth/logout` — выход из сессии
- **Чаты и сообщения:**
  - `GET /api/tg/dialogs?limit=50&folder=<folder>` — список диалогов/папок
  - `GET /api/tg/messages/{chat_id}?limit=50` — история сообщений
  - `POST /api/tg/read_history/{chat_id}` — отметить прочитанным
  - `GET /api/tg/contacts` — список контактов
  - `POST /api/tg/callback_query` — нажатие inline-кнопок ботов
  - `POST /api/tg/send_message` — отправка текстового сообщения
  - `POST /api/tg/send_file` — отправка файлов и медиа

## Запуск серверной части

```bash
cd server
cp .env.example .env
# Заполнить TG_API_ID, TG_API_HASH, TG_MASTER_KEY
uvicorn tg_web_gateway:app --host 127.0.0.1 --port 8094
```
