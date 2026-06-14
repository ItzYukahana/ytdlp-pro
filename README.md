# YT-DLP PRO

Утилита для скачивания видео и аудио с поддерживаемых сайтов через yt-dlp.
Проект теперь разделен на две версии: современную **Python Edition (GUI)** и классическую **Console Edition (Legacy .bat)**.

---

## 🚀 Основная версия (Python Edition)

Современная версия с графическим интерфейсом, написанная на Python. 

### Главные нововведения:
* **Графический интерфейс (GUI):** Удобное окно с темной темой, реализованное на `tkinter`, с отображением прогресса скачивания.
* **Автоматическая установка зависимостей:** Больше не нужно скачивать `yt-dlp` и `FFmpeg` вручную! Программа сама загрузит и распакует нужные файлы по нажатию кнопки "Install dependencies".
* **Выбор кодеков для видео:** Добавлена поддержка выбора современных кодеков: H.264 (AVC), H.265 (HEVC), AV1, VP9 и стандартного MP4.
* **Расширенные настройки аудио:** Выбор формата (OPUS, FLAC, WAV, M4A) и битрейта (от 128 до 320 Kbps).
* **Кастомные пути установки:** Возможность выбрать отдельную папку для установки зависимостей и сохранения медиафайлов.
* **Smart Fallback:** При отсутствии библиотек для отрисовки GUI скрипт автоматически переключится в интерактивный консольный режим.

### Установка и запуск:
1. Убедитесь, что у вас установлен **Python 3**.
2. Запустите `pydownloader.py` (двойным кликом или через консоль: `python pydownloader.py`).
3. При первом запуске нажмите **Install dependencies**, чтобы скрипт автоматически скачал ядро yt-dlp и FFmpeg.
4. Вставьте ссылку на видео или плейлист, выберите нужный формат и нажмите **Start download**.

*(Рекомендуется)* **Установка JavaScript Runtime:**
Для корректной работы с YouTube рекомендуется установить JS Runtime (например, [Deno](https://deno.com)). Без него yt-dlp может не получать доступ к некоторым форматам или выдавать ошибки при анализе ссылок.

---

## 🖥️ Console Edition (Legacy .bat)

Классическая консольная версия программы, написанная на Batch.

### Перед первым запуском (Для .bat версии)
Для работы консольной программы необходимо отдельно скачать инструменты:
* **YT-DLP:** [Скачать с GitHub](https://github.com/yt-dlp/yt-dlp/releases) (файл yt-dlp.exe должен быть в корне проекта).
* **FFmpeg:** [Скачать с GitHub](https://github.com/BtbN/FFmpeg-Builds/releases) (файлы должны быть в папке FFmpeg в корне проекта).

### Возможности Console Edition:
* **Автоматическое определение плейлистов:** Скрипт мгновенно проверяет ссылку. Если это плейлист, он автоматически создаст отдельную папку с его названием.
* **Умные раздельные архивы (папка Archive):** Программа запоминает уникальные ID скачанных файлов для каждого пресета качества. При обрыве интернета скрипт пропустит уже скачанные видео.
* **Очистка архивов:** Кнопка "9" в главном меню для быстрого удаления всех логов архивирования.
* **Игнорирование ошибок:** Пропуск удаленных, скрытых или заблокированных видео в плейлистах.
* **Встроенное обновление:** Возможность обновить ядро yt-dlp до последней версии прямо из стартового меню (кнопка "U").

### Режимы Видео (.bat):
1. **Оригинал:** Максимально доступное качество видео и аудио в оригинальном формате.
2. **Выбор качества:** Ручной выбор от 144p до 2160p (4K).
3. **1080p MP4 (стандарт):** Лучшее видео (до 1080p) + аудио, автоматическое объединение в MP4 с обложкой и метаданными.

### Режимы Аудио (.bat):
1. **Оригинал:** Скачивание без перекодировки.
2. **Выбор формата:** WAV, MP3, FLAC, M4A (AAC), OPUS.
3. **M4A 320 kbps:** Конвертация в AAC (.m4a) с битрейтом 320 kbps, вшиванием обложки и исполнителя.

### Логирование
Каждая загрузка записывается в `log.txt` в формате:
`№ | ссылка | режим | платформа | размер | название | дата и время | статус`

### Использование (.bat)
Запустите `yt-dlp pro.bat`. Вставьте ссылку ИЛИ введите "U" для обновления ядра, "9" для очистки архивов. Выберите нужный режим и дождитесь завершения.

---

# О проекте
Данный проект полностью создан с помощью ИИ (Искусственного Интеллекта).
Распространяется по лицензии MIT License.


=============================================================================


# YT-DLP PRO (English Version)

A utility for downloading videos and audio from supported websites via yt-dlp.
The project is now split into two versions: the modern **Python Edition (GUI)** and the classic **Console Edition (Legacy .bat)**.

---

## 🚀 Main Version (Python Edition)

The modern version featuring a Graphical User Interface written in Python.

### Key New Features:
* **Graphical Interface (GUI):** A user-friendly dark-themed window built with `tkinter`, including a progress bar.
* **Automatic Dependency Installation:** No need to download `yt-dlp` and `FFmpeg` manually anymore! The script will download and unpack the necessary files with a single click on "Install dependencies".
* **Video Codec Selection:** Added support for choosing modern codecs: H.264 (AVC), H.265 (HEVC), AV1, VP9, and standard MP4.
* **Advanced Audio Settings:** Select your preferred format (OPUS, FLAC, WAV, M4A) and custom bitrate (from 128 to 320 Kbps).
* **Custom Installation Paths:** Ability to select a dedicated external folder for dependencies and media files.
* **Smart Fallback:** If GUI libraries are missing, the script automatically switches to an interactive console mode.

### Setup and Usage:
1. Ensure you have **Python 3** installed.
2. Run `pydownloader.py` (double-click or via console: `python pydownloader.py`).
3. On first launch, click **Install dependencies** so the script can automatically download the yt-dlp core and FFmpeg.
4. Paste your video/playlist link, select the desired format, and click **Start download**.

*(Recommended)* **JavaScript Runtime Installation:**
To properly interact with YouTube, installing a JS Runtime (like [Deno](https://deno.com)) is highly recommended. Without it, yt-dlp might fail to extract certain formats or resolutions.

---

## 🖥️ Console Edition (Legacy .bat)

The classic console-based version of the program written in Windows Batch.

### Before First Launch (For .bat version)
To use the console program, you must download the tools manually:
* **YT-DLP:** [Download from GitHub](https://github.com/yt-dlp/yt-dlp/releases) (yt-dlp.exe must be in the project root).
* **FFmpeg:** [Download from GitHub](https://github.com/BtbN/FFmpeg-Builds/releases) (files must be placed in a folder named 'FFmpeg' in the root).

### Console Edition Features:
* **Automatic Playlist Detection:** Instantly analyzes the URL. If it's a playlist, it creates a dedicated folder.
* **Smart Categorized Archives:** Remembers the IDs of successfully downloaded files per quality preset. If interrupted, it skips existing files.
* **Clear Archives:** Press "9" in the main menu to quickly wipe all archive logs.
* **Error Handling:** Skips deleted, hidden, or region-blocked videos in playlists without stopping.
* **In-App Updater:** Press "U" in the start menu to update the yt-dlp core to the latest version.

### Video Modes (.bat):
1. **Original:** Best available video and audio quality in original format.
2. **Custom Quality:** Manual selection from 144p to 2160p (4K).
3. **1080p MP4 (Standard):** Best video (capped at 1080p) + audio, seamlessly merged into MP4 with embedded metadata and artwork.

### Audio Modes (.bat):
1. **Original:** Downloads audio without re-encoding.
2. **Format Selection:** WAV, MP3, FLAC, M4A (AAC), OPUS.
3. **M4A 320 kbps:** Converts to AAC (.m4a) at 320 kbps, embedding cover artwork and artist info.

### Logging
All downloads are saved to `log.txt` in the following format:
`№ | URL | Mode | Platform | Size | Title | Date Time | Status`

### Usage (.bat)
Run `yt-dlp pro.bat`. Paste a URL OR type "U" to update yt-dlp, "9" to clear archives. Select your mode and wait for the download to finish.

---

# About the Project
This project was created entirely using AI (Artificial Intelligence).
Distributed under the MIT License.