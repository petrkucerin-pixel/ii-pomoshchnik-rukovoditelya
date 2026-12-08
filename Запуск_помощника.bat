@echo off
rem ИИ-помощник руководителя: запуск на этом компьютере.
rem   Запуск_помощника.bat        - тихий режим: кабинет и данные стенда, почта сама не опрашивается
rem   Запуск_помощника.bat live   - как на стенде: опрос почты каждые 20 с и фоновая подготовка решений
rem Адрес: http://localhost:8800/   Остановка: закрыть это окно или Ctrl+C.
rem Файл сохранён в кодировке CP866 (русская консоль Windows). Не пересохранять в UTF-8.
setlocal
cd /d "%~dp0"
title ИИ-помощник руководителя - http://localhost:8800/

set "PORT=8800"
set "URL=http://localhost:%PORT%/"

netstat -ano | findstr /r /c:":%PORT% .*LISTENING" >nul
if not errorlevel 1 (
  echo Помощник уже запущен. Открываю %URL%
  start "" "%URL%"
  goto :eof
)

rem Окружение Python: создаём, если его нет или оно сломано (например, папку перенесли)
".venv\Scripts\python.exe" -c "import fastapi, uvicorn" >nul 2>&1
if errorlevel 1 (
  echo Готовлю окружение Python 3.12, это несколько минут...
  if exist ".venv" rmdir /s /q ".venv"
  py -3.12 -m venv .venv 2>nul || python -m venv .venv
  if errorlevel 1 (
    echo Не нашёл Python 3.12. Установите его с python.org и запустите файл ещё раз.
    pause
    goto :eof
  )
  ".venv\Scripts\python.exe" -m pip install --upgrade pip >nul
  ".venv\Scripts\python.exe" -m pip install -r requirements.txt
  if errorlevel 1 (
    echo Зависимости не установились, см. сообщения выше.
    pause
    goto :eof
  )
)

if not exist ".env" (
  copy ".env.example" ".env" >nul
  echo Создан .env из образца. Впишите в него ключ модели LLM_API_KEY или DEEPSEEK_API_KEY.
)

rem Ссылки в сообщениях ведут на этот компьютер, а не на старый стенд
set "STAND_URL=%URL%"

if /i "%~1"=="live" (
  echo Режим LIVE: помощник сам читает почту и готовит решения.
  set "MAIL_POLL_SECONDS=20"
  set "PREPARE_DECISIONS=1"
) else (
  echo Тихий режим: почта и подготовка решений только по кнопке в кабинете.
  set "MAIL_POLL_SECONDS=0"
  set "PREPARE_DECISIONS=0"
)

echo Открываю %URL% через несколько секунд...
start "" /min cmd /c "timeout /t 5 /nobreak >nul & start "" "%URL%""

".venv\Scripts\python.exe" -m pomoshnik.server
echo.
echo Помощник остановлен.
pause
