from pathlib import Path
import sys
import subprocess
import shutil
import tempfile
import logging
from typing import List
import threading
import queue

try:
	import tkinter as tk
	from tkinter import ttk, scrolledtext, messagebox, filedialog
except Exception:
	tk = None

logging.basicConfig(level=logging.INFO, format='%(levelname)s: %(message)s')


BASE = Path(__file__).resolve().parent
YTDLP = BASE / 'yt-dlp.exe'  # if present, script will prefer calling executable
FFMPEG_DIR = BASE / 'FFmpeg' / 'bin'
VIDEO_DIR = BASE / 'video'
AUDIO_DIR = BASE / 'audio'
EXTERNAL_BASE = None
TEMP_DIR = BASE / 'Temp'
ARCHIVE_DIR = BASE / 'Archive'
LOGFILE = BASE / 'log.txt'
PLAYLIST_FILE = TEMP_DIR / 'temp file with links.txt'
META_FILE = TEMP_DIR / 'meta.txt'
URL_CHECK_FILE = TEMP_DIR / 'check.txt'


def ensure_dirs():
	for p in (VIDEO_DIR, AUDIO_DIR, TEMP_DIR, ARCHIVE_DIR):
		p.mkdir(parents=True, exist_ok=True)


def set_external_base(path: str):
	"""Configure an external installation base. Updates global paths to use that base.

	If the base contains `video` and `audio` folders they will be used; otherwise they
	will be created.
	"""
	global EXTERNAL_BASE, YTDLP, FFMPEG_DIR, VIDEO_DIR, AUDIO_DIR
	if not path:
		EXTERNAL_BASE = None
		YTDLP = BASE / 'yt-dlp.exe'
		FFMPEG_DIR = BASE / 'FFmpeg' / 'bin'
		VIDEO_DIR = BASE / 'video'
		AUDIO_DIR = BASE / 'audio'
		return
	basep = Path(path)
	EXTERNAL_BASE = basep
	# locate audio/video folders (case-insensitive)
	def find_or_create(sub):
		cand = basep / sub
		if not cand.exists():
			# try case-insensitive search
			for p in basep.iterdir():
				if p.is_dir() and p.name.lower() == sub.lower():
					return p
			cand.mkdir(parents=True, exist_ok=True)
		return cand

	VIDEO_DIR = find_or_create('video')
	AUDIO_DIR = find_or_create('audio')
	YTDLP = basep / 'yt-dlp.exe'
	FFMPEG_DIR = basep / 'FFmpeg' / 'bin'


def sanitize_title(title: str) -> str:
	replace_map = {
		':': '-', '?': '-', '/': '-', '\\': '-', '"': "'", '<': '_', '>': '_', '|': '_', '*': '_'
	}
	for k, v in replace_map.items():
		title = title.replace(k, v)
	# trim trailing spaces/dots
	title = title.rstrip(' .')
	return title or 'Playlist'


def is_youtube_url(url: str) -> bool:
	return any(d in url.lower() for d in ('youtube.com', 'youtu.be'))


def run_yt_dlp(args: List[str]) -> int:
	"""Prefer local yt-dlp.exe if present, else use python -m yt_dlp."""
	if YTDLP.exists():
		cmd = [str(YTDLP)] + args
	else:
		cmd = [sys.executable, '-m', 'yt_dlp'] + args
	logging.info('Running: %s', ' '.join(cmd))
	# return Popen so caller can stream output
	return subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, bufsize=1, universal_newlines=True)


def _stream_proc_output(proc, line_callback):
	if proc.stdout is None:
		return
	for line in proc.stdout:
		try:
			line_callback(line.rstrip('\n'))
		except Exception:
			pass
	proc.wait()


def launch_gui():
	from download_dependencies import install_yt_dlp, install_ffmpeg
	root = tk.Tk()
	root.title('YT-DLP PRO')
	root.geometry('900x600')
	root.configure(bg='#2f2f2f')

	style = ttk.Style(root)
	try:
		style.theme_use('clam')
	except Exception:
		pass
	style.configure('Dark.TFrame', background='#2f2f2f')
	style.configure('Dark.TLabelframe', background='#2f2f2f', foreground='white')
	style.configure('Dark.TLabelframe.Label', background='#2f2f2f', foreground='white')
	style.configure('Dark.TLabel', background='#2f2f2f', foreground='white')
	style.configure('Dark.TButton', background='#4f4f4f', foreground='white')
	style.configure('Dark.TEntry', fieldbackground='#3c3f41', background='#3c3f41', foreground='white')
	style.configure('Dark.TRadiobutton', background='#2f2f2f', foreground='white')
	style.map('Dark.TRadiobutton', background=[('active', '#3a3a3a'), ('selected', '#2f2f2f')], foreground=[('active', 'white'), ('selected', 'white')])

	frame = ttk.Frame(root, padding=8, style='Dark.TFrame')
	frame.pack(fill='both', expand=True)

	# External install base selector
	ext_label = ttk.Label(frame, text='Install folder:', style='Dark.TLabel')
	ext_label.grid(row=0, column=0, sticky='w')
	ext_var = tk.StringVar(value=str(EXTERNAL_BASE) if EXTERNAL_BASE else '')
	ext_entry = ttk.Entry(frame, textvariable=ext_var, width=60)
	ext_entry.grid(row=0, column=1, sticky='we')

	def browse_base():
		p = filedialog.askdirectory(title='Select install folder')
		if p:
			set_external_base(p)
			ext_var.set(str(Path(p)))
			append_line('Using external base: ' + str(p))
			ensure_dirs()

	browse_btn = ttk.Button(frame, text='Browse', command=browse_base)
	browse_btn.grid(row=0, column=2, sticky='w')

	url_label = ttk.Label(frame, text='URL:', style='Dark.TLabel')
	url_label.grid(row=1, column=0, sticky='w')
	url_entry = ttk.Entry(frame, width=80, style='Dark.TEntry')
	url_entry.grid(row=1, column=1, columnspan=3, sticky='we')
	url_entry.focus_set()

	def paste_to_widget(widget):
		try:
			text = root.clipboard_get()
			widget.insert('insert', text)
		except Exception:
			try:
				widget.event_generate('<<Paste>>')
			except Exception:
				pass

	def bind_paste_shortcuts(widget):
		widget.bind('<Control-v>', lambda e: (paste_to_widget(widget), 'break'))
		widget.bind('<Control-V>', lambda e: (paste_to_widget(widget), 'break'))
		widget.bind('<Control-Insert>', lambda e: (paste_to_widget(widget), 'break'))
		widget.bind('<Shift-Insert>', lambda e: (paste_to_widget(widget), 'break'))
		widget.bind('<Control-KeyPress>', lambda e: (paste_to_widget(widget), 'break') if e.state & 0x4 and e.keysym.lower() in ('v', 'м', 'ю', 'ф') else None)
		menu = tk.Menu(widget, tearoff=0)
		menu.add_command(label='Paste', command=lambda: paste_to_widget(widget))
		menu.add_command(label='Copy', command=lambda: widget.event_generate('<<Copy>>'))
		menu.add_command(label='Cut', command=lambda: widget.event_generate('<<Cut>>'))
		def show_menu(event):
			try:
				menu.tk_popup(event.x_root, event.y_root)
			finally:
				menu.grab_release()
		widget.bind('<Button-3>', show_menu)
		widget.bind('<Button-2>', show_menu)

	bind_paste_shortcuts(url_entry)

	mode_var = tk.StringVar(value='video')
	ttk.Radiobutton(frame, text='Video', variable=mode_var, value='video', style='Dark.TRadiobutton').grid(row=2, column=1)
	ttk.Radiobutton(frame, text='Audio', variable=mode_var, value='audio', style='Dark.TRadiobutton').grid(row=2, column=2)

	video_mode_var = tk.StringVar(value='1')
	video_quality_var = tk.StringVar(value='5')
	video_codec_var = tk.StringVar(value='avc')
	audio_mode_var = tk.StringVar(value='1')
	audio_format_var = tk.StringVar(value='opus')
	audio_bitrate_var = tk.StringVar(value='320')

	video_frame = ttk.LabelFrame(frame, text='Video options', padding=8, style='Dark.TLabelframe')
	video_frame.grid(row=3, column=0, columnspan=4, sticky='we', pady=6)
	ttk.Radiobutton(video_frame, text='1 - Original', variable=video_mode_var, value='1', style='Dark.TRadiobutton').grid(row=0, column=0, sticky='w')
	ttk.Radiobutton(video_frame, text='2 - Choose quality', variable=video_mode_var, value='2', style='Dark.TRadiobutton').grid(row=0, column=1, sticky='w')
	ttk.Radiobutton(video_frame, text='3 - 1080p MP4', variable=video_mode_var, value='3', style='Dark.TRadiobutton').grid(row=0, column=2, sticky='w')

	quality_frame = ttk.Frame(video_frame)
	quality_frame.grid(row=1, column=0, columnspan=3, sticky='we', pady=4)
	ttk.Label(quality_frame, text='Resolution:', style='Dark.TLabel').grid(row=0, column=0, sticky='w')
	ttk.Radiobutton(quality_frame, text='144p', variable=video_quality_var, value='1', style='Dark.TRadiobutton').grid(row=0, column=1, sticky='w')
	ttk.Radiobutton(quality_frame, text='240p', variable=video_quality_var, value='2', style='Dark.TRadiobutton').grid(row=0, column=2, sticky='w')
	ttk.Radiobutton(quality_frame, text='480p', variable=video_quality_var, value='3', style='Dark.TRadiobutton').grid(row=0, column=3, sticky='w')
	ttk.Radiobutton(quality_frame, text='720p', variable=video_quality_var, value='4', style='Dark.TRadiobutton').grid(row=0, column=4, sticky='w')
	ttk.Radiobutton(quality_frame, text='1080p', variable=video_quality_var, value='5', style='Dark.TRadiobutton').grid(row=0, column=5, sticky='w')
	ttk.Radiobutton(quality_frame, text='1440p', variable=video_quality_var, value='6', style='Dark.TRadiobutton').grid(row=1, column=1, sticky='w')
	ttk.Radiobutton(quality_frame, text='2160p', variable=video_quality_var, value='7', style='Dark.TRadiobutton').grid(row=1, column=2, sticky='w')

	codec_frame = ttk.Frame(video_frame)
	codec_frame.grid(row=2, column=0, columnspan=3, sticky='we', pady=4)
	ttk.Label(codec_frame, text='Codec:', style='Dark.TLabel').grid(row=0, column=0, sticky='w')
	ttk.Radiobutton(codec_frame, text='H.264 (AVC)', variable=video_codec_var, value='avc', style='Dark.TRadiobutton').grid(row=0, column=1, sticky='w')
	ttk.Radiobutton(codec_frame, text='H.265 (HEVC)', variable=video_codec_var, value='hevc', style='Dark.TRadiobutton').grid(row=0, column=2, sticky='w')
	ttk.Radiobutton(codec_frame, text='AV1', variable=video_codec_var, value='av1', style='Dark.TRadiobutton').grid(row=0, column=3, sticky='w')
	ttk.Radiobutton(codec_frame, text='VP9', variable=video_codec_var, value='vp9', style='Dark.TRadiobutton').grid(row=0, column=4, sticky='w')
	ttk.Radiobutton(codec_frame, text='MP4', variable=video_codec_var, value='mp4', style='Dark.TRadiobutton').grid(row=0, column=5, sticky='w')

	audio_frame = ttk.LabelFrame(frame, text='Audio options', padding=8, style='Dark.TLabelframe')
	audio_frame.grid(row=4, column=0, columnspan=4, sticky='we', pady=6)
	ttk.Radiobutton(audio_frame, text='1 - Original', variable=audio_mode_var, value='1', style='Dark.TRadiobutton').grid(row=0, column=0, sticky='w')
	ttk.Radiobutton(audio_frame, text='2 - Custom format', variable=audio_mode_var, value='2', style='Dark.TRadiobutton').grid(row=0, column=1, sticky='w')
	ttk.Radiobutton(audio_frame, text='3 - M4A 320 Kbps', variable=audio_mode_var, value='3', style='Dark.TRadiobutton').grid(row=0, column=2, sticky='w')

	format_frame = ttk.Frame(audio_frame)
	format_frame.grid(row=1, column=0, columnspan=3, sticky='we', pady=4)
	ttk.Label(format_frame, text='Format:', style='Dark.TLabel').grid(row=0, column=0, sticky='w')
	ttk.Radiobutton(format_frame, text='OPUS', variable=audio_format_var, value='opus', style='Dark.TRadiobutton').grid(row=0, column=1, sticky='w')
	ttk.Radiobutton(format_frame, text='FLAC', variable=audio_format_var, value='flac', style='Dark.TRadiobutton').grid(row=0, column=2, sticky='w')
	ttk.Radiobutton(format_frame, text='WAV', variable=audio_format_var, value='wav', style='Dark.TRadiobutton').grid(row=0, column=3, sticky='w')
	ttk.Radiobutton(format_frame, text='M4A', variable=audio_format_var, value='m4a', style='Dark.TRadiobutton').grid(row=0, column=4, sticky='w')
	bitrate_frame = ttk.Frame(audio_frame)
	bitrate_frame.grid(row=2, column=0, columnspan=3, sticky='we', pady=4)
	ttk.Label(bitrate_frame, text='Bitrate:', style='Dark.TLabel').grid(row=0, column=0, sticky='w')
	ttk.Radiobutton(bitrate_frame, text='128', variable=audio_bitrate_var, value='128', style='Dark.TRadiobutton').grid(row=0, column=1, sticky='w')
	ttk.Radiobutton(bitrate_frame, text='192', variable=audio_bitrate_var, value='192', style='Dark.TRadiobutton').grid(row=0, column=2, sticky='w')
	ttk.Radiobutton(bitrate_frame, text='256', variable=audio_bitrate_var, value='256', style='Dark.TRadiobutton').grid(row=0, column=3, sticky='w')
	ttk.Radiobutton(bitrate_frame, text='320', variable=audio_bitrate_var, value='320', style='Dark.TRadiobutton').grid(row=0, column=4, sticky='w')

	def update_option_visibility(*args):
		if mode_var.get() == 'video':
			video_frame.grid()
			audio_frame.grid_remove()
		else:
			video_frame.grid_remove()
			audio_frame.grid()
		if video_mode_var.get() != '2':
			quality_frame.grid_remove()
			codec_frame.grid_remove()
		else:
			quality_frame.grid()
			codec_frame.grid()
		if audio_mode_var.get() != '2':
			format_frame.grid_remove()
			bitrate_frame.grid_remove()
		else:
			format_frame.grid()
			bitrate_frame.grid()

	def bind_var_trace(var, callback):
		try:
			var.trace_add('write', callback)
		except Exception:
			var.trace('w', callback)

	bind_var_trace(mode_var, update_option_visibility)
	bind_var_trace(video_mode_var, update_option_visibility)
	bind_var_trace(audio_mode_var, update_option_visibility)
	update_option_visibility()

	progress = ttk.Progressbar(frame, mode='determinate')
	progress.grid(row=5, column=0, columnspan=4, sticky='we', pady=6)

	output_text = scrolledtext.ScrolledText(frame, height=20, background='#3c3f41', foreground='white', insertbackground='white')
	output_text.grid(row=6, column=0, columnspan=4, sticky='nsew')
	frame.rowconfigure(6, weight=1)
	frame.columnconfigure(3, weight=1)

	q = queue.Queue()

	def append_line(line):
		def _():
			output_text.insert('end', line + '\n')
			output_text.see('end')
		root.after(0, _)

	def install_deps_thread():
		def progress_cb(downloaded, total):
			pct = int(downloaded * 100 / total) if total else 0
			root.after(0, lambda: progress.config(value=pct))
		
		append_line('🔧 Установка зависимостей...')
		append_line('Это может занять несколько минут.')
		
		success_count = 0
		
		# Install yt-dlp
		append_line('\n📥 Установка yt-dlp...')
		try:
			install_target = EXTERNAL_BASE if EXTERNAL_BASE else BASE
			install_yt_dlp(install_target, progress_cb)
			append_line('✓ yt-dlp успешно установлен')
			success_count += 1
		except Exception as e:
			append_line(f'✗ Ошибка установки yt-dlp: {str(e)[:200]}')
			append_line('  Попробуйте установить вручную или проверьте интернет-соединение')

		# Install FFmpeg
		append_line('\n📥 Установка FFmpeg...')
		try:
			ff_target = (EXTERNAL_BASE / 'FFmpeg') if EXTERNAL_BASE else (BASE / 'FFmpeg')
			install_ffmpeg('https://www.gyan.dev/ffmpeg/builds/ffmpeg-release-essentials.zip', ff_target, progress_cb)
			append_line('✓ FFmpeg успешно установлен')
			success_count += 1
		except Exception as e:
			append_line(f'✗ Ошибка установки FFmpeg: {str(e)[:200]}')
			append_line('  Попробуйте установить вручную или проверьте интернет-соединение')
		finally:
			root.after(0, update_install_button_state)
			progress.config(value=0)
			
			# Summary
			if success_count == 2:
				append_line('\n✓ Все зависимости установлены! Готово к использованию.')
			elif success_count == 1:
				append_line('\n⚠ Частично установлено. Проверьте ошибки выше.')
			else:
				append_line('\n✗ Ошибка установки. Проверьте соединение и попробуйте снова.')

	def dependencies_ready() -> bool:
		return YTDLP.exists() and (FFMPEG_DIR / 'ffmpeg.exe').exists()

	def update_install_button_state():
		if dependencies_ready():
			install_btn.state(['disabled'])
			install_btn.config(text='Dependencies installed')
		else:
			install_btn.state(['!disabled'])
			install_btn.config(text='Install dependencies')

	def start_install():
		threading.Thread(target=install_deps_thread, daemon=True).start()

	def validate_url(url: str) -> tuple[bool, str]:
		"""Validate URL. Returns (is_valid, error_message)"""
		if not url or not url.strip():
			return False, 'URL не может быть пустым'
		
		url = url.strip()
		if len(url) > 2048:
			return False, 'URL слишком длинный (макс. 2048 символов)'
		
		# Check if URL has proper format
		if not any(prefix in url.lower() for prefix in ('http://', 'https://', 'youtube.com', 'youtu.be', 'vimeo.com', 'instagram.com', 'tiktok.com', 'twitch.tv', 'facebook.com')):
			return False, 'URL должен начинаться с http:// или https://\nили содержать известный видеосервис'
		
		# Basic URL syntax check
		if ' ' in url and not url.startswith('http'):
			return False, 'URL содержит пробелы - проверьте ввод'
		
		return True, ''

	def check_output_dir_writable(path: Path) -> tuple[bool, str]:
		"""Check if output directory is writable. Returns (is_writable, error_message)"""
		try:
			path.mkdir(parents=True, exist_ok=True)
			# Try to create test file
			test_file = path / '.write_test_tmp'
			test_file.write_text('test')
			test_file.unlink()
			return True, ''
		except PermissionError:
			return False, f'Нет доступа на запись в папку:\n{path}\n\nПроверьте права доступа или выберите другую папку'
		except Exception as e:
			return False, f'Ошибка доступа к папке {path}:\n{str(e)}'

	# Track if download is in progress
	download_in_progress = [False]  # Use list for mutable reference in nested function

	def start_download():
		# Prevent multiple simultaneous downloads
		if download_in_progress[0]:
			messagebox.showwarning('Загрузка в процессе', 'Пожалуйста, дождитесь завершения текущей загрузки')
			return

		url = url_entry.get().strip()
		
		# Validate URL
		is_valid, error_msg = validate_url(url)
		if not is_valid:
			messagebox.showerror('Ошибка URL', error_msg)
			return

		# Check if dependencies are installed
		if not dependencies_ready():
			messagebox.showerror('Зависимости не установлены', 
				'yt-dlp и/или FFmpeg не установлены.\n\n'
				'Нажмите кнопку "Install dependencies" перед загрузкой.')
			return

		# Check output directory
		out_dir = VIDEO_DIR if mode_var.get() == 'video' else AUDIO_DIR
		is_writable, error_msg = check_output_dir_writable(out_dir)
		if not is_writable:
			messagebox.showerror('Ошибка доступа', error_msg)
			return

		# Everything looks good - disable button to prevent multiple clicks
		download_in_progress[0] = True
		download_btn.state(['disabled'])
		download_btn.config(text='⏳ Загрузка...')
		url_entry.config(state=['readonly'])

		# Log download info
		mode = mode_var.get()
		append_line('\n' + '=' * 60)
		append_line('📥 НАЧАЛО ЗАГРУЗКИ')
		append_line('=' * 60)
		append_line(f'URL: {url}')
		append_line(f'Режим: {"Видео" if mode == "video" else "Аудио"}')
		
		args = ['--no-playlist', '-i', '--ffmpeg-location', str(FFMPEG_DIR)]
		args += ['-P', str(out_dir)]
		append_line(f'Папка сохранения: {out_dir}')
		append_line('-' * 60)

		if mode_var.get() == 'video':
			if video_mode_var.get() == '1':
				args += ['-f', 'bestvideo+bestaudio/best']
			elif video_mode_var.get() == '3':
				args += ['-f', 'bestvideo[height<=1080]+bestaudio/best', '--merge-output-format', 'mp4']
			elif video_mode_var.get() == '2':
				resolution_map = {
					'1': '144',
					'2': '240',
					'3': '480',
					'4': '720',
					'5': '1080',
					'6': '1440',
					'7': '2160',
				}
				height = resolution_map.get(video_quality_var.get(), '1080')
				codec = video_codec_var.get()
				if codec == 'mp4':
					format_expr = f'bestvideo[height<={height}]+bestaudio/best'
					args += ['-f', format_expr, '--merge-output-format', 'mp4']
				else:
					filter_map = {
						'avc': f'bestvideo[height<={height}][vcodec~=(avc|h264)]+bestaudio/best',
						'hevc': f'bestvideo[height<={height}][vcodec=hevc]+bestaudio/best',
						'av1': f'bestvideo[height<={height}][vcodec=av1]+bestaudio/best',
						'vp9': f'bestvideo[height<={height}][vcodec=vp9]+bestaudio/best',
					}
					args += ['-f', filter_map.get(codec, f'bestvideo[height<={height}]+bestaudio/best'), '--merge-output-format', 'mkv']
			args += ['-o', '%(title)s.%(ext)s']
		else:
			if audio_mode_var.get() == '1':
				args += ['-f', 'bestaudio/best']
			elif audio_mode_var.get() == '3':
				args += ['-f', 'bestaudio/best', '--audio-format', 'm4a', '--postprocessor-args', 'ffmpeg:-b:a 320k']
			elif audio_mode_var.get() == '2':
				args += ['-f', 'bestaudio/best', '--audio-format', audio_format_var.get(), '--postprocessor-args', f'ffmpeg:-b:a {audio_bitrate_var.get()}k']
			args += ['-o', '%(title)s.%(ext)s']

		# Log selected options
		if mode_var.get() == 'video':
			mode_names = {'1': 'Оригинальное качество', '2': 'Выбранное качество', '3': '1080p MP4'}
			append_line(f'Видео опции: {mode_names.get(video_mode_var.get(), "?")}')
			if video_mode_var.get() == '2':
				res_map = {'1': '144p', '2': '240p', '3': '480p', '4': '720p', '5': '1080p', '6': '1440p', '7': '2160p'}
				codec_map = {'avc': 'H.264', 'hevc': 'H.265', 'av1': 'AV1', 'vp9': 'VP9', 'mp4': 'MP4'}
				append_line(f'  Разрешение: {res_map.get(video_quality_var.get(), "?")}')
				append_line(f'  Кодек: {codec_map.get(video_codec_var.get(), "?")}')
		else:
			mode_names = {'1': 'Оригинальный формат', '2': 'Пользовательский формат', '3': 'M4A 320 Kbps'}
			append_line(f'Аудио опции: {mode_names.get(audio_mode_var.get(), "?")}')
			if audio_mode_var.get() == '2':
				fmt_map = {'opus': 'OPUS', 'flac': 'FLAC', 'wav': 'WAV', 'm4a': 'M4A'}
				append_line(f'  Формат: {fmt_map.get(audio_format_var.get(), "?")}')
				append_line(f'  Битрейт: {audio_bitrate_var.get()} Kbps')
		append_line('-' * 60 + '\n')

		proc = run_yt_dlp(args + [url])

		def run_and_stream():
			def cb(line):
				append_line(line)
				# try parse percent
				import re
				m = re.search(r"(\d{1,3}\.\d|\d{1,3})%", line)
				if m:
					try:
						pct = float(m.group(1))
						root.after(0, lambda: progress.config(value=int(pct)))
					except Exception:
						pass

			try:
				_stream_proc_output(proc, cb)
				# Check if download was successful
				if proc.returncode == 0:
					root.after(0, lambda: append_line('✓ Загрузка успешно завершена!'))
				else:
					root.after(0, lambda: append_line(f'✗ Ошибка: yt-dlp завершился с кодом {proc.returncode}'))
			except Exception as e:
				root.after(0, lambda: append_line(f'✗ Ошибка при загрузке: {str(e)}'))
			finally:
				# Reset UI state
				root.after(0, lambda: progress.config(value=0))
				root.after(0, lambda: (
					download_btn.state(['!disabled']),
					download_btn.config(text='Start download'),
					url_entry.config(state=['normal']),
					download_in_progress.__setitem__(0, False)
				))

		threading.Thread(target=run_and_stream, daemon=True).start()

	install_btn = ttk.Button(frame, text='Install dependencies', command=start_install, style='Dark.TButton')
	install_btn.grid(row=7, column=0, sticky='w', pady=6)
	update_install_button_state()

	download_btn = ttk.Button(frame, text='Start download', command=start_download)
	download_btn.grid(row=5, column=1, sticky='w', pady=6)

	exit_btn = ttk.Button(frame, text='Exit', command=root.destroy)
	exit_btn.grid(row=5, column=3, sticky='e', pady=6)

	# auto-install on startup if missing
	def auto_check_and_install():
		missing = []
		if not YTDLP.exists():
			missing.append('yt-dlp')
		if not (FFMPEG_DIR / 'ffmpeg.exe').exists():
			missing.append('FFmpeg')
		
		if missing:
			append_line('=' * 50)
			append_line('⚠️  Обнаружены отсутствующие зависимости:')
			for dep in missing:
				append_line(f'  - {dep}')
			append_line('')
			append_line('🔧 Автоматическая установка начинается...')
			append_line('=' * 50)
			start_install()
		else:
			append_line('✓ Все зависимости установлены')
			append_line('Готово к использованию!')

	root.after(100, auto_check_and_install)
	root.mainloop()


def get_playlist_title(url: str) -> str:
	ensure_dirs()
	args = ['--print', 'playlist_title', '--playlist-end', '1', '--no-warnings', url]
	# write output to META_FILE
	try:
		with META_FILE.open('wb') as f:
			if YTDLP.exists():
				subprocess.check_call([str(YTDLP)] + args, stdout=f, stderr=subprocess.DEVNULL)
			else:
				subprocess.check_call([sys.executable, '-m', 'yt_dlp'] + args, stdout=f, stderr=subprocess.DEVNULL)
		text = META_FILE.read_text(encoding='utf-8', errors='ignore').strip()
		META_FILE.unlink(missing_ok=True)
		if not text or text == 'NA':
			return 'Playlist'
		return sanitize_title(text)
	except Exception:
		return 'Playlist'


def collect_playlist_links(url: str, outfile: Path):
	ensure_dirs()
	args = ['--flat-playlist', '--print', 'webpage_url', url]
	with outfile.open('wb') as f:
		if YTDLP.exists():
			subprocess.check_call([str(YTDLP)] + args, stdout=f)
		else:
			subprocess.check_call([sys.executable, '-m', 'yt_dlp'] + args, stdout=f)


def get_meta(url: str):
	ensure_dirs()
	args = ['--print', '%(extractor)s', '--print', '%(filesize,filesize_approx)s', '--print', '%(title)s', '--no-warnings', '--no-playlist', url]
	try:
		if YTDLP.exists():
			out = subprocess.check_output([str(YTDLP)] + args, stderr=subprocess.DEVNULL)
		else:
			out = subprocess.check_output([sys.executable, '-m', 'yt_dlp'] + args, stderr=subprocess.DEVNULL)
		lines = out.decode('utf-8', errors='ignore').splitlines()
		site = lines[0] if len(lines) > 0 else 'unknown'
		size = lines[1] if len(lines) > 1 else 'unknown'
		title = lines[2] if len(lines) > 2 else 'unknown'
		return site, size, title
	except Exception:
		return 'unknown', 'unknown', 'unknown'


def main_loop():
	# Launch GUI when available; otherwise use console loop
	if tk:
		launch_gui()
		return
	ensure_dirs()
	count = sum(1 for _ in LOGFILE.open(encoding='utf-8', errors='ignore')) if LOGFILE.exists() else 0

	while True:
		print('\n=======================================')
		print('    YT-DLP PRO (Python)')
		print('=======================================')
		print('Ввод: ссылка')
		print('U - обновить yt-dlp')
		print('9 - очистить все архивы')
		print('0 - выход')
		raw_input = input('Ввод: ').strip().strip('"')

		if raw_input == '0':
			if TEMP_DIR.exists():
				shutil.rmtree(TEMP_DIR, ignore_errors=True)
			return

		if raw_input == '9':
			print('\nОчистка папки архивов...')
			for f in ARCHIVE_DIR.glob('*.txt'):
				try:
					f.unlink()
				except Exception:
					pass
			print('Все архивы успешно удалены!')
			input('Нажмите Enter...')
			continue

		if raw_input.upper() == 'U':
			print('\nОбновление yt-dlp (pip upgrade into project)...')
			try:
				subprocess.check_call([sys.executable, '-m', 'pip', 'install', '--upgrade', '--target', str(BASE), 'yt-dlp'])
				print('Обновление завершено.')
			except Exception as e:
				print('Ошибка обновления:', e)
			input('Нажмите Enter...')
			continue

		# prepare temp
		if TEMP_DIR.exists():
			shutil.rmtree(TEMP_DIR, ignore_errors=True)
		TEMP_DIR.mkdir(parents=True, exist_ok=True)

		input_url = raw_input
		print('\nАнализ ссылки...')
		is_youtube = is_youtube_url(input_url)
		is_playlist = False
		pl_title = ''

		if is_youtube:
			if any(x in input_url for x in ('watch?v=', 'youtu.be/', 'shorts/')):
				print('Обнаружено одиночное видео YouTube.')
				is_playlist = False
			else:
				if any(x in input_url for x in ('list=', '/c/', '/channel/', '/user/', '@', '/playlist')):
					print('Обнаружен YouTube Плейлист или Канал. Получение названия...')
					is_playlist = True
					pl_title = get_playlist_title(input_url)
					print('Название:', pl_title)
				else:
					print('Обнаружена обычная ссылка YouTube.')
					is_playlist = False
		else:
			print('Обнаружена ссылка стороннего сайта (будет обработана напрямую).')

		# choose format
		print('\nЧто будем скачивать? (0 - в главное меню)')
		print('1 - Видео')
		print('2 - Аудио')
		mode = input('Выбор: ').strip()
		if mode == '0':
			continue
		if mode not in ('1', '2'):
			print('Неверный выбор!')
			continue

		target_video_dir = VIDEO_DIR
		target_audio_dir = AUDIO_DIR
		if is_playlist:
			target_video_dir = VIDEO_DIR / pl_title
			target_audio_dir = AUDIO_DIR / pl_title

		target_video_dir.mkdir(parents=True, exist_ok=True)
		target_audio_dir.mkdir(parents=True, exist_ok=True)

		if is_playlist:
			print('Сбор ссылок плейлиста... Это может занять время.')
			collect_playlist_links(input_url, PLAYLIST_FILE)
		else:
			PLAYLIST_FILE.write_text(input_url + '\n', encoding='utf-8')

		# quality menus
		FILTER = None
		QUALITY_TAG = 'original'
		vmode = '1'
		amode = '1'

		if mode == '1':
			print('\n=== ВИДЕО === (0 - в главное меню)')
			print('1 - оригинал')
			print('2 - выбор качества (для YouTube)')
			print('3 - 1080p MP4 (стандарт)')
			vmode = input('Выбор: ').strip()
			if vmode == '0':
				continue
			if vmode == '1':
				QUALITY_TAG = 'original'
			elif vmode == '3':
				QUALITY_TAG = '1080p_mp4'
			elif vmode == '2':
				print('\nРазрешение: (0 - в главное меню)')
				print('1 - 144p')
				print('2 - 240p')
				print('3 - 480p')
				print('4 - 720p')
				print('5 - 1080p')
				print('6 - 1440p')
				print('7 - 2160p')
				res = input('Выбор: ').strip()
				if res == '0':
					continue
				map_filters = {
					'1': ('bestvideo[height<=144]+bestaudio/best', '144p'),
					'2': ('bestvideo[height<=240]+bestaudio/best', '240p'),
					'3': ('bestvideo[height<=480]+bestaudio[height<=480]/best', '480p'),
					'4': ('bestvideo[height<=720]+bestaudio[height<=720]/best', '720p'),
					'5': ('bestvideo[height<=1080]+bestaudio[height<=1080]/best', '1080p'),
					'6': ('bestvideo[height<=1440]+bestaudio[height<=1440]/best', '1440p'),
					'7': ('bestvideo[height<=2160]+bestaudio[height<=2160]/best', '2160p'),
				}
				FILTER, QUALITY_TAG = map_filters.get(res, (None, 'original'))

		else:
			print('\n=== АУДИО === (0 - в главное меню)')
			print('1 - оригинал')
			print('2 - форматы')
			print('3 - M4A 320kbps')
			amode = input('Выбор: ').strip()
			if amode == '0':
				continue
			if amode == '1':
				QUALITY_TAG = 'original'
			elif amode == '3':
				QUALITY_TAG = 'm4a_320kbps'
			elif amode == '2':
				print('\nФормат: (0 - в главное меню)')
				print('1 - WAV')
				print('2 - MP3')
				print('3 - FLAC')
				print('4 - M4A')
				print('5 - OPUS')
				af = input('Выбор: ').strip()
				if af == '0':
					continue
				map_audio = {'1': 'wav', '2': 'mp3', '3': 'flac', '4': 'm4a', '5': 'opus'}
				AUDIO_FORMAT = map_audio.get(af, 'mp3')
				QUALITY_TAG = AUDIO_FORMAT

		# prepare archive
		if is_youtube:
			if mode == '1':
				CURRENT_ARCHIVE = ARCHIVE_DIR / f'video_{QUALITY_TAG}.txt'
			else:
				CURRENT_ARCHIVE = ARCHIVE_DIR / f'audio_{QUALITY_TAG}.txt'
		else:
			CURRENT_ARCHIVE = ARCHIVE_DIR / 'archive_generic.txt'

		print('\n=======================================')
		print('НАЧАЛО ЗАГРУЗКИ')
		print('Использование архива:', CURRENT_ARCHIVE)
		print('=======================================')

		# loop through playlist file
		for line in PLAYLIST_FILE.read_text(encoding='utf-8', errors='ignore').splitlines():
			url = line.strip()
			if not url:
				continue
			status = 'successfully'
			print('\n---------------------------------------')
			print('Обработка:', url)
			print('---------------------------------------')

			args = ['--no-playlist', '-i', '--download-archive', str(CURRENT_ARCHIVE), '--ffmpeg-location', str(FFMPEG_DIR)]
			if mode == '1':
				if vmode == '1':
					args += ['-f', 'bestvideo+bestaudio/best', '-P', str(target_video_dir), '-o', '%(title)s.%(ext)s']
				elif vmode == '3':
					args += ['-f', 'bestvideo[height<=1080]+bestaudio[height<=1080]/best', '--merge-output-format', 'mp4', '--embed-thumbnail', '--embed-metadata', '--parse-metadata', 'uploader:%(artist)s', '-P', str(target_video_dir), '-o', '%(title)s.%(ext)s']
				elif vmode == '2' and FILTER:
					args += ['-f', FILTER, '-P', str(target_video_dir), '-o', '%(title)s.%(ext)s']
			else:
				if amode == '1':
					args += ['-x', '--embed-thumbnail', '--embed-metadata', '--parse-metadata', 'uploader:%(artist)s', '-P', str(target_audio_dir), '-o', '%(title)s.%(ext)s']
				elif amode == '3':
					args += ['-x', '--audio-format', 'm4a', '--embed-thumbnail', '--embed-metadata', '--parse-metadata', 'uploader:%(artist)s', '--postprocessor-args', 'ffmpeg:-b:a 320k', '-P', str(target_audio_dir), '-o', '%(title)s.%(ext)s']
				elif amode == '2':
					args += ['-x', '--audio-format', AUDIO_FORMAT, '--embed-thumbnail', '--embed-metadata', '--parse-metadata', 'uploader:%(artist)s', '-P', str(target_audio_dir), '-o', '%(title)s.%(ext)s']

			proc = run_yt_dlp(args + [url])
			# proc is a Popen; stream its output to console
			if hasattr(proc, 'stdout') and proc.stdout is not None:
				for line in proc.stdout:
					print(line, end='')
				proc.wait()
				ret = proc.returncode
			else:
				# fallback: if run_yt_dlp returned an int
				try:
					ret = int(proc)
				except Exception:
					ret = 1
			if ret != 0:
				status = 'not successfully'

			site, size, title = get_meta(url)
			site = site.replace('"', '')
			size = size.replace('"', '')
			title = title.replace('"', '')

			count += 1
			from datetime import datetime
			time_str = datetime.now().isoformat(sep=' ')
			with LOGFILE.open('a', encoding='utf-8', errors='ignore') as lf:
				lf.write(f'{count} | {url} | {mode} | {site} | {size} | {title} | {time_str} | {status}\n')

		print('\n=====================')
		print('ВСЕ ЗАДАЧИ ЗАВЕРШЕНЫ')
		print('=====================')
		if TEMP_DIR.exists():
			shutil.rmtree(TEMP_DIR, ignore_errors=True)
		input('Нажмите Enter...')


if __name__ == '__main__':
	try:
		# support optional command-line install dir: --install-dir <path>
		if '--install-dir' in sys.argv:
			try:
				idx = sys.argv.index('--install-dir')
				if idx + 1 < len(sys.argv):
					set_external_base(sys.argv[idx + 1])
			except Exception:
				pass
		main_loop()
	except KeyboardInterrupt:
		print('\nВыход.')


