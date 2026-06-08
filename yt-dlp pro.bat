@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

:: ===================== ПУТИ =====================
set "BASE=%~dp0"

set "YTDLP=%BASE%yt-dlp.exe"
set "FFMPEG=%BASE%FFmpeg\bin"

set "VIDEO_DIR=%BASE%video"
set "AUDIO_DIR=%BASE%audio"

set "TEMP_DIR=%BASE%Temp"
set "ARCHIVE_DIR=%BASE%Archive"
set "LOGFILE=%BASE%log.txt"

set "PLAYLIST_FILE=%TEMP_DIR%\temp file with links.txt"
set "META_FILE=%TEMP_DIR%\meta.txt"
set "URL_CHECK_FILE=%TEMP_DIR%\check.txt"

if not exist "%VIDEO_DIR%" mkdir "%VIDEO_DIR%"
if not exist "%AUDIO_DIR%" mkdir "%AUDIO_DIR%"
if not exist "%TEMP_DIR%" mkdir "%TEMP_DIR%"
if not exist "%ARCHIVE_DIR%" mkdir "%ARCHIVE_DIR%"

for /f %%A in ('copy /Z "%~f0" nul') do set "CR=%%A"

:: ===================== ЛОГ СЧЁТЧИК =====================
set /a COUNT=0
if exist "%LOGFILE%" (
    for /f %%A in ('type "%LOGFILE%" ^| find /c /v ""') do set /a COUNT=%%A
)

:START_MENU
echo.
echo =========================
echo    YT-DLP PRO
echo =========================
echo.
echo Введите ссылку (YouTube или другой сайт).
echo Введите "U" для обновления yt-dlp.
echo Введите "9" для ОЧИСТКИ ВСЕХ АРХИВОВ.
echo Введите "0" для выхода.
echo.
set /p raw_input=Ввод: 

set "input_url=!raw_input:"=!"

if "!input_url!"=="0" goto EXIT_APP

if "!input_url!"=="9" (
    echo.
    echo Очистка папки архивов...
    if exist "%ARCHIVE_DIR%\*.txt" del /q "%ARCHIVE_DIR%\*.txt"
    echo Все архивы успешно удалены!
    pause
    cls
    goto START_MENU
)

if /i "!input_url!"=="U" (
    echo.
    echo Запуск обновления yt-dlp...
    "%YTDLP%" -U
    echo.
    pause
    cls
    goto START_MENU
)

if exist "%TEMP_DIR%" rd /s /q "%TEMP_DIR%"
mkdir "%TEMP_DIR%"

:: ===================== АНАЛИЗ ССЫЛКИ =====================
echo.
echo Анализ ссылки...

set "IS_YOUTUBE=0"
set "IS_PLAYLIST=0"
set "PL_TITLE="

> "%URL_CHECK_FILE%" echo(!input_url!

findstr /i "youtube.com youtu.be" "%URL_CHECK_FILE%" >nul
if not errorlevel 1 set "IS_YOUTUBE=1"

if "!IS_YOUTUBE!"=="1" (
    findstr /i /c:"watch?v=" /c:"youtu.be/" /c:"shorts/" "%URL_CHECK_FILE%" >nul
    if not errorlevel 1 (
        echo Обнаружено одиночное видео YouTube.
        set "IS_PLAYLIST=0"
    ) else (
        findstr /i /c:"list=" /c:"/c/" /c:"/channel/" /c:"/user/" /c:"@" /c:"/playlist" "%URL_CHECK_FILE%" >nul
        if not errorlevel 1 (
            echo Обнаружен YouTube Плейлист или Канал. Получение названия...
            set "IS_PLAYLIST=1"
            
            set "PL_TITLE="
            "%YTDLP%" --print "playlist_title" --playlist-end 1 --no-warnings "!input_url!" > "%META_FILE%" 2>nul
            
            if exist "%META_FILE%" (
                for /f "usebackq delims=" %%A in ("%META_FILE%") do set "PL_TITLE=%%A"
                del "%META_FILE%"
            )
            
            set "PL_TITLE=!PL_TITLE:%%CR%=!"
            set "PL_TITLE=!PL_TITLE:!CR!=!"
            
            if "!PL_TITLE!"=="" set "PL_TITLE=Playlist"
            if "!PL_TITLE!"=="NA" set "PL_TITLE=Playlist"
            echo Название: !PL_TITLE!
        ) else (
            echo Обнаружена обычная ссылка YouTube.
            set "IS_PLAYLIST=0"
        )
    )
) else (
    echo Обнаружена ссылка стороннего сайта.
)

:: ===================== ВЫБОР ФОРМАТА =====================
echo.
echo Что будем скачивать? (0 - Выход)
echo 1 - Видео
echo 2 - Аудио
echo.
set /p mode=Выбор: 

if "!mode!"=="0" goto EXIT_APP

if not "!mode!"=="1" if not "!mode!"=="2" (
    echo Неверный выбор!
    pause
    exit
)

:: ===================== НАСТРОЙКА ПАПОК =====================
set "TARGET_VIDEO_DIR=%VIDEO_DIR%"
set "TARGET_AUDIO_DIR=%AUDIO_DIR%"

if "!IS_PLAYLIST!"=="1" (
    call :SANITIZE_TITLE
    set "TARGET_VIDEO_DIR=%VIDEO_DIR%\!PL_TITLE!"
    set "TARGET_AUDIO_DIR=%AUDIO_DIR%\!PL_TITLE!"
)

if "!mode!"=="1" if not exist "!TARGET_VIDEO_DIR!" mkdir "!TARGET_VIDEO_DIR!"
if "!mode!"=="2" if not exist "!TARGET_AUDIO_DIR!" mkdir "!TARGET_AUDIO_DIR!"

if "!IS_PLAYLIST!"=="1" (
    echo Сбор ссылок плейлиста... Это может занять время.
    "%YTDLP%" --flat-playlist --print "webpage_url" "!input_url!" > "%PLAYLIST_FILE%"
) else (
    echo !input_url! > "%PLAYLIST_FILE%"
)

:: ===================== НАСТРОЙКА КАЧЕСТВА И ТЕГОВ АРХИВА =====================
if "!mode!"=="1" goto MENU_VIDEO
if "!mode!"=="2" goto MENU_AUDIO

:MENU_VIDEO
echo.
echo === ВИДЕО === (0 - Выход)
echo 1 - оригинал
echo 2 - выбор качества
echo 3 - 1080p MP4 (стандарт)
echo.
set /p vmode=Выбор: 

if "!vmode!"=="0" goto EXIT_APP
if "!vmode!"=="1" (
    set "QUALITY_TAG=original"
    goto START_DOWNLOAD
)
if "!vmode!"=="3" (
    set "QUALITY_TAG=1080p_mp4"
    goto START_DOWNLOAD
)
if "!vmode!"=="2" goto VIDEO_QUALITY

echo Неверный выбор!
goto MENU_VIDEO

:VIDEO_QUALITY
echo.
echo Разрешение: (0 - Выход)
echo 1 - 144p
echo 2 - 240p
echo 3 - 480p
echo 4 - 720p
echo 5 - 1080p
echo 6 - 1440p
echo 7 - 2160p
echo.
set /p res=Выбор: 

if "!res!"=="0" goto EXIT_APP

if "!res!"=="1" (set "FILTER=bestvideo[height<=144]+bestaudio/best[height<=144]/best" & set "QUALITY_TAG=144p")
if "!res!"=="2" (set "FILTER=bestvideo[height<=240]+bestaudio/best[height<=240]/best" & set "QUALITY_TAG=240p")
if "!res!"=="3" (set "FILTER=bestvideo[height<=480]+bestaudio/best[height<=480]/best" & set "QUALITY_TAG=480p")
if "!res!"=="4" (set "FILTER=bestvideo[height<=720]+bestaudio/best[height<=720]/best" & set "QUALITY_TAG=720p")
if "!res!"=="5" (set "FILTER=bestvideo[height<=1080]+bestaudio/best[height<=1080]/best" & set "QUALITY_TAG=1080p")
if "!res!"=="6" (set "FILTER=bestvideo[height<=1440]+bestaudio/best[height<=1440]/best" & set "QUALITY_TAG=1440p")
if "!res!"=="7" (set "FILTER=bestvideo[height<=2160]+bestaudio/best[height<=2160]/best" & set "QUALITY_TAG=2160p")

goto START_DOWNLOAD
:MENU_AUDIO
echo.
echo === АУДИО === (0 - Выход)
echo 1 - оригинал
echo 2 - форматы
echo 3 - M4A 320kbps
echo.
set /p amode=Выбор: 

if "!amode!"=="0" goto EXIT_APP
if "!amode!"=="1" (
    set "QUALITY_TAG=original"
    goto START_DOWNLOAD
)
if "!amode!"=="3" (
    set "QUALITY_TAG=m4a_320kbps"
    goto START_DOWNLOAD
)
if "!amode!"=="2" goto AUDIO_QUALITY

echo Неверный выбор!
goto MENU_AUDIO

:AUDIO_QUALITY
echo.
echo Формат: (0 - Выход)
echo 1 - WAV
echo 2 - MP3
echo 3 - FLAC
echo 4 - M4A
echo 5 - OPUS
echo.
set /p af=Выбор: 

if "!af!"=="0" goto EXIT_APP

if "!af!"=="1" (set "AUDIO_FORMAT=wav" & set "QUALITY_TAG=wav")
if "!af!"=="2" (set "AUDIO_FORMAT=mp3" & set "QUALITY_TAG=mp3")
if "!af!"=="3" (set "AUDIO_FORMAT=flac" & set "QUALITY_TAG=flac")
if "!af!"=="4" (set "AUDIO_FORMAT=m4a" & set "QUALITY_TAG=m4a")
if "!af!"=="5" (set "AUDIO_FORMAT=opus" & set "QUALITY_TAG=opus")

goto START_DOWNLOAD

:: ===================== ЦИКЛ СКАЧИВАНИЯ =====================
:START_DOWNLOAD
:: Формируем финальное имя архива в зависимости от выбранного качества
if "!IS_YOUTUBE!"=="1" (
    if "!mode!"=="1" set "CURRENT_ARCHIVE=%ARCHIVE_DIR%\video_!QUALITY_TAG!.txt"
    if "!mode!"=="2" set "CURRENT_ARCHIVE=%ARCHIVE_DIR%\audio_!QUALITY_TAG!.txt"
) else (
    set "CURRENT_ARCHIVE=%ARCHIVE_DIR%\archive_generic.txt"
)

echo.
echo =======================================
echo НАЧАЛО ЗАГРУЗКИ
echo Использование архива: !CURRENT_ARCHIVE!
echo =======================================

for /f "usebackq delims=" %%U in ("%PLAYLIST_FILE%") do (
    call :DOWNLOAD_ITEM "%%U"
)

:: ===================== ЗАВЕРШЕНИЕ =====================
echo.
echo =====================
echo ВСЕ ЗАДАЧИ ЗАВЕРШЕНЫ
echo =====================
if exist "%TEMP_DIR%" rd /s /q "%TEMP_DIR%"
pause
exit

:: ===================== ВЫХОД ИЗ УТИЛИТЫ =====================
:EXIT_APP
if exist "%TEMP_DIR%" rd /s /q "%TEMP_DIR%"
exit

:: ===================== ФУНКЦИИ =====================
:DOWNLOAD_ITEM
set "url=%~1"
set "STATUS=successfully"

echo.
echo ---------------------------------------
echo Обработка: %url%
echo ---------------------------------------

:: СКАЧИВАНИЕ ВИДЕО ИЛИ АУДИО
if "!mode!"=="1" (
    if "!vmode!"=="1" (
        "%YTDLP%" --no-playlist -i --download-archive "!CURRENT_ARCHIVE!" --ffmpeg-location "%FFMPEG%" -f "bestvideo+bestaudio/best" -P "!TARGET_VIDEO_DIR!" -o "%%(title)s.%%(ext)s" "%url%"
    )
    if "!vmode!"=="3" (
        "%YTDLP%" --no-playlist -i --download-archive "!CURRENT_ARCHIVE!" --ffmpeg-location "%FFMPEG%" -f "bestvideo[height<=1080]+bestaudio/best[height<=1080]/best" --merge-output-format mp4 --embed-thumbnail --embed-metadata --parse-metadata "uploader:%%(artist)s" -P "!TARGET_VIDEO_DIR!" -o "%%(title)s.%%(ext)s" "%url%"
    )
    if "!vmode!"=="2" (
        "%YTDLP%" --no-playlist -i --download-archive "!CURRENT_ARCHIVE!" --ffmpeg-location "%FFMPEG%" -f "!FILTER!" -P "!TARGET_VIDEO_DIR!" -o "%%(title)s.%%(ext)s" "%url%"
    )
)

if "!mode!"=="2" (
    if "!amode!"=="1" (
        "%YTDLP%" --no-playlist -i --download-archive "!CURRENT_ARCHIVE!" --ffmpeg-location "%FFMPEG%" -x --embed-thumbnail --embed-metadata --parse-metadata "uploader:%%(artist)s" -P "!TARGET_AUDIO_DIR!" -o "%%(title)s.%%(ext)s" "%url%"
    )
    if "!amode!"=="3" (
        "%YTDLP%" --no-playlist -i --download-archive "!CURRENT_ARCHIVE!" --ffmpeg-location "%FFMPEG%" -x --audio-format m4a --embed-thumbnail --embed-metadata --parse-metadata "uploader:%%(artist)s" --postprocessor-args "ffmpeg:-b:a 320k" -P "!TARGET_AUDIO_DIR!" -o "%%(title)s.%%(ext)s" "%url%"
    )
    if "!amode!"=="2" (
        "%YTDLP%" --no-playlist -i --download-archive "!CURRENT_ARCHIVE!" --ffmpeg-location "%FFMPEG%" -x --audio-format !AUDIO_FORMAT! --embed-thumbnail --embed-metadata --parse-metadata "uploader:%%(artist)s" -P "!TARGET_AUDIO_DIR!" -o "%%(title)s.%%(ext)s" "%url%"
    )
)

if errorlevel 1 set "STATUS=not successfully"

:: --- БЫСТРОЕ ЛОГИРОВАНИЕ ---
set "SITE=unknown"
set "SIZE=unknown"
set "TITLE=unknown"

"%YTDLP%" --print "%%(extractor)s" --print "%%(filesize,filesize_approx)s" --print "%%(title)s" --no-warnings --no-playlist "%url%" > "%META_FILE%" 2>nul

set "LINE=1"
for /f "usebackq delims=" %%A in ("%META_FILE%") do (
    if "!LINE!"=="1" set "SITE=%%A"
    if "!LINE!"=="2" set "SIZE=%%A"
    if "!LINE!"=="3" set "TITLE=%%A"
    set /a LINE+=1
)

if exist "%META_FILE%" del "%META_FILE%"

if "!SITE!"=="" set "SITE=unknown"
if "!SIZE!"=="" set "SIZE=unknown"
if "!SIZE!"=="NA" set "SIZE=unknown"
if "!TITLE!"=="" set "TITLE=unknown"

set /a COUNT+=1
set "TIME=!date! !time!"
echo !COUNT! ^| %url% ^| !mode! ^| !SITE! ^| !SIZE! ^| !TITLE! ^| !TIME! ^| !STATUS!>> "%LOGFILE%"

goto :eof

:SANITIZE_TITLE
set "PL_TITLE=!PL_TITLE::=-!"
set "PL_TITLE=!PL_TITLE:?=-!"
set "PL_TITLE=!PL_TITLE:/=-!"
set "PL_TITLE=!PL_TITLE:\=-!"
set "PL_TITLE=!PL_TITLE:"='!"
set "PL_TITLE=!PL_TITLE:<=_!"
set "PL_TITLE=!PL_TITLE:>=_!"
set "PL_TITLE=!PL_TITLE:|=_!"
set "PL_TITLE=!PL_TITLE:*=_!"

:TRIM_LOOP
if "!PL_TITLE:~-1!"==" " set "PL_TITLE=!PL_TITLE:~0,-1!" & goto TRIM_LOOP
if "!PL_TITLE:~-1!"=="." set "PL_TITLE=!PL_TITLE:~0,-1!" & goto TRIM_LOOP

if "!PL_TITLE!"=="" set "PL_TITLE=Playlist"
goto :eof