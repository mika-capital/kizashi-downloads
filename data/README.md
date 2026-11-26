# data/

授業で配布されたデータをここに置く。このリポジトリには含めない（再配布しない）。

| 項目 | 値 |
|---|---|
| ファイル名 | `Bank_marketing_training_001.csv` |
| 形式 | CSV、文字コード CP932、45,000行・14列、配布時の行順のまま |
| SHA-256 | `0f44b580cdf8d5a73dfb1e9879c3dd618ba65c7899ae615450d45c314011f5ba` |

## 同じファイルか確かめる

```sh
# macOS
shasum -a 256 data/Bank_marketing_training_001.csv
# Linux
sha256sum data/Bank_marketing_training_001.csv
# Windows（PowerShell）
Get-FileHash data\Bank_marketing_training_001.csv -Algorithm SHA256
```

値が上と一致しない場合は、Excelなどで開いて保存し直していないか（文字コードや行順が変わる）を確かめる。

## 読み込み時の点検

`R/01_roster_analysis.R` の `read_course_data()` が、列名・行数（45,000）・列数（14）・空欄・IDの連番（TR00000001〜TR00045000）・
目的変数の符号を確かめ、条件を満たさない場合は分析を止める。

## 項目

| 列 | 内容 | 分析での扱い |
|---|---|---|
| ID | 顧客ID | 行順から記録区間（2,250件ずつ20区間）を作る |
| X1_age | 年齢 | 20代以下／30〜59歳／60歳以上（6項目・8項目版） |
| X2_job | 職種 | 試算で給与所得の割合を求めるときだけ使う |
| X3_marital | 配偶者有無 | 6項目・8項目版。「離婚」は元データで死別を含む |
| X4_salary | 所得 | 全版。「不明」は一つの区分 |
| X5_default | デフォルト履歴 | 使わない |
| X6_balance | 預金残高（円） | 全版。log(1＋残高) |
| X7_housing | 住宅ローン | 全版 |
| X8_loan | その他ローン | 全版 |
| X9_contact | 直近の連絡手段 | 8項目版のみ（メールかどうか） |
| X13_campaign | 今期の接触回数 | 8項目版のみ。接触回数の記述にも使う |
| X15_previous | 前期の接触回数 | 点検のみ |
| X16_toutcome | 定期預金有無 | 比較と試算。前期の接触の有無と5件を除いて一致する |
| X17_ioutcome | 投資信託有無 | 目的変数（記録時点の保有） |
