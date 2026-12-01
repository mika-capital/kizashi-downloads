# kizashi-analysis

投信営業ナビ《キザシ》最終報告書（データサイエンス・コンサルティング、2026年度秋学期・全34頁）の分析コードおよびクライアント確認用試用版サンプルプログラム一式。
報告書の推定値・検証結果・試算は、このリポジトリのコードで再計算できる。

- 作成者：Mika Limonova（慶應義塾大学 経済学部）
- 想定クライアント：A銀行 リテール営業本部（授業課題）
- 報告書：『投信の相談を、お客さまが選んだ時に。——投信営業ナビ《キザシ》最終報告書』（2026年11月30日、全34頁）。報告書の付録Fのリンクは、数値を計算した版（commit）を指す

## クライアント確認用 試用版サンプルプログラム（`sample-apps/`）

A銀行ご担当者さまが導入後の業務導線・画面遷移を実機およびブラウザで確認できるよう、試用版デモ一式を同梱・公開している（詳細は [`sample-apps/README.md`](sample-apps/README.md)）。

- **統合配布ポータル（iOS / Android / Windows / Mac）**: https://mika-capital.github.io/kizashi-downloads/
- **ブラウザ即時試用**: [お客さま「いつ診断」](https://kizashi-mika.mklmnv.chatgpt.site/customer.html) ／ [支店担当者「今日の5件」](https://kizashi-mika.mklmnv.chatgpt.site/app?demo=1)

## このコードが答える問い

| 問い | 報告書 | スクリプト |
|---|---|---|
| 記録の時期で保有率はどれほど違い、属性の見かけの差はどれだけ時期の偏りか | 第1章（1.1〜1.4） | `R/01_roster_analysis.R`、`R/03_robustness.R` |
| ロジットモデルの推定と、時期補正・年齢非使用名簿による捕捉力・安定性 | 3.1〜3.4 | `R/01_roster_analysis.R`、`R/03_robustness.R`、`R/05_model_details.R` |
| お客さまが選ぶ「その時」は年に何回あり、上乗せ手数料はいくらか | 3.5〜3.7 | `R/02_operations.R`、`R/04_planning.R` |
| 導入と運用の費用（単価は公開資料）を、どの予約率なら回収できるか | 3.7、4.4 | `R/04_planning.R` |
| 試行の設計で、どの大きさの差を見分けられるか。聞く経路ごとの人数と、「答えない」割合を測る精度 | 3.8、付録D | `R/04_planning.R` |
| 保有者と未保有者は各項目でどう違い、推定したロジットモデルはどんな係数で、後続の記録でどれだけ並べられるか | 付録A・B | `R/05_model_details.R` |

## 必要なもの

- R（標準パッケージのみ。確認環境 R 4.3.3）。UTF-8 のロケールで実行する。
- 授業で配布された `Bank_marketing_training_001.csv`（このリポジトリには含めない。`data/README.md` を参照）。
- 任意：Python 3 と numpy・pandas・scipy（独立実装による照合に使う）。

## 実行

```sh
# 1. 配布CSVを data/ に置き、同じファイルか確かめる（data/README.md）
# 2. 分析一式（約4分）。結果は results/ に保存される
Rscript --vanilla run_all.R data/Bank_marketing_training_001.csv results
# 3. 報告書の数値（expected/）との照合
Rscript --vanilla tests/verify_outputs.R results
# 4. 独立したPython実装との照合（任意）
python3 tests/check_with_python.py data/Bank_marketing_training_001.csv \
  --compare-r results/bank/forward_totals.csv --output results/python_check.json
```

RStudio では `run_all.R` を開いて **Source** を押し、コンソールで `run_all(file.choose())` を実行する。
UTF-8 以外のロケールでは日本語のコメントを読めないため、実行前に停止して理由を表示する。macOS の端末と RStudio は通常 UTF-8 なので
そのまま動く。Linux の C ロケールでは、コマンドの先頭に `LANG=C.UTF-8` を付ける（macOS には `C.UTF-8` がない場合があるため、
macOS で指定するなら `LANG=ja_JP.UTF-8`）。

## 構成

```
kizashi-analysis/
├─ run_all.R                  実行の入口（五つの分析を順に実行）
├─ R/
│  ├─ 01_roster_analysis.R    データ点検、同じ時期で比べた比、名簿、前向き検証（発表時の計算をそのまま保持）
│  ├─ 02_operations.R         会場の匿名集計、発表時の収支試算（発表時の計算をそのまま保持）
│  ├─ 03_robustness.R         三つの名簿の比較、復元抽出による不確かさと安定性、接触回数、区間別の年齢構成
│  ├─ 04_planning.R           キザシの試算と、外部調査で裏付けられる「その時」（七つの場面。会場の値は比較）、感度、費用と回収に必要な予約率の上昇、検出力、聞く経路
│  └─ 05_model_details.R      記述統計、推定したロジットモデルの係数、後続記録での AUC
├─ inputs/
│  ├─ assumptions.csv         試算・検出力の前提（値・種類・出所。場面を選ぶ割合の外部調査を含む）。報告書の付録C
│  └─ practice_counts.csv     2026年11月11日の会場の匿名集計（場面×回答の件数、登録の組み合わせの頻度、場面ごとの登録人数だけ。試算には使わず比較に使う）
├─ expected/                  報告書の数値（照合用の参照出力）
├─ tests/
│  ├─ verify_outputs.R        results/ と expected/ の照合、本文の主要な数値の確認
│  └─ check_with_python.py    前向き検証の独立実装
├─ docs/
│  ├─ report_map.md           報告書の図表・数値と出力ファイルの対応、列の定義
│  ├─ methods.md              方法の要約（推定、名簿、検証、不確かさ、試算、検出力）
│  ├─ branch_review_template.csv  試行で支店が毎月提出する記録の書式
│  └─ CHANGELOG.md            変更の記録
├─ sample-apps/               クライアント向け試用版サンプルプログラム（iOS/Android/Win/Mac/Web、ポータル、ソース）
└─ data/README.md             配布CSVの置き方と SHA-256
```

## 出力

`run_all.R` は五つのフォルダーに UTF-8 の CSV を書き出す。個人別の名簿や行別の点数は出力しない。

| フォルダー | 内容 |
|---|---|
| `results/bank/` | データ点検、20区間の保有率、同じ時期で比べた比、名簿の入れ替わり、前向き検証（発表時の分析） |
| `results/operations/` | 会場の六場面と最終登録、発表時の収支試算と感度表 |
| `results/robustness/` | 三つの名簿の構成・選定率・入れ替わり、前向き検証の差と95%区間、名簿の安定性、接触回数、区間別の年齢構成 |
| `results/planning/` | 外部調査で裏付けられる「その時」（七つの場面）、キザシの試算との照合、答えない割合×予約率の感度、導入と運用の費用と回収に必要な予約率の上昇、月別の件数、検出力（控えめな見方と、キザシの試算どおりの場合）、聞く経路ごとの人数 |
| `results/model/` | 保有者と未保有者の記述統計、三つのモデルの係数・標準誤差・オッズ比、当てはまり、時期の効果、後続記録の AUC・AR |

列の定義と、報告書のどの図表に使ったかは `docs/report_map.md` にある。率は、列名に `pct` があるもの以外は 0〜1 で表す。

## 前提を変えて再計算する

試算と検出力の前提は `inputs/assumptions.csv` にまとめた。`kind` 列は値の種類（外部資料・外部資料から算出・外部資料を参考・
発表資料の前提・提案・見積もりなど）、`source` 列は出所・算出の式と置き換え方を示す（置き値にはすべて出所か内訳を付けた）。
「外部資料から算出」の値（満期の回数、相続人、初任給・退職金の対象、人件費、対照群の購入率など）は、`tests/verify_outputs.R` が
`source` 列に書いた公開資料の数値から計算し直して照合する。試行の実測値が得られたら、この表の値だけを書き換えて `run_all.R` を再実行する。
`expected/` は報告書時点の値なので、前提を変えた場合は `verify_outputs.R` の照合が一致しなくなる（意図どおり）。

## 行内データに置き換えるとき

- 授業データには記録日がないため、配布時の行順を2,250件ずつ20区間に分けて時期の代わりに使っている。
  行内データでは、`R/01_roster_analysis.R` の `block`（および `R/03_robustness.R` の `prepare_bank()`）を記録月などに置き換える。
- 乱数の種は `20261125` に固定している。復元抽出の回数は `run_all()` の引数 `reps_forward`・`reps_roster` で変えられる。

## データと公開の扱い

- 授業配布のCSVは再配布しない。`.gitignore` で `data/*.csv` と `results/` を除外している。
- 会場の記録は匿名の集計だけを収めた。個人の回答の並びは含めていない。

## 生成AIの利用

分析コードの作成と照合に Codex（OpenAI）を、報告書のための追加分析（`R/03`〜`R/05`）、照合テスト、文書の整備に Claude（Anthropic）を用いた。
生成AIで作成した部分は、最終的にすべて作成者自身が内容を確認した。推定値・検証結果・試算はこのリポジトリのコードで再計算できる。
