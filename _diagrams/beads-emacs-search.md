# beads を Emacs から使う：調査まとめ

## Map

```mermaid
flowchart LR
  overview["全体構成は?"] -- ".beads" --> storage["データはどこに?"]
  overview -- "全文検索" --> options["検索手段はどれ?"]
  options -- "dolt sql 直読み" --> lock["dolt sql で何が起きる?"]
  options -- "bd export" --> flow["bd-grep の流れは?"]
```

## 全体構成は?

```mermaid
flowchart LR
  subgraph emacs["Emacs"]
    beadsel["r0man/beads.el<br/>一覧・詳細・進捗"]
    grepcmd["bd-grep コマンド<br/>(自作・薄い)"]:::added
  end
  subgraph cli["CLI 層"]
    bd["bd 1.1.2"]
    bdgrep["bd-grep<br/>(export + jq)"]:::added
    bv["bv TUI<br/>カンバン・依存グラフ"]:::boundary
  end
  subgraph data["kauche-app/.beads"]
    db[("embeddeddolt<br/>1006 issues")]
    jsonl["issues.jsonl"]:::boundary
  end
  agents["Claude worktrees<br/>/bd-dev /bd-plan /bd-go"] --> bd
  beadsel -- "bd --json" --> bd
  grepcmd --> bdgrep
  bdgrep -- "bd export" --> bd
  bd --> db
  bd -. "bd export -o" .-> jsonl
  jsonl -.-> bv

  classDef added fill:#dafbe1,stroke:#1a7f37,stroke-width:2px,color:#1f2328
  classDef boundary fill:#eaeef2,stroke:#8c959f,stroke-dasharray:3 3,color:#57606a
```

- 緑: これから作るもの / 灰色点線: 任意

Sources: [r0man/beads.el](https://github.com/r0man/beads.el), [beads_viewer](https://github.com/Dicklesworthstone/beads_viewer), [steveyegge/beads](https://github.com/steveyegge/beads)

## データはどこに?

```mermaid
flowchart TB
  subgraph repo["x-asia/kauche-app (main repo)"]
    subgraph beads[".beads/ (git-ignored)"]
      meta["metadata.json<br/>dolt_mode: embedded"]
      cfg["config.yaml"]
      subgraph edolt["embeddeddolt/"]
        lockf[".lock"]
        kauche[("kauche_app/.dolt<br/>issue DB 258MB")]
        beadsdb[("beads/.dolt")]
      end
      backup["backup/*.darc"]
      inter["interactions.jsonl"]
    end
  end
  wt["worktrees"] -- "git common dir 経由" --> beads
  home["~/.beads/<br/>eventsData のみ"]:::boundary

  classDef boundary fill:#eaeef2,stroke:#8c959f,stroke-dasharray:3 3,color:#57606a
```

Sources: `~/.local/share/ghq/github.com/x-asia/kauche-app/.beads/`, `~/.claude/skills/bd-dev/SKILL.md`

## 検索手段はどれ?

```mermaid
flowchart TD
  q{"全カラム横断で<br/>検索したい"} --> s1["bd search"]
  q --> s2["bd list --all --json"]
  q --> s3["bd sql"]
  q --> s4["dolt sql 直読み"]
  q --> s5["bd export"]

  s1 --> r1["title のみ<br/>desc/notes は AND フラグ"]:::removed
  s2 --> r2["0.7s<br/>design/notes なし"]:::removed
  s3 --> r3["embedded mode<br/>非対応"]:::removed
  s4 --> r4["0.3s・全カラム<br/>LOCK 保持 + stats 生成"]:::changed
  s5 --> r5["0.9s・2.8MB<br/>design/notes/comments あり"]:::added

  classDef added fill:#dafbe1,stroke:#1a7f37,stroke-width:2px,color:#1f2328
  classDef removed fill:#ffebe9,stroke:#cf222e,stroke-width:2px,stroke-dasharray:5 3,color:#1f2328
  classDef changed fill:#fff8c5,stroke:#9a6700,stroke-width:2px,color:#1f2328
```

- 緑: 採用 / 黄: 条件付き / 赤: 不採用

## dolt sql で何が起きる?

```mermaid
sequenceDiagram
  participant D as dolt sql (検索)
  participant L as noms/LOCK
  participant B as bd (エージェント)
  participant D2 as dolt sql (別)

  D->>L: ロック取得
  Note over D: クエリ実行中<br/>.dolt/stats/ を新規作成
  B->>L: ロック要求
  Note over B: 待機 (書込も readonly も)
  D2->>D2: 待たずに読める (0.3s)
  D->>L: 解放
  L-->>B: 取得
  B->>B: update / show 成功
```

- 検証: `.beads` のコピーに `BEADS_DIR` を向けて実施（本物は未変更）
- 未検証: bd がロック保持中に dolt sql で読む向き

## bd-grep の流れは?

```mermaid
sequenceDiagram
  actor U as user
  participant E as Emacs (bd-grep)
  participant G as bd-grep script
  participant BD as bd
  participant V as vertico
  participant S as beads-show

  U->>E: M-x bd-grep 「語」
  E->>G: bd-grep 語
  G->>BD: bd --readonly export
  BD-->>G: JSONL 1006 行
  G->>G: jq で title/description/<br/>design/notes/comments を検索
  G-->>E: id TAB status TAB title TAB 抜粋
  E->>V: completing-read
  U->>V: 選択
  V->>S: beads-show id
```

- 未決: `bd-grep` の置き場所（`~/bin` / dotfiles）
