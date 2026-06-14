#!/usr/bin/env python3
"""Download yt-dlp.exe and a Windows FFmpeg build into the project folder.

Usage:
    python download_dependencies.py
    python download_dependencies.py --no-yt-dlp
    python download_dependencies.py --ffmpeg-url <url>
"""
from pathlib import Path
import urllib.request
import sys
import shutil
import zipfile
import tempfile
import os
import argparse
from typing import Callable, Optional

BASE = Path(__file__).resolve().parent
YTDLP_URL = 'https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp.exe'
FFMPEG_URL_DEFAULT = 'https://www.gyan.dev/ffmpeg/builds/ffmpeg-release-essentials.zip'


ProgressCallback = Optional[Callable[[int, Optional[int]], None]]


def download(url: str, dest: Path, progress: ProgressCallback = None) -> None:
    dest.parent.mkdir(parents=True, exist_ok=True)
    with urllib.request.urlopen(url) as resp:
        if resp.status != 200:
            raise RuntimeError(f'HTTP {resp.status} for {url}')
        total = resp.getheader('Content-Length')
        total = int(total) if total and total.isdigit() else None
        with dest.open('wb') as out:
            downloaded = 0
            while True:
                chunk = resp.read(8192)
                if not chunk:
                    break
                out.write(chunk)
                downloaded += len(chunk)
                if progress:
                    try:
                        progress(downloaded, total)
                    except Exception:
                        pass


def install_yt_dlp(dest_dir: Path, progress: ProgressCallback = None) -> Path:
    dest_dir.mkdir(parents=True, exist_ok=True)
    dest = dest_dir / 'yt-dlp.exe'
    if dest.exists():
        return dest
    tmp = Path(tempfile.mktemp())
    try:
        download(YTDLP_URL, tmp, progress)
        shutil.move(str(tmp), str(dest))
        try:
            os.chmod(dest, 0o755)
        except Exception:
            pass
        return dest
    finally:
        if tmp.exists():
            try:
                tmp.unlink()
            except Exception:
                pass


def install_ffmpeg(ff_url: str, target_dir: Path, progress: ProgressCallback = None) -> Path:
    target_dir = target_dir.resolve()
    target_dir.parent.mkdir(parents=True, exist_ok=True)
    tmp_zip = Path(tempfile.mktemp(suffix='.zip'))
    try:
        download(ff_url, tmp_zip, progress)
        extract_dir = Path(tempfile.mkdtemp())
        with zipfile.ZipFile(tmp_zip, 'r') as z:
            z.extractall(extract_dir)

        candidate = None
        for p in extract_dir.iterdir():
            if p.is_dir() and (p / 'bin' / 'ffmpeg.exe').exists():
                candidate = p
                break
        if candidate is None and (extract_dir / 'bin' / 'ffmpeg.exe').exists():
            candidate = extract_dir
        if candidate is None:
            raise RuntimeError('Could not find ffmpeg.exe inside the archive')

        if target_dir.exists():
            shutil.rmtree(target_dir, ignore_errors=True)
        shutil.move(str(candidate), str(target_dir))
        return target_dir
    finally:
        try:
            if tmp_zip.exists():
                tmp_zip.unlink()
        except Exception:
            pass


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--no-yt-dlp', dest='no_yt', action='store_true')
    parser.add_argument('--ffmpeg-url', dest='ffurl', default=FFMPEG_URL_DEFAULT)
    args = parser.parse_args()

    if not args.no_yt:
        try:
            install_yt_dlp(BASE)
            print('yt-dlp installed')
        except Exception as e:
            print('yt-dlp install failed:', e)

    try:
        install_ffmpeg(args.ffurl, BASE / 'FFmpeg')
        print('FFmpeg installed')
    except Exception as e:
        print('FFmpeg install failed:', e)


if __name__ == '__main__':
    main()
