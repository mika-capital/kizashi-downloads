# 報告書の図表と出力ファイルの対応

報告書：『投信の相談を、お客さまが選んだ時に。——投信営業ナビ《キザシ》最終報告書』（2026年11月30日、32頁）。報告書の付録Fのリンクは、数値を計算した版（commit）を指す。
頁は報告書PDFの頁番号。出力はすべて `results/` 以下（照合用の参照値は `expected/` 以下、同じ構成）。

## 図表ごとの対応

| 頁 | 図表 | 内容 | 出力ファイル | 関数 |
|---|---|---|---|---|
| 2–3 | 要約 | 主要な数値（16倍、1,063人、7場面で年約2.0万回の「その時」、4,104万円＝キザシの試算（答えた方の案内を本人が選んだ時に行い予約率8%→12%。答えない方5%は現行のまま）、投信の購入額の増加27.4億円（新たに投信を始める方2,736人）、初期費用の回収3.3か月、費用 初期1,043万円・毎年327万円（単価は公開資料）、回収に必要な予約率の上昇0.52pt（見込む4ptの約7.7分の1）、8支店のお客さま単位で見分けられる差1.39ptと試算どおりの効果3.1pt、全店12か月0.96pt（試算の6分の1でも見分けられる）、答えない割合の精度±1.7pt以内） | 下記の各ファイル、`planning/economics_kizashi.csv`、`planning/cost_summary.csv`、`planning/pilot_mde.csv`、`planning/pilot_base_case.csv` | — |
| 5 | 図表1 | 今期の接触回数別の未保有者数と保有率、同じ時期で比べた比 | `robustness/contact_rates.csv`、`robustness/contact_mh.csv` | `contact_profile()` |
| 6 | 図表3 | 20区間の保有率 | `bank/period20.csv`、`bank/audit.csv` | `run_analysis()` |
| 6 | 図表4 | 区間別の60歳以上の割合 | `robustness/period_age.csv` | `period_age_profile()` |
| 6 | 点検表・方針 | 記録数・不明件数・不一致件数。記録順を時期の代わりに使う根拠（連絡手段「不明」の97%が最初の6区間） | `bank/audit.csv` | `run_analysis()` |
| 7 | 図表5・6 | 全体の比と同じ時期で比べた比（マンテル・ヘンツェル法） | `bank/mh_risk_ratio.csv`、`robustness/contact_mh.csv`、`bank/audit.csv` | `mh_ratio()` |
| 8 | 図表7 | 発表の二つの問いと頑健性の確認R1〜R5（結果は各分析の出力を引用） | `robustness/roster_overlap3.csv`、`robustness/roster_stability.csv`、`bank/forward_totals.csv`、`robustness/forward_bootstrap.csv`、`planning/moment_supply.csv`、`planning/pilot_*.csv` | — |
| 10 | 図表10 | 三つの名簿の年齢層別選定率 | `robustness/roster_age_rates3.csv` | `roster_options()` |
| 10 | 図表11 | 三つの名簿の構成 | `robustness/roster_profile3.csv`、`robustness/roster_overlap3.csv` | `roster_options()` |
| 11 | 図表12 | 後続記録で見つけた保有者の差と95%区間 | `bank/forward_totals.csv`、`robustness/forward_bootstrap.csv` | `validate_forward()`、`forward_bootstrap()` |
| 11 | 図表13 | 名簿の安定性（推定し直しのばらつき）と時期補正による入れ替わり | `robustness/roster_stability.csv` | `roster_stability()` |
| 12 | 図表14 | 三つの名簿の評価 | `bank/forward_totals.csv`、`robustness/*`、`bank/period_sensitivity.csv` | — |
| 12 | 本文 | 入れ替わる層での予約率比較の検出力 | `planning/roster_test_power.csv` | `roster_test_power()` |
| 13 | 図表15・16 | 会場の六場面と最終登録 | `operations/practice_scenes.csv`、`operations/practice_overview.csv` | `practice_summary()` |
| 14 | 図表17 | 七つの場面ごとの当てはまる割合・時期が分かる割合・年の回数・外部調査の割合と、外部調査で裏付けられる案内（年20,189件、案内枠の11.2%）。注に、件数が減り始める答えない割合（68.5%）、答えない方が投資を考える方にも同じ割合でいる場合（年19,179件）、会場の登録（7人中5・4・3人） | `planning/moment_supply.csv`、`planning/economics_reconcile.csv`、`inputs/assumptions.csv` | `moment_supply()` |
| 14 | 図表18 | 月別の、投資を考える「その時」の案内（1支店。答えない割合が68.5%以下なら同じ） | `planning/monthly_load.csv` | `monthly_load()` |
| 15 | 本文・図表19 | 4,104万円の計算（キザシの試算：答えた方の案内（年17.1万件）を本人が選んだ時に行い、予約率が8%から12%に上がる場合）。全員が答えた場合の4,320万円（発表時の試算） | `planning/economics_kizashi.csv`、`planning/economics_reconcile.csv`、`operations/economics_base.csv` | `economics_v2()`、`economics()` |
| 15 | 図表20 | 試算の前提と裏付け：本人が選んだ時の予約率（1.5倍。事例のみずほ1.6〜3.5倍・BIT約4.4倍より控えめ）、予約後の購入率・初回購入額・販売手数料率・いつ診断に答える割合・投資を考える人の割合と、その出所 | `inputs/assumptions.csv`、`planning/economics_kizashi.csv`、`planning/moment_supply.csv` | `read_assumptions()`、`economics_v2()` |
| 15 | 図表21 | 予約率12・16・20%ごとの増収：キザシの試算（4,104万・8,208万・12,312万円）と、費用（年536万円）を引いた増収（3,568万・7,672万・11,776万円） | `planning/economics_kizashi.csv`、`planning/cost_summary.csv` | `economics_v2()`、`adoption_cost()` |
| 14 | 注 | 答えない割合と、外部調査で意向を確かめた「その時」の件数（答えない割合が68.5%以下なら同じ）、答えない方が同じ割合でいる場合（19,179件） | `planning/economics_needed.csv`（`decline_limit`）、`planning/economics_decline_grid.csv`、`planning/moment_supply.csv` | `moment_supply()`、`economics_v2()` |
| 16 | 図表22 | 検証設計ごとの見分けられる差（点・線）、キザシの試算どおりの効果（◆：6か月3.1pt、12か月6.2pt）、外部調査で意向を確かめた場面の分だけで見た効果（帯）。本文に、お客さま単位なら8支店で1.39pt、全店12か月で0.96pt（試算の6分の1でも見分けられる） | `planning/pilot_mde.csv`、`planning/pilot_expected_effects.csv`、`planning/pilot_base_case.csv`、`planning/pilot_decline_precision.csv`、`planning/pilot_thresholds.csv` | `pilot_power()` |
| 19 | 図表24の注・図表26 | 対照比較で測る効果（キザシ全体。試算の6分の1でも見分けられる）、年あたりの費用（536万円） | `planning/pilot_base_case.csv`、`planning/pilot_mde.csv`、`planning/cost_summary.csv` | `pilot_power()`、`adoption_cost()` |
| 20 | 図表28 | トレードオフの根拠の数値 | `planning/economics_checks.csv` ほか | — |
| 20 | 図表29 | 導入と運用の費用：項目別の初期・毎年の金額（単価は公開資料、量は本提案の見積もり） | `planning/cost_items.csv` | `adoption_cost()` |
| 20 | 本文 | 回収の条件（年あたりの費用、本人が選んだ時の予約率1ptあたりの上乗せ手数料1,026万円、回収に必要な上昇0.52ptと見込む上昇4ptの比、3年で割った場合の0.66pt、開発費を半分〜2倍にした場合、キザシの試算での回収期間3.3か月、最も控えめに外部調査で意向を確かめた7場面だけで見た場合に費用の約9割） | `planning/cost_summary.csv`、`planning/cost_sensitivity.csv` | `adoption_cost()` |
| 23 | 付表A-2 | 保有者と未保有者の各項目の構成比と保有率 | `model/holder_profile.csv` | `holder_profile()` |
| 23 | 付図A-1 | 預金残高の分布（10・25・50・75・90%点、平均） | `model/balance_quantiles.csv` | `holder_profile()` |
| 24 | 付表B-1 | 片方の名簿だけが選んだ記録の比較 | `robustness/forward_compare.csv` | `forward_compare()` |
| 24 | 付表B-2 | 推定時の区間数を変えたときの入れ替わり | `bank/period_sensitivity.csv` | `run_analysis()` |
| 25 | 付表B-3・B-4 | 推奨モデルの係数・標準誤差・z値・p値・オッズ比・95%区間、三つのモデルのオッズ比 | `model/model_coefficients.csv` | `model_estimates()` |
| 26 | 付図B-1 | 記録区間の固定効果（区間1＝1のオッズ比） | `model/model_period_effects.csv` | `model_estimates()` |
| 26 | 付表B-5 | 当てはまり（対数尤度・AIC・McFadden R²）と後続記録のAUC・AR | `model/model_fit.csv`、`model/forward_auc.csv` | `model_estimates()`、`forward_auc()` |
| 27–28 | 付表C-1〜C-3 | 前提の一覧と、すべての値の出所・求め方 | `inputs/assumptions.csv`（入力。`source` 列）、算出の照合は `tests/verify_outputs.R` | `read_assumptions()` |
| 29 | 付表D-2 | 聞く場面と経路：満期の手続きで聞く方（4か月で約169人）とアプリ・メールで聞く方（約3,011人）、答えない割合の精度（どの値でも±7.5pt・±1.8pt以内） | `planning/pilot_invitation.csv` | `pilot_power()` |

図表2・8・9・23〜25・27・30、付表A-1・D-1・E-1 は、分析の出力ではなく設計・計画・記録の表である（図表24の注と図表26は費用と検出力の試算を引用する）。

## 列の定義

### results/bank/（`R/01_roster_analysis.R`、発表時の分析）

| ファイル | 列 |
|---|---|
| `audit.csv` | `metric`・`value`。records、holders、nonholders、unknown_channel、unknown_channel_first6blocks_share（「不明」のうち最初の6区間にある割合）、unknown_channel_rate_first6blocks／after6blocks（最初の6区間とそれ以降の「不明」の割合）、unknown_income、history_disagreement（定期預金と前期接触の不一致）、nonholders_contacted_3plus、rate_contact1／3plus、first4500_rate／last4500_rate、last4500_share_age60／age30to59 |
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
| `moment_supply.csv` | 七つの場面ごとの `applies_to`・`applies_share`（当てはまる割合）、`timing_from`・`observable_share`（時期が分かる割合）、`times_per_year`、`external_share`（当てはまる人のうちその場面で投資を考える人の割合。外部調査）、`decline_ref`（答えない割合の参考値）・`answer_share`（答える割合＝1−答えない割合）、`asked_at_venue`（会場でも聞いた三つの場面）、`chosen_share`（登録者の中の割合＝`external_share`÷`answer_share`、上限1）、`registered_share`・`registered_people`（最後に登録した5人の割合。比較）、`venue_yes_share`・`venue_people`（「聞きたい」を選んだ7人の割合。比較）、`moments_per_registrant`・`moments_venue_registered`・`moments_venue_yes`・`moments_upper`、`backed_calls_per_nonholder`・`backed_calls_per_year`（外部調査で裏付けられる案内）、`backed_calls_if_decline_even`（控えめな確認：答えない方が投資を考える方にも同じ割合でいる場合）、合計（`total_per_registrant`、三つの場面の `total_per_registrant_core`・`total_venue_registered`・`total_venue_yes`、`total_backed_calls`・`total_backed_if_decline_even`）、`decline_limit`（件数が減り始める答えない割合） |
| `economics_kizashi.csv` | 予約率12・16・20%ごとのキザシの試算の内訳：年間の案内、答える割合、本人が選んだ時に行う案内、現行の予約・初回購入・購入額・販売手数料と、その増分（`fee_increase_manyen`）、全員が答えた場合の増分（`fee_if_all_answer_manyen`） |
| `economics_reconcile.csv` | キザシの試算（4,104万円）、参考：全員が答えた場合（発表時の試算4,320万円）、未保有者1人あたりの年間案内、外部調査で裏付けられる案内の件数・案内枠に占める割合・上乗せ手数料（内数）、件数が減り始める答えない割合、控えめな確認（答えない方が同じ割合でいる場合の件数）、満期・賞与・NISAの登録者1人あたりの回数（外部調査と会場の5人） |
| `economics_decline_grid.csv` | 答えない割合 `decline`（0〜95%の5%刻みと参考値・境）×`booking_at_moment` の `answer_share`、`moment_calls`、`coverage_of_slots`、`delta_fee_yen`／`delta_fee_manyen` |
| `economics_needed.csv` | 予約率ごとの、全員が答えた場合の裏付けのある分の上乗せ（`fee_if_all_answer_manyen`）と、件数が減り始める答えない割合（`decline_limit`＝1−外部調査の最大値31.5%） |
| `economics_checks.csv` | 年間案内枠、1人あたり案内回数、前提が含む年間初回購入率、預金スプレッドとの比較 |
| `monthly_load.csv` | 外部調査で裏付けられる案内の月別件数（1支店）と案内枠。答えない割合（`decline`）は参考値。68.5%以下なら件数は同じ |
| `pilot_expected_effects.csv` | 予約率ごとの想定効果（答えない割合は参考値。68.5%以下なら同じ）（聞いた方あたり、外部調査で裏付けられる案内だけで見た控えめな値）。`purchase_effect_6m` は初回購入の増加、`itt_effect_6m`／`itt_effect_12m` は主指標（購入から3か月後も保有している初回購入）の増加＝購入の増加×`hold_3m` |
| `pilot_base_case.csv` | 参考：キザシの試算どおり（答えた方（`answer_share`）の案内が本人が選んだ時、`calls_per_nonholder_year`＝年4.53回）の想定効果（予約率12・16・20%、6・12か月） |
| `pilot_mde.csv` | 設計ごとの見分けられる最小の差（`horizon_months`、`baseline`、`icc`） |
| `pilot_decline_precision.csv` | 8支店で聞いた人数（列名 `invited`）での答えない割合の95%区間の半幅。参考値と、幅が最も広くなる50%（どの値でもこの幅以内） |
| `pilot_thresholds.csv` | 全店・2割対照・12か月の設計で、対照群の基準値ごとの `mde`、効果を見分けるのに必要な予約率（`booking_needed`、3か月後の保有は `hold_3m`）、予約率16%のときに必要な3か月後の保有率（`hold_needed_at_2x`） |
| `roster_test_power.csv` | 入れ替わる層に一度ずつ案内したときに見分けられる予約率の差 |
| `pilot_invitation.csv` | 聞く経路（`channel`、`population`）ごとの人数（`people`）、答えない割合の95%区間の半幅（`half_width_95`。幅が最も広くなる `share_for_width`＝0.5で求め、どの値でもこの幅以内）。満期の手続きで聞くのは運用期間に満期が来る方だけで、どちらの経路でも答えない選択ができる |
| `cost_items.csv` | 導入と運用の費用（単価は公開資料、量は本提案の見積もり）：`item`、`timing`（初期／毎年）、`basis`（計算の内訳）、`yen`、`manyen` |
| `cost_summary.csv` | `metric`・`value`・`unit`。初期費用、毎年の費用、回収期間、年あたりの費用、予約率1pt上昇あたりの上乗せ手数料（本人が選んだ時の案内）、費用を回収できる予約率の上昇幅（pt）とその水準、毎年の費用だけを賄う上昇幅、見込む上昇（4pt）と回収に必要な上昇の比、キザシの試算で初期費用を回収する期間、外部調査で裏付けられる案内の件数・上乗せ手数料・費用に占める割合・予約率12・16・20%での差し引き、参考として裏付けのある案内だけで回収できる予約率とその倍率、毎年の費用だけを賄う予約率 |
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
