# 報告書の図表と出力ファイルの対応

報告書：『投信の相談を、お客さまが選んだ時に。——投信営業ナビ《キザシ》最終報告書』（2026年11月30日、32頁）。報告書の付録Fのリンクは、数値を計算した版（commit）を指す。
頁は報告書PDFの頁番号。出力はすべて `results/` 以下（照合用の参照値は `expected/` 以下、同じ構成）。

## 図表ごとの対応

| 頁 | 図表 | 内容 | 出力ファイル | 関数 |
|---|---|---|---|---|
| 2–3 | 要約 | 主要な数値（16倍、1,063人、7場面・年約1.9万件＝案内枠の11%、4,320万円＝キザシの試算（全店の案内18万件を本人が選んだ時に行い予約率8%→12%）、467万円＝外部調査で裏付けられる分（内数）、費用 初期1,043万円・毎年327万円（単価は公開資料）、回収に必要な予約率の上昇0.5pt（見込む4ptの約8.1分の1）、0.35〜1.06pt） | 下記の各ファイル、`planning/cost_summary.csv` | — |
| 5 | 図表1 | 今期の接触回数別の未保有者数と保有率、同じ時期で比べた比 | `robustness/contact_rates.csv`、`robustness/contact_mh.csv` | `contact_profile()` |
| 6 | 図表3 | 20区間の保有率 | `bank/period20.csv`、`bank/audit.csv` | `run_analysis()` |
| 6 | 図表4 | 区間別の60歳以上の割合 | `robustness/period_age.csv` | `period_age_profile()` |
| 6 | 点検表 | 記録数・不明件数・不一致件数 | `bank/audit.csv` | `run_analysis()` |
| 7 | 図表5・6 | 全体の比と同じ時期で比べた比（マンテル・ヘンツェル法） | `bank/mh_risk_ratio.csv`、`robustness/contact_mh.csv`、`bank/audit.csv` | `mh_ratio()` |
| 8 | 図表7 | 発表の二つの問いと頑健性の確認R1〜R5（結果は各分析の出力を引用） | `robustness/roster_overlap3.csv`、`robustness/roster_stability.csv`、`bank/forward_totals.csv`、`robustness/forward_bootstrap.csv`、`planning/moment_supply.csv`、`planning/pilot_*.csv` | — |
| 10 | 図表10 | 三つの名簿の年齢層別選定率 | `robustness/roster_age_rates3.csv` | `roster_options()` |
| 10 | 図表11 | 三つの名簿の構成 | `robustness/roster_profile3.csv`、`robustness/roster_overlap3.csv` | `roster_options()` |
| 11 | 図表12 | 後続記録で見つけた保有者の差と95%区間 | `bank/forward_totals.csv`、`robustness/forward_bootstrap.csv` | `validate_forward()`、`forward_bootstrap()` |
| 11 | 図表13 | 名簿の安定性（推定し直しのばらつき）と時期補正による入れ替わり | `robustness/roster_stability.csv` | `roster_stability()` |
| 12 | 図表14 | 三つの名簿の評価 | `bank/forward_totals.csv`、`robustness/*`、`bank/period_sensitivity.csv` | — |
| 12 | 本文 | 入れ替わる層での予約率比較の検出力 | `planning/roster_test_power.csv` | `roster_test_power()` |
| 13 | 図表15・16 | 会場の六場面と最終登録 | `operations/practice_scenes.csv`、`operations/practice_overview.csv` | `practice_summary()` |
| 14 | 図表17 | 七つの場面ごとの当てはまる割合・時期が分かる割合・年の回数・外部調査の割合と、外部調査で裏付けられる案内（年19,459件、案内枠の10.8%）。注に満期・賞与・NISAの登録者1人あたり（外部調査2.41回、会場の5人1.86回） | `planning/moment_supply.csv`、`planning/economics_reconcile.csv`、`inputs/assumptions.csv` | `moment_supply()` |
| 14 | 図表18 | 月別の、外部調査で裏付けられる案内（1支店、回答率19%） | `planning/monthly_load.csv` | `monthly_load()` |
| 15 | 図表19 | 4,320万円の計算（キザシの試算：全店の案内18万件を本人が選んだ時に行い、予約率が8%から12%に上がる場合） | `operations/economics_base.csv` | `economics()` |
| 15 | 図表20 | 予約率12・16・20%ごとの増収：キザシの試算（4,320万・8,640万・12,960万円）と、そのうち外部調査で裏付けられる分（467万・934万・1,401万円） | `planning/economics_response_grid.csv`、`planning/economics_reconcile.csv` | `economics_v2()` |
| 15 | 本文 | 裏付けのある分が費用（年536万円）に占める割合（約87%）、残りの約89%の案内は本人が選んだ時に行う分。回答率はアプリ内アンケートの中央値（19%） | `planning/economics_reconcile.csv`、`planning/cost_summary.csv` | `economics_v2()`、`adoption_cost()` |
| 14–15 | 本文 | 回答率と裏付けのある案内の件数（回答率31.5%以上で同じ。基準の19%では NISA・こどもNISA・初任給が回答率で頭打ち） | `planning/economics_needed.csv`（`response_floor`）、`planning/economics_response_grid.csv` | `moment_supply()`、`economics_v2()` |
| 16 | 図表21 | 検証設計ごとの見分けられる差と想定効果（外部調査で裏付けられる案内だけで見た控えめな値）、見分けるのに必要な予約率と3か月後の保有率。本文にキザシの試算どおりの効果（6か月で約3.3pt） | `planning/pilot_mde.csv`、`planning/pilot_expected_effects.csv`、`planning/pilot_base_case.csv`、`planning/pilot_response_precision.csv`、`planning/pilot_thresholds.csv` | `pilot_power()` |
| 19 | 図表23の注・図表25 | 対照比較で測る効果（キザシ全体）と、設計の前提にした裏付けのある分（年467万円）、年あたりの費用（536万円） | `planning/economics_reconcile.csv`、`planning/cost_summary.csv` | `economics_v2()`、`adoption_cost()` |
| 20 | 図表27 | トレードオフの根拠の数値 | `planning/economics_checks.csv` ほか | — |
| 20 | 図表28 | 導入と運用の費用：項目別の初期・毎年の金額（単価は公開資料、量は本提案の見積もり） | `planning/cost_items.csv` | `adoption_cost()` |
| 20 | 本文 | 回収の条件（年あたりの費用、予約率1ptあたりの上乗せ手数料、回収に必要な上昇0.5ptと見込む上昇4ptの比、3年で割った場合の0.62pt、開発費を半分〜2倍にした場合、キザシの試算での回収期間、裏付けのある分が費用に占める割合、参考として裏付けのある案内だけで回収できる予約率） | `planning/cost_summary.csv`、`planning/cost_sensitivity.csv` | `adoption_cost()` |
| 23 | 付表A-2 | 保有者と未保有者の各項目の構成比と保有率 | `model/holder_profile.csv` | `holder_profile()` |
| 23 | 付図A-1 | 預金残高の分布（10・25・50・75・90%点、平均） | `model/balance_quantiles.csv` | `holder_profile()` |
| 24 | 付表B-1 | 片方の名簿だけが選んだ記録の比較 | `robustness/forward_compare.csv` | `forward_compare()` |
| 24 | 付表B-2 | 推定時の区間数を変えたときの入れ替わり | `bank/period_sensitivity.csv` | `run_analysis()` |
| 25 | 付表B-3・B-4 | 推奨モデルの係数・標準誤差・z値・p値・オッズ比・95%区間、三つのモデルのオッズ比 | `model/model_coefficients.csv` | `model_estimates()` |
| 26 | 付図B-1 | 記録区間の固定効果（区間1＝1のオッズ比） | `model/model_period_effects.csv` | `model_estimates()` |
| 26 | 付表B-5 | 当てはまり（対数尤度・AIC・McFadden R²）と後続記録のAUC・AR | `model/model_fit.csv`、`model/forward_auc.csv` | `model_estimates()`、`forward_auc()` |
| 27–28 | 付表C-1〜C-3 | 前提の一覧と、すべての値の出所・求め方 | `inputs/assumptions.csv`（入力。`source` 列）、算出の照合は `tests/verify_outputs.R` | `read_assumptions()` |
| 29 | 付表D-2 | 聞く場面と経路：満期の手続きで聞く方（4か月で約169人）とアプリ・メールで聞く方（約3,011人）、回答率の精度 | `planning/pilot_invitation.csv` | `pilot_power()` |

図表2・8・9・22〜24・26・29、付表A-1・D-1・E-1 は、分析の出力ではなく設計・計画・記録の表である（図表23の注と図表25は費用の試算を引用する）。

## 列の定義

### results/bank/（`R/01_roster_analysis.R`、発表時の分析）

| ファイル | 列 |
|---|---|
| `audit.csv` | `metric`・`value`。records、holders、nonholders、unknown_channel、unknown_income、history_disagreement（定期預金と前期接触の不一致）、nonholders_contacted_3plus、rate_contact1／3plus、first4500_rate／last4500_rate、last4500_share_age60／age30to59 |
| `period20.csv` | `block`（1〜20）、`records`、`holders`、`rate` |
| `mh_risk_ratio.csv` | `crude_rr`（全体の比）、`mh_rr`（同じ区間で比べた比）、`lower95`／`upper95`、`usable_blocks`、`comparison` |
| `roster.csv` | `version`、`slots`、`common`、`left`（補正前だけ）、`entered`（補正後だけ） |
| `roster_profile.csv` | `version`、`group`（common／left／entered）、`records`、`age30to59_share`、`high_income_share`、`balance_median_yen` |
| `forward_windows.csv` | `version`、`train_end`、`share`、`selected`、`unadjusted`、`adjusted`、`diff`（後続4,500件ごと） |
| `forward_totals.csv` | 上記の4窓合計 |
| `model_comparison.csv` | 6項目版からの入れ替わりと、上位10%で見つけた保有者 |
| `age_selection.csv` | `version`、`age_band`、`eligible`、`selected`、`selected_pct`（%） |
| `period_sensitivity.csv` | `fit_blocks`（推定時の区間数）、`quota_blocks`（配分は20で固定）、`entered`、`entered_pct`（%） |

モデル名：`original8`（分析用8項目）、`initial6`（初回の案内で使える6項目）、`no_marital`（婚姻を除く5項目）、`no_age_marital`（年齢・婚姻を除く4項目＝推奨）。

### results/operations/（`R/02_operations.R`、発表時の試算）

| ファイル | 列 |
|---|---|
| `practice_scenes.csv` | `scene`、`n_same_people`、`yes`／`later`／`no`（人数）、`*_pct`（%） |
| `practice_overview.csv` | 回答者数、延べ回答、三種の回答の合計、登録人数、組み合わせの種類 |
| `economics_base.csv` | 旧方式・新方式・増分の案内・予約・初回購入者・購入額・販売手数料（円） |
| `economics_sensitivity.csv` | 発表時の感度表（`utilisation`×`purchase_per_booking`、円と万円） |
| `economics_thresholds.csv` | 発表時の損益分岐など |

### results/robustness/（`R/03_robustness.R`）

| ファイル | 列 |
|---|---|
| `roster_profile3.csv` | 名簿（current6／adjusted6／adjusted4）ごとの年齢構成・所得「高」・預金残高中央値・ローン |
| `roster_age_rates3.csv` | 名簿×年齢層の `eligible`、`selected`、`selected_pct`（%） |
| `roster_overlap3.csv` | 名簿の組ごとの `common`、`left`、`entered`、`entered_pct`（%）、入れ替わる層の年齢構成 |
| `forward_compare.csv` | 選定率×名簿の組ごとの保有者数、差、片方だけが選んだ記録の件数と保有者、近似95%区間 |
| `forward_bootstrap.csv` | 区間内の復元抽出（既定1,000回）による差の平均と95%区間、`share_positive` |
| `roster_stability.csv` | 復元抽出（既定200回）で推定し直したときの入れ替わり人数の中央値と95%範囲 |
| `contact_rates.csv`・`contact_mh.csv` | 今期の接触回数別の保有率、3回以上／1回の比 |
| `period_age.csv` | 区間別の保有率と年齢構成 |

### results/planning/（`R/04_planning.R`）

| ファイル | 列 |
|---|---|
| `moment_supply.csv` | 七つの場面ごとの `applies_to`・`applies_share`（当てはまる割合）、`timing_from`・`observable_share`（時期が分かる割合）、`times_per_year`、`external_share`（当てはまる人のうちその場面で投資を考える人の割合。外部調査）、`response_base`、`asked_at_venue`（会場でも聞いた三つの場面）、`chosen_share`（登録者の中の割合＝`external_share`÷`response_base`）、`registered_share`・`registered_people`（最後に登録した5人の割合。比較）、`venue_yes_share`・`venue_people`（「聞きたい」を選んだ7人の割合。比較）、`moments_per_registrant`・`moments_venue_registered`・`moments_venue_yes`・`moments_upper`、`backed_calls_per_nonholder`・`backed_calls_per_year`（外部調査で裏付けられる案内）、合計（`total_per_registrant`、三つの場面の `total_per_registrant_core`・`total_venue_registered`・`total_venue_yes`、`total_backed_calls` ほか） |
| `economics_reconcile.csv` | キザシの試算（4,320万円）、未保有者1人あたりの年間案内、外部調査で裏付けられる案内の件数・案内枠に占める割合・上乗せ手数料（内数）、満期・賞与・NISAの登録者1人あたりの回数（外部調査と会場の5人） |
| `economics_response_grid.csv` | `response`×`booking_at_moment` の `moment_calls`、`coverage_of_slots`、`delta_fee_yen`／`delta_fee_manyen` |
| `economics_needed.csv` | 予約率ごとの、全員が答えた場合の裏付けのある分の上乗せと、件数が減り始める回答率（`response_floor`、外部調査の最大値31.5%） |
| `economics_checks.csv` | 年間案内枠、1人あたり案内回数、前提が含む年間初回購入率、預金スプレッドとの比較 |
| `monthly_load.csv` | 回答率（基準19%・高36%・全員）ごとの、外部調査で裏付けられる案内の月別件数（1支店）と案内枠。回答率が場面の外部調査の割合以上なら、その場面の件数は同じ |
| `pilot_expected_effects.csv` | 回答率×予約率ごとの想定効果（聞いた方あたり、外部調査で裏付けられる案内だけで見た控えめな値）。`purchase_effect_6m` は初回購入の増加、`itt_effect_6m`／`itt_effect_12m` は主指標（購入から3か月後も保有している初回購入）の増加＝購入の増加×`hold_3m` |
| `pilot_base_case.csv` | 参考：キザシの試算どおり（聞いた方への案内がすべて本人が選んだ時、`calls_per_nonholder_year`＝年4.53回）の想定効果（予約率12・16・20%、6・12か月） |
| `pilot_mde.csv` | 設計ごとの見分けられる最小の差（`horizon_months`、`baseline`、`icc`） |
| `pilot_response_precision.csv` | 8支店で聞いた人数（列名 `invited`）での回答率の95%区間の半幅 |
| `pilot_thresholds.csv` | 全店・2割対照・12か月の設計で、対照群の基準値ごとの `mde`、効果を見分けるのに必要な予約率（`booking_needed`、3か月後の保有は `hold_3m`）、予約率16%のときに必要な3か月後の保有率（`hold_needed_at_2x`） |
| `roster_test_power.csv` | 入れ替わる層に一度ずつ案内したときに見分けられる予約率の差 |
| `pilot_invitation.csv` | 聞く経路（`channel`、`population`）ごとの人数（`people`）、回答率の基準値、回答率の95%区間の半幅（`half_width_95`）。満期の手続きで聞くのは運用期間に満期が来る方だけで、どちらの経路でも答えない選択ができる |
| `cost_items.csv` | 導入と運用の費用（単価は公開資料、量は本提案の見積もり）：`item`、`timing`（初期／毎年）、`basis`（計算の内訳）、`yen`、`manyen` |
| `cost_summary.csv` | `metric`・`value`・`unit`。初期費用、毎年の費用、回収期間、年あたりの費用、予約率1pt上昇あたりの上乗せ手数料（全店18万件）、費用を回収できる予約率の上昇幅（pt）とその水準、毎年の費用だけを賄う上昇幅、見込む上昇（4pt）と回収に必要な上昇の比、キザシの試算で初期費用を回収する期間、外部調査で裏付けられる案内の件数・上乗せ手数料・費用に占める割合・予約率12・16・20%での差し引き、参考として裏付けのある案内だけで回収できる予約率とその倍率、毎年の費用だけを賄う予約率 |
| `cost_sensitivity.csv` | 開発費の倍率（0.5・1・2）×初期費用を割り振る年数（3・5年）ごとの初期費用、毎年の費用、年あたりの費用、裏付けのある案内だけで回収できる予約率（`breakeven_booking`）、回収に必要な予約率の上昇幅（全店18万件、`breakeven_bank_uplift_pt`） |

### results/model/（`R/05_model_details.R`）

| ファイル | 列 |
|---|---|
| `holder_profile.csv` | 項目（`field`、`field_label`）×区分（`category`）ごとの `holders`、`nonholders`、`holder_share`／`nonholder_share`（各群の中での構成比）、`holding_rate`（区分の中の保有率） |
| `balance_quantiles.csv` | 保有者・未保有者・全体の預金残高の `mean_yen`、`zero_share`、10・25・50・75・90%点（R の type 7） |
| `model_coefficients.csv` | 名簿（`roster`）×説明変数（`term`、`label`、`reference`＝比べる基準）の `estimate`、`se`、`z`、`p_value`、`odds_ratio`、`or_lower95`／`or_upper95`。全45,000件で推定（名簿の点数と同じ推定で、点数の一致を確かめてから出力） |
| `model_period_effects.csv` | 時期補正の2モデルの記録区間の係数（区間1＝0）、標準誤差、オッズ比 |
| `model_fit.csv` | 係数の数（うち区間）、対数尤度、AIC、切片だけのモデルと比べた McFadden R²、時期だけのモデルの対数尤度と、そこからの改善 |
| `forward_auc.csv` | 前向き検証の各窓と4窓の合計で、同じ記録区間の中の保有者と未保有者の組だけを数えた AUC と AR（＝2×AUC−1） |
