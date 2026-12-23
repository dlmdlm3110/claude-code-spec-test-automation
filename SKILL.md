---
name: spec-test-automation
description: 仕様書（要件定義書・振る舞い仕様書）をもとにテスト仕様書・pytest テストスイート・手動テストチェックリスト・結果報告書を段階的に作成する。アプリコード無改変で合格率・自動化率を高めるための workflow。/spec-test-automation で起動。
user-invocable: true
---

# /spec-test-automation — 仕様駆動テスト自動化ワークフロー

このスキルは、アプリコードを **一切改変せず** に仕様書からテストを量産し、
手動対応を段階的に自動化する再現可能な方法論を提供する。

Streamlit SaaS の実例で **原本 98 件の手動テストを 18 件まで削減（82% 自動化）**
した workflow を一般化したもの。Python 以外のソフトでも、UI フレームワーク／
ランタイム依存を差し替えれば同じ手順が使える。

---

## 起動ジェスチャ

ユーザーが `/spec-test-automation` と入力したら、下の **原則** を読み、
現状を確認してから **Phase 0 ディスカバリー** に入る。

引数はユーザーのメッセージ内容から汲み取る：
- 「仕様書から作って」→ 全 Phase を順に
- 「Phase N だけ」→ 該当 Phase から
- 「報告書だけ更新」→ 最終 Phase のみ

---

## 守るべき原則（最重要）

このスキルを走らせる **すべての Phase** で守る 4 原則：

1. **アプリコードは改変しない**。テストが書きにくい箇所があっても、ソースを
   いじって解決しない。代わりに本スキルの「テストしづらい構造の回避策」を使う。
2. **期待結果は仕様書の記載のみ**。現コードの実際の動きに合わせて期待値を
   後付けで変えない。仕様に書かれていない期待値は「期待結果未確定」として
   明示的に残す。
3. **テストデータは架空**。実在の個人情報・住所・電話・メールは禁止。
   `架空 太郎` / `〒000-0000沖縄県沖縄市沖縄町コーポ沖縄111` / `HMXXXX01` 等。
4. **本番ファイル・DB に触れない**。`tmp_path` に app 一式をコピー＋テンプレを
   symlink し、テスト用 DB を生成する `isolated_base` フィクスチャを導入する。

---

## 失敗の分類（必ずこの 3 種に分ける）

| 分類 | 定義 | 対応 |
|---|---|---|
| **新たな不具合の疑い** | 振る舞い仕様書「現状との差分一覧」に無いのに失敗 | **要調査**。ユーザー / 仕様担当に報告 |
| **改修予定** | 差分一覧に記載があり、改修前なので失敗するのが当然 | 改修 PR で自動緑化を待つ |
| **期待結果未確定** | UQ (未確定事項) に紐づき、仕様が決まらないと合否が出ない | 要件確定が先。テスト保留 |

---

## Phase 0 — ディスカバリー

現在のプロジェクトに以下があるか確認し、不足があればユーザーに確認する：

| ドキュメント | 役割 | 無い場合の対処 |
|---|---|---|
| 要件定義書.md（or REQ-xxx 形式） | REQ-xxx の「あるべき姿」 | **先に作る**ことを提案。仕様書が無いのにテストを書くのは禁止 |
| 振る舞い仕様書.md（or SPEC-xxx） | テスト期待結果が一意に決まる粒度の仕様 | 要件定義書から派生させる |
| 照合シート（お客様確認済 Excel 等） | 現状との差分の根拠 | 無くても進めるが、改修予定の判定が弱くなる |

**出力**: ユーザーに「どの Phase に進むか」を聞く。デフォルトは Phase 1。

---

## Phase 1 — テスト仕様書を生成

仕様書を読み、`テスト仕様書.md` に以下を書く：

```markdown
| TC | 振る舞いID | 要件ID | 優先度 | 種別 | 前提 | 手順 | 入力 | 期待結果 | 備考 |
|---|---|---|---|---|---|---|---|---|---|
| TC-001 | SPEC-001-01 | REQ-001 | High | 自動 | ... | ... | ... | ... | ... |
```

**種別の判定**：
- **自動**：計算・取込・データ保存・Excel/CSV のセル値 → プログラム的に検証可能
- **手動**：画面の見た目・操作フロー・印刷プレビュー・時間経過が必要なもの

**備考ルール**：
- 計算結果の期待値は **計算過程を 1 行ずつ** 書き、備考に「期待値：人による確認が必要」
- 境界値は「境界値」と明記
- 文言系は「文言一致」と明記
- UQ 関連は「期待結果未確定（UQ-xx）」と明記

**チェック**：
- すべての SPEC-xxx に 1 つ以上の TC を対応させる
- 正常系 / 異常系 / 境界値の 3 種を含める
- 税額等の計算、CSV取込、同時利用、ログイン、Excel セル、エラー文言は必ずカバー

**付属成果物**：
- `テストデータ一覧.md`（またはテスト仕様書内の章）：架空値のみ
- `振る舞いID → TC 対応表`
- `テスト対象外一覧`（UQ 由来）
- `期待結果未確定の一覧`

---

## Phase 2 — 手動対応が必要なテストを分類

`手動対応が必要なテスト一覧.md` を作る。2 軸で分類：

**カテゴリ A: 手動実行**（種別=手動）
- A-1 ログイン・認証
- A-2 パスワード変更
- A-3 設定・画像
- A-4 サイドバー・入力
- A-5 外部依存
- A-6 日別編集・検証表示
- A-7 Excel 見た目・印刷
- A-8 領収書・画像配置
- A-9 画面構成
- A-10 セキュリティ（時間依存）
- A-11 その他

**カテゴリ B: 自動だが期待値を人が検算**
- B-1 税額計算
- B-2 CSV/Excel 取込後の金額
- B-3 Excel セル行位置
- B-4 期限計算
- B-5 領収書合計

各カテゴリの残件数と優先順位を一言サマリーに。

---

## Phase 3 — 自動化の計画書を作る

`手動テストの自動化方針.md` に以下の表を書く：

| フェーズ | 作業 | 使用ツール | 件数見込み | 工数 |
|---|---|---|---:|---|
| 1 | AppTest + hypothesis + freezegun | Streamlit AppTest 等 UI 単体 | 〜40 | 1〜2 人日 |
| 2 | Excel 検査（セル・画像・フォント幅） | openpyxl + PIL | 〜20 | 2〜3 人日 |
| 3 | 改修予定の先取り | 静的検査・session_state 検査 | 〜15 | 1 人日 |
| 4 | Playwright E2E | Playwright + chromium | 〜10 | 3〜5 人日 |
| 5 | 残る手動 | チェックリスト運用 | 10〜20 | ─ |

UI フレームワーク別の推奨：
- **Streamlit**: `streamlit.testing.v1.AppTest`
- **React**: React Testing Library + Jest/Vitest
- **Vue**: Vue Test Utils + Vitest
- **Flask/Django**: WebTest / pytest-django
- **その他/汎用**: Playwright

---

## Phase 4 — pytest 基盤を構築

### 4-A. UI フレームワークスタブパターン

app.py を import する際に UI 実行を起こさないため、`sys.modules[フレームワーク名]`
を `MagicMock` に差し替えてから exec する。Streamlit の例：

```python
# tests/conftest.py
from unittest.mock import MagicMock
import sys, types

def _load_app_isolated():
    stub = MagicMock()
    stub.session_state = {}
    sys.modules["streamlit"] = stub
    try:
        src = APP_PATH.read_text(encoding="utf-8")
        marker = "\n_do_login()\n"  # UI 起動の直前まで切る
        truncated = src[:src.find(marker)]
        mod = types.ModuleType("app")
        mod.__file__ = str(APP_PATH)
        sys.modules["app"] = mod
        exec(compile(truncated, str(APP_PATH), "exec"), mod.__dict__)
        return mod
    finally:
        sys.modules.pop("streamlit", None)
```

### 4-B. 隔離フィクスチャ

本番ファイルを汚染しないため、tmp_path に app.py コピー＋テンプレ symlink＋
テスト用 DB を作る：

```python
@pytest.fixture
def apptest_env(tmp_path):
    shutil.copy(PROJECT / "app.py", tmp_path / "app.py")
    for tpl in TEMPLATE_FILES:
        os.symlink(PROJECT / tpl, tmp_path / tpl)
    # 隔離 DB 作成
    ...
    return {"app_path": str(tmp_path / "app.py"), "tmp": tmp_path}
```

### 4-C. ホルダ名規則

各テスト関数名に TC を埋め込む：

```python
def test_TC_059_2_guests_1_night(app_module):
    """TC-059: 2名/1泊 20,000円 → 課税標準=10,000, 税額=400"""
    assert app_module.calc_tax(2, 20000, nights=1) == (10000, 20000, 400)
```

---

## Phase 5 — Phase 1 自動化（AppTest + hypothesis + freezegun）

**取り組み順**：

1. **純粋関数の単体テスト**（計算・パース・パス算出）
   - 仕様書の計算過程を期待値にベタ書き
2. **UI の AppTest**（ログイン・パスワード変更・UI 構成・ラベル文言）
   - `at.session_state["authenticated"] = True` で UI 遷移をショートカット
3. **hypothesis + オラクル関数** で B カテゴリの手計算を置換：
   ```python
   def oracle_calc_tax(g, a, nights=1):
       # 仕様書 SPEC-xxx を直接コード化
       ...
   
   @settings(suppress_health_check=[HealthCheck.function_scoped_fixture])
   @given(g=st.integers(1, 50), a=st.integers(0, 1_000_000))
   def test_property(g, a, app_module):
       assert app_module.calc_tax(g, a) == oracle_calc_tax(g, a)
   ```
4. **freezegun** で時間系：
   ```python
   with freeze_time(now):
       frozen.tick(delta=301)
       # 5分経過後の挙動を検証
   ```

---

## Phase 6 — Phase 2 自動化（Excel・画像・静的解析）

### 6-A. Excel セル値と体裁

```python
from openpyxl import load_workbook
buf.seek(0)
wb = load_workbook(buf)
ws = wb["sheet_name"]
assert ws["A3"].value == "令和"
assert ws.page_setup.scale == 90
```

### 6-B. Excel 画像位置（重要な gotcha）

openpyxl で保存後 load_workbook すると `img.width/height` は PNG ネイティブ
サイズに戻る。表示 px は `anchor.ext.cx / 9525` で復元：

```python
EMU_PER_PX = 9525
def image_display_px(img):
    ext = img.anchor.ext
    return int(round(ext.cx / EMU_PER_PX)), int(round(ext.cy / EMU_PER_PX))
```

### 6-C. フォント幅ヒューリスティック（Excel 見切れ）

```python
from PIL import ImageFont
font = ImageFont.truetype("ヒラギノ角ゴシック W3.ttc", 11)
text_px = font.getbbox(text)[2]
col_px = ws.column_dimensions[col_letter].width * 7.0 + 5.0
fits = text_px <= col_px
```

### 6-D. 静的ソース検査（UI 内に埋まったロジック）

AST / 正規表現で「あるべき実装パターン」の有無を検証。改修前は FAIL、
改修後は自然に PASS：

```python
def test_env_var_usage():
    src = Path("setup_db.py").read_text()
    assert "os.environ" in src, "環境変数化が未実装（改修予定）"
```

---

## Phase 7 — Phase 3 自動化（改修予定の "先取りテスト"）

**先取りテストの書き方**：仕様書「現状との差分一覧」の各項目に対し、**改修後の
期待挙動** を直接コード化する。改修前は FAIL、改修後は自動で PASS に転ずる。

例：監査ログ（未実装）：

```python
def test_audit_log_login_success(apptest_env):
    """TC-142: ログイン成功 → ログに success エントリ
    改修予定（SPEC-049-01）。現状は未実装のため FAIL 想定。
    """
    # ... ログイン実行 ...
    log = _audit_log_text(apptest_env)
    assert "username" in log and "success" in log.lower(), (
        "監査ログ未実装（SPEC-049-01 改修予定）"
    )
```

これにより：
- CI 画面で「改修予定 N 件が未実装」が常時可視化
- 改修 PR マージ時に自動で緑化
- QA にとって「完了判定テスト」になる

---

## Phase 8 — Phase 4 自動化（Playwright E2E）

### 8-A. Streamlit サーバ起動フィクスチャ

```python
def start_streamlit(app_path):
    port = _free_port()
    proc = subprocess.Popen(
        ["streamlit", "run", app_path, "--server.port", str(port),
         "--server.headless", "true"],
        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
    )
    # /_stcore/health でレディネスを待つ
    for _ in range(60):
        time.sleep(0.5)
        try:
            urllib.request.urlopen(f"http://localhost:{port}/_stcore/health")
            break
        except Exception: continue
    return f"http://localhost:{port}", proc
```

### 8-B. 対応端末（viewport 変更）

```python
ctx = browser.new_context(viewport={"width": 1024, "height": 768})  # iPad
```

### 8-C. ダウンロードファイル名検証

```python
with page.expect_download(timeout=20000) as dl_info:
    btn.click()
dl = dl_info.value
assert dl.suggested_filename == "期待ファイル名.xlsx"
```

### 8-D. 既知制約（xfail）

Streamlit の file_uploader は Playwright `set_input_files` との間で
`items=[]` になる非互換現象がある。`pytest.xfail(...)` で既知として記録。

---

## Phase 9 — 結果報告書を作成

`現状のテスト結果報告.md` を次の構成で：

1. **一言サマリー**（3 行）
   - 合計件数と合格率
   - 要調査の不具合疑いが何件か
   - 手動残が何件か

2. **最重要：新たな不具合の疑い** 独立セクション
   - ビジネスインパクトを 1 文で
   - 事象・原因・対応候補

3. **失敗一覧**（表形式、判定区分付き）

4. **SKIP / XFAIL 内訳**（理由明記）

5. **テストファイル構成**（各ファイルがカバーする TC リスト）

6. **手動対応残の内訳**（カテゴリ別）

7. **実行方法**（コマンド例）

8. **推奨される次のアクション**（優先度順）

---

## よくある落とし穴

1. **現コードに合わせて期待値を書き換える誘惑** → 絶対に禁止。TC-xxx が
   FAIL なら「改修予定」か「不具合疑い」のいずれかに分類する
2. **file_uploader の programmatic 入力** → Streamlit AppTest は非対応。
   session_state を直接セットする代替か、Playwright へフォールバック
3. **tab 切替後に session_state が消える錯覚** → Streamlit は client-side
   DOM 切替のみでサーバー rerun は発生しない。データは残っているが
   Playwright の set_input_files 直後は timing 問題がある
4. **data_editor のセル編集** → AppTest も Playwright も現実的に不可能。
   session_state の fingerprint 動作だけ検証する妥協
5. **時刻依存テストの実時間待ち** → freezegun で短縮。1 時間待たない
6. **本番 users.db を書き換える** → 絶対禁止。`apptest_env` のテスト DB を使う

---

## UI フレームワーク別の tips

### Streamlit
- `streamlit.testing.v1.AppTest`
- `at.session_state["key"] = value` でログインショートカット
- `.click().run()` で rerun
- 既知制約：file_uploader の programmatic 入力、data_editor セル編集

### React
- React Testing Library + `@testing-library/user-event`
- `screen.getByRole("button", { name: ... })`
- MSW でネットワーク mock

### Vue
- Vue Test Utils + Vitest
- `wrapper.find('[data-testid="..."]')`

### Flask / FastAPI
- `pytest-flask` / `httpx.AsyncClient`
- fixture で `client.post(...)` → `assert response.json()`

### デスクトップ GUI (PyQt/Tkinter)
- pytest-qt / pytest-xvfb
- ヘッドレス実行

---

## 完了の目安

- **合格率 70% 以上**
- **手動残 20〜30 件まで削減**
- **新たな不具合の疑いが 1 件以下**
- **先取りテストで "改修 PR 完了判定" が自動化**
- **CI で `pytest -q` が通る**

この状態になったら、残りはユーザーと相談してチェックリスト運用に切り替える。

---

## 参考実装

このスキルは Streamlit で書かれた SaaS（宿泊税申告支援）の実例で検証した。
**原本 98 件の手動テストを 18 件まで削減（82% 自動化）、178 テストで合格率 79%**。

既に本スキルを適用したプロジェクトがローカルにあれば、そこのテストコードと
報告書を読むことでパターンを踏襲できる。同リポジトリでの展開先は：

- `{PROJECT_ROOT}/tests/` — pytest テストコード
- `{PROJECT_ROOT}/テスト仕様書.md`
- `{PROJECT_ROOT}/現状のテスト結果報告.md`
- `{PROJECT_ROOT}/手動テストの自動化方針.md`
- `{PROJECT_ROOT}/手動対応が必要なテスト一覧.md`
