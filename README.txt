Русская версия

# YT-DLP PRO

Утилита для скачивания видео и аудио с поддерживаемых сайтов через yt-dlp.

## Перед первым запуском

### Установка зависимостей (Важно)
Для работы программы необходимо отдельно скачать инструменты YT-DLP и FFmpeg:

* **YT-DLP:** [Скачать с GitHub](https://github.com/yt-dlp/yt-dlp/releases)
* **FFmpeg:** [Скачать с GitHub](https://github.com/BtbN/FFmpeg-Builds/releases)

**Расположение файлов:**
* Исполняемый файл yt-dlp (например, `.exe`) должен находиться в корневой папке проекта и называться `yt-dlp`.
* Файлы FFmpeg должны находиться в папке, которая располагается в корне проекта и называется `FFmpeg`.

### Установка JavaScript Runtime
Для корректной работы с YouTube рекомендуется установить JavaScript Runtime.

Зачем это нужно?
Без JS Runtime yt-dlp может выводить предупреждения:
"No supported JavaScript runtime could be found"

В результате:
* некоторые форматы видео могут отсутствовать;
* могут возникать ошибки получения информации о ролике;
* могут быть недоступны отдельные разрешения видео.

Рекомендуемый вариант:
Установить Deno:
[Deno Official Website](https://deno.com)

После установки перезапустите программу.

# Возможности

## Продвинутые функции (Новое)
* **Автоматическое определение плейлистов:** Скрипт мгновенно проверяет ссылку. Если это плейлист, он автоматически создаст отдельную папку с названием плейлиста и сохранит все файлы туда.
* **Умные раздельные архивы (папка Archive):** Программа запоминает уникальные ID скачанных файлов. Для каждого пресета качества (например, 1080p видео или FLAC аудио) создается свой независимый архив. Если интернет оборвется, скрипт пропустит уже скачанные видео.
* **Очистка архивов:** В главном меню добавлена кнопка "9" для быстрого удаления всех логов архивирования, если вы хотите перекачать файлы заново.
* **Управление прокси:** В главном меню добавлена кнопка "P" для настройки прокси, просмотра сохранённых правил, удаления и очистки прокси.
* **Сохранение прокси:** Прокси-настройки сохраняются в `proxy settings.txt` и применяются автоматически по домену URL.
* **Исправления прокси-парсера:** Теперь прокси правильно находит домены `youtube.com` и `youtu.be` и передаёт `--proxy` в yt-dlp.
* **Игнорирование ошибок:** Пропуск удаленных, скрытых или заблокированных видео в плейлистах (процесс загрузки не прерывается).
* **Встроенное обновление:** Возможность обновить ядро yt-dlp до последней версии прямо из стартового меню нажатием клавиши "U".

## Видео

### Режим 1 — Оригинал
Скачивает:
* максимально доступное качество видео;
* максимально доступное качество аудио;
* сохраняет оригинальный формат.

### Режим 2 — Выбор качества
Доступные варианты:
* 144p
* 240p
* 480p
* 720p
* 1080p
* 1440p
* 2160p (4K)

Программа автоматически подбирает подходящий видеопоток и аудио.

### Режим 3 — 1080p MP4 (стандарт)
Скачивает лучшее видео (с ограничением до 1080p) и аудио, после чего автоматически объединяет их в удобный формат MP4.
Дополнительно:
* встроенная обложка;
* метаданные;
* исполнитель (если доступен на платформе).

# Аудио

## Режим 1 — Оригинал
Скачивает аудио без дополнительной перекодировки.
Дополнительно:
* обложка;
* метаданные;
* исполнитель.

## Режим 2 — Выбор формата
Поддерживаемые форматы:
* WAV
* MP3
* FLAC
* M4A (AAC)
* OPUS

Для всех форматов автоматически добавляются:
* обложка;
* исполнитель;
* метаданные.

## Режим 3 — M4A 320 kbps
Скачивает аудио:
* формат AAC (.m4a);
* битрейт 320 kbps;
* обложка;
* исполнитель;
* метаданные.

# Логирование

Каждая загрузка записывается в:
log.txt

Формат записи:
№ | ссылка | режим | платформа | размер | название | дата и время | статус

Пример:
1 | https://youtube.com/... | 2 | youtube | 3810000 | My Song | 07.06.2026 20:32 | successfully

# Использование

Запустите:
yt-dlp pro.bat

Далее:
1. Вставьте ссылку на видео/плейлист ИЛИ введите "U" для обновления, "9" для очистки архивов.
2. Выберите режим:
   * Видео
   * Аудио
3. Выберите качество или формат.
4. Дождитесь завершения загрузки.

# Поддерживаемые сайты

Зависят от возможностей yt-dlp.
Наиболее популярные:
* YouTube
* Twitch
* Vimeo
* SoundCloud
* X (Twitter)
* TikTok
* Bilibili
* NicoNico
* и многие другие

# О проекте
Данный проект полностью создан с помощью ИИ (Искусственного Интеллекта).
Распространяется по лицензии MIT License.

---

English Version

# YT-DLP PRO

A simple downloader based on yt-dlp for downloading videos and audio from supported websites.

## Before First Launch

### Installing Dependencies (Important)
To use this program, you must download YT-DLP and FFmpeg separately:

* **YT-DLP:** [Download from GitHub](https://github.com/yt-dlp/yt-dlp/releases)
* **FFmpeg:** [Download from GitHub](https://github.com/BtbN/FFmpeg-Builds/releases)

**File Placement:**
* The yt-dlp executable (e.g., .exe) must be located in the root folder of the project and named exactly yt-dlp.
* The FFmpeg files must be located in a folder named FFmpeg within the root of the project.

### JavaScript Runtime
Installing a JavaScript Runtime is strongly recommended.

Why?
Without a JS Runtime yt-dlp may show:
"No supported JavaScript runtime could be found"

This may cause:
* missing video formats;
* extraction errors;
* unavailable resolutions.

Recommended
Install Deno:
Deno Official Website deno.com

Restart the program after installation.

# Features

## Advanced Features (New)
* **Automatic Playlist Detection:** The script instantly analyzes the URL. If it detects a playlist, it automatically creates a dedicated folder and downloads all items there.
* **Smart Categorized Archives (Archive folder):** The program remembers the IDs of successfully downloaded files. It creates separate, independent archive files for each quality preset (e.g., 1080p video or FLAC audio). If interrupted, it will only download new videos and skip existing ones.
* **Clear Archives:** Added option "9" in the main menu to quickly wipe all archive logs if you need to re-download files.
* **Error Handling:** Skips deleted, hidden, or region-blocked videos in playlists without stopping the entire download process.
* **In-App Updater:** Press "U" in the start menu to instantly update the yt-dlp core to the latest version.

## Video

### Option 1 — Original
Downloads:
* best available video quality;
* best available audio quality;
* original format.

### Option 2 — Custom Quality
Available resolutions:
* 144p
* 240p
* 480p
* 720p
* 1080p
* 1440p
* 2160p (4K)

Automatic bitrate selection.

### Option 3 — 1080p MP4 (Standard)
Downloads the best video (capped at 1080p) and audio, then seamlessly merges them into a widely compatible MP4 format.
Includes:
* embedded cover artwork;
* metadata;
* artist information (when available).

## Audio

### Option 1 — Original
Downloads audio without re-encoding.
Includes:
* cover artwork;
* metadata;
* artist information.

### Option 2 — Format Selection
Supported formats:
* WAV
* MP3
* FLAC
* M4A (AAC)
* OPUS

All formats include:
* cover artwork;
* metadata;
* artist information.

### Option 3 — M4A 320 kbps
Downloads audio as:
* AAC (.m4a)
* 320 kbps

Includes:
* cover artwork;
* metadata;
* artist information.

# Logging

All downloads are saved to:
log.txt

Log format:
№ | URL | Mode | Platform | Size | Title | Date Time | Status

Example:
1 | https://youtube.com/... | 2 | youtube | 3810000 | My Song | 07.06.2026 20:32 | successfully

# Usage

Run:
yt-dlp pro.bat

Then:
1. Paste a URL OR type "U" to update yt-dlp, "9" to clear archives.
2. Select:
   * Video
   * Audio
3. Choose quality or format.
4. Wait for the download to finish.

# About the Project
This project was created entirely using AI (Artificial Intelligence).
Distributed under the MIT License.