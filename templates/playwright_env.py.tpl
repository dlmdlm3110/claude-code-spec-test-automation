"""
Playwright E2E 用のサーバー起動ヘルパ テンプレート

Streamlit 以外のフレームワークに差し替えるには以下を書き換える：
- `start_app()` の subprocess コマンド
- `_health_endpoint` のヘルスチェック URL
"""

from __future__ import annotations

import os
import socket
import subprocess
import time
import urllib.request
from pathlib import Path

import pytest

PROJECT_ROOT = Path(__file__).resolve().parent.parent


def _free_port() -> int:
    s = socket.socket()
    s.bind(("", 0))
    port = s.getsockname()[1]
    s.close()
    return port


def start_app(app_path: str) -> tuple[str, subprocess.Popen]:
    """アプリサーバーを起動して (url, process) を返す。

    Streamlit の例。他 FW の例：
    - Flask:  `python app_path`
    - FastAPI: `uvicorn app_path:app --port {port}`
    - Django: `python manage.py runserver 0.0.0.0:{port}`
    """
    port = _free_port()
    proc = subprocess.Popen(
        [
            "streamlit", "run", app_path,
            "--server.port", str(port),
            "--server.headless", "true",
            "--browser.gatherUsageStats", "false",
        ],
        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
    )
    # ヘルスチェック
    health_url = f"http://localhost:{port}/_stcore/health"  # ← FW ごとに差し替え
    deadline = time.time() + 30
    while time.time() < deadline:
        try:
            urllib.request.urlopen(health_url, timeout=2).read()
            break
        except Exception:
            time.sleep(0.3)
    else:
        proc.terminate()
        raise RuntimeError("アプリサーバーが 30 秒以内に立ち上がらない")
    time.sleep(1.0)  # Streamlit 等は初期描画のための追加待機
    return f"http://localhost:{port}", proc


def stop_app(proc: subprocess.Popen) -> None:
    try:
        proc.terminate()
        proc.wait(timeout=5)
    except Exception:
        proc.kill()


@pytest.fixture
def playwright_env(tmp_path):
    """Streamlit サーバを起動 + Playwright page を提供するフィクスチャ。

    conftest の `_build_isolated_app` を使うことを前提。
    """
    from conftest import _build_isolated_app, _ensure_real_ui_framework
    _ensure_real_ui_framework()
    app_path = _build_isolated_app(tmp_path)
    url, proc = start_app(str(app_path))

    from playwright.sync_api import sync_playwright
    pw = sync_playwright().start()
    browser = pw.chromium.launch(headless=True)
    context = browser.new_context(accept_downloads=True)
    page = context.new_page()

    try:
        yield {"url": url, "page": page, "context": context, "tmp": tmp_path}
    finally:
        try:
            context.close()
            browser.close()
            pw.stop()
        except Exception:
            pass
        stop_app(proc)
