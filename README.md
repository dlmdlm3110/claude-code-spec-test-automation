# spec-test-automation Skill

**仕様書駆動のテスト自動化 workflow** を Claude Code で再利用できる形にまとめたスキル。
アプリコードを一切改変せず、仕様書から pytest スイートと手動テストチェックリストを
段階的に生成する。

実例での成果: 原本 98 件の手動テストを 18 件まで削減（82% 自動化）。

---

## インストール

### 方法 1: 手動コピー（最もシンプル）

このフォルダ (`spec-test-automation/`) 全体を、Claude Code を使う側の
`~/.claude/skills/` に配置する:

```bash
# 配布側がこのフォルダをシェア（tar/zip/git clone 等）
tar czf spec-test-automation.tgz spec-test-automation/

# 受信側のインストール
mkdir -p ~/.claude/skills
tar xzf spec-test-automation.tgz -C ~/.claude/skills/

# 確認
ls ~/.claude/skills/spec-test-automation/
# → SKILL.md  README.md  templates/
```

### 方法 2: git 経由

```bash
mkdir -p ~/.claude/skills
cd ~/.claude/skills
git clone <repository-url> spec-test-automation
```

### 方法 3: プロジェクト同梱

特定のプロジェクトでだけ使いたいなら、そのリポジトリの
`.claude/skills/spec-test-automation/` に置く（Claude Code は user-level と
project-level の両方を読む）。

---

## 使い方

Claude Code で以下を入力:

```
/spec-test-automation
```

Claude がこのスキルの SKILL.md に書かれた 9 Phase workflow に沿って進める:

1. **Phase 0 Discovery** — 要件定義書／振る舞い仕様書が揃っているか確認
2. **Phase 1 テスト仕様書生成** — TC-xxx の表を作成
3. **Phase 2 手動テスト分類** — 自動／手動を A-xx, B-xx で分類
4. **Phase 3 自動化計画** — フェーズ分け
5. **Phase 4 pytest 基盤構築** — conftest + 隔離 fixture
6. **Phase 5 AppTest + hypothesis + freezegun**
7. **Phase 6 Excel / 静的解析**
8. **Phase 7 改修予定の先取りテスト**
9. **Phase 8 Playwright E2E**
10. **Phase 9 結果報告書作成**

全 Phase を一気にやる必要はなく、用途に応じて必要なところから使える:

```
/spec-test-automation Phase 1 だけやって
/spec-test-automation 最終報告書だけ更新
```

---

## 対応フレームワーク

### デフォルト（テンプレート同梱）
- **Streamlit** — `streamlit.testing.v1.AppTest` + Playwright E2E

### SKILL.md に記載あり（テンプレ修正で対応可能）
- **React** — React Testing Library + Jest/Vitest
- **Vue** — Vue Test Utils + Vitest
- **Flask / FastAPI** — pytest-flask / httpx.AsyncClient
- **Django** — pytest-django
- **デスクトップ GUI (PyQt/Tkinter)** — pytest-qt / pytest-xvfb
- **汎用 Web** — Playwright のみ

テンプレの `UI_FRAMEWORK` / `APP_FILE` / `UI_MARKER` を書き換えるだけで
他 UI FW にも対応可能（詳細は SKILL.md の「Phase 4-A UI フレームワークスタブパターン」節）。

---

## 構成

```
spec-test-automation/
├── README.md                          # この README
├── SKILL.md                           # 本体（9 Phase workflow、445 行）
└── templates/
    ├── conftest.py.tpl                # pytest fixture（スタブ + 隔離）
    ├── playwright_env.py.tpl          # Streamlit subprocess 起動 fixture
    ├── テスト仕様書.md.tpl              # TC-xxx の書式
    └── テスト結果報告.md.tpl             # 結果報告の書式
```

テンプレートは実行時にそのまま使うものではなく、プロジェクトに合わせて
Claude が書き換えて `tests/conftest.py` 等へ配置する素材。

---

## シェアする際の注意

- テンプレートに実在個人情報を埋め込んで配布しないこと（原則として架空値のみ）
- 社外秘の要件定義書・振る舞い仕様書は同梱しない
- テスト成果物を社外に配る場合は、仕様の機密性レベルに応じた判断を

---

## ライセンスと作者

社内／個人利用を想定した skill。公開配布する場合は配布元で明記すること。

実例の詳細: Streamlit で書かれた SaaS（宿泊税申告支援）に適用し、
178 テスト・合格率 79%・手動残 18 件（82% 自動化）を達成。

---

## よくある質問

**Q. app.py を書き換えて良い？**
A. ダメ。このスキルの大原則。テストが書きにくい箇所があれば、SKILL.md の
「テストしづらい構造の回避策」節を参照。

**Q. Streamlit じゃないんだけど…**
A. SKILL.md の「UI フレームワーク別の tips」節を参照。conftest.py.tpl の
`UI_FRAMEWORK` / `APP_FILE` / `UI_MARKER` を書き換えれば他 FW でも動く。

**Q. 日本語のみ？**
A. SKILL.md とテンプレートは現時点で日本語のみ。英語版が必要なら Claude に
翻訳を依頼できる（`/spec-test-automation の SKILL.md を英訳して` 等）。

**Q. 既に 100 件以上の pytest テストがあるプロジェクトでも使える？**
A. 使える。Phase 0〜2 で現状を可視化し、必要なところだけ追加 workflow に乗せる。
