"""
tests/conftest.py のテンプレート（spec-test-automation skill）

使い方：
- `UI_FRAMEWORK` を実際のフレームワーク名に書き換え（例：streamlit / flask / django）
- `APP_FILE` を実際のエントリポイントに書き換え
- `UI_MARKER` を UI 起動の直前にあるコード行に書き換え（スタブ化で exec を止める地点）
- `TEMPLATE_FILES` を実際のテンプレ/依存ファイル名に書き換え
"""

from __future__ import annotations

import importlib
import os
import sys
import types
from pathlib import Path
from unittest.mock import MagicMock

import pytest

PROJECT_ROOT = Path(__file__).resolve().parent.parent
APP_PATH = PROJECT_ROOT / "APP_FILE"  # ← 書き換え

# ───────── (1) 関数レベルテスト用の部分 import ─────────

_app_cache: types.ModuleType | None = None


def _load_app_isolated() -> types.ModuleType:
    """UI フレームワークをスタブ化して app を関数群だけ import する。"""
    global _app_cache
    if _app_cache is not None:
        return _app_cache
    original = sys.modules.get("UI_FRAMEWORK")  # ← 書き換え
    stub = MagicMock(name="ui_framework_stub")
    stub.session_state = {}  # Streamlit の例。他 FW はキー構造を調整
    sys.modules["UI_FRAMEWORK"] = stub
    try:
        src = APP_PATH.read_text(encoding="utf-8")
        marker = "\nUI_MARKER\n"  # ← 書き換え（UI 起動の直前にある行）
        idx = src.find(marker)
        if idx == -1:
            raise RuntimeError(f"UI 起動マーカー {marker!r} が見つからない")
        truncated = src[:idx]
        module = types.ModuleType("app")
        module.__file__ = str(APP_PATH)
        sys.modules["app"] = module
        exec(compile(truncated, str(APP_PATH), "exec"), module.__dict__)
        _app_cache = module
        return module
    finally:
        if original is not None:
            sys.modules["UI_FRAMEWORK"] = original
        else:
            sys.modules.pop("UI_FRAMEWORK", None)


@pytest.fixture
def app_module():
    return _load_app_isolated()


# ───────── (2) 隔離フィクスチャ（本番汚染防止） ─────────

TEMPLATE_FILES = [
    # 書き換え：app が参照するテンプレート/画像/アセット
    # 例: "template.xlsx", "logo.png",
]


def _build_isolated_app(tmp_path: Path, users=None) -> Path:
    """tmp_path に app コピー + 依存 symlink + テスト用 DB。"""
    import shutil
    import sqlite3
    import bcrypt  # 使わない場合は削除可

    shutil.copy(PROJECT_ROOT / "APP_FILE", tmp_path / "APP_FILE")
    for name in TEMPLATE_FILES:
        src = PROJECT_ROOT / name
        if src.exists():
            dst = tmp_path / name
            if not dst.exists():
                os.symlink(src, dst)

    # 認証系がある場合のみ：テスト用 DB を作成
    if users:
        db_path = tmp_path / "users.db"
        conn = sqlite3.connect(str(db_path))
        conn.execute(
            """CREATE TABLE IF NOT EXISTS users (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                username TEXT UNIQUE NOT NULL,
                name TEXT NOT NULL,
                password TEXT NOT NULL
            )"""
        )
        for uname, display, pwd in users:
            h = bcrypt.hashpw(pwd.encode(), bcrypt.gensalt()).decode()
            conn.execute(
                "INSERT INTO users (username, name, password) VALUES (?, ?, ?)",
                (uname, display, h),
            )
        conn.commit()
        conn.close()
    return tmp_path / "APP_FILE"


def _ensure_real_ui_framework():
    """スタブ化された UI_FRAMEWORK を実体に戻す（UI テスト用）。"""
    mod = sys.modules.get("UI_FRAMEWORK")
    if isinstance(mod, MagicMock):
        sys.modules.pop("UI_FRAMEWORK", None)
        sys.modules.pop("app", None)
        importlib.import_module("UI_FRAMEWORK")


@pytest.fixture
def isolated_base(tmp_path, monkeypatch, app_module):
    """関数テスト用：_BASE_DIR 等を tmp_path に差し替え。"""
    monkeypatch.setattr(app_module, "_BASE_DIR", str(tmp_path))
    # 必要に応じて他の定数も
    return tmp_path


@pytest.fixture
def apptest_env(tmp_path):
    """UI テスト用：隔離アプリ環境 + UI FW の実体をロード。"""
    _ensure_real_ui_framework()
    app_path = _build_isolated_app(
        tmp_path,
        users=[("TU001", "テスト施設01", "TEST_PWD_01")],
    )
    return {"app_path": str(app_path), "tmp": tmp_path}
