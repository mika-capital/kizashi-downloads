# 04　経営試算・費用と検証設計（最終報告書 3.5〜3.7・4.4 図表17〜22・29、付録C・D）
# 著者：Mika Limonova
# 入力：授業配布CSV（未保有者数と項目の構成比のみ使用）、inputs/assumptions.csv（前提・
#       外部資料の値と出所・算出の式の一覧）、inputs/practice_counts.csv（会場アンケート。比較用）。
# 追加パッケージは不要。数値の「種類」（外部資料・外部資料から算出・発表資料の前提・提案など）は
# assumptions.csv の kind 列で、出所と算出の式は source 列で管理し、本文の表示もこの列に合わせる。
#
# この章で答える問い
#   1. キザシは全店の案内（年18万件）のうち、いつ診断に答えた方の案内を本人が選んだ時に行う。答えない方の
#      案内は現行のまま（キザシの試算：答えない割合が参考値5%なら年4,104万円。全員が答えれば発表時の4,320万円）。
#      そのうち、外部調査で投資の意向を確かめられる場面（七つ）の案内は何件か（会場の結果とも比べる）。
#   2. キザシの試算と、外部調査で裏付けられる分の照合。
#   3. 答えない割合と予約率の組み合わせで、裏付けのある分の上乗せ手数料はいくらになるか（感度）。
#   4. 導入と運用の費用は、予約率が何pt上がれば回収できるか（見込む上昇4ptとの比較）。
#   5. 8支店の試行で、どの大きさの差なら見分けられるか（検出力。効果は裏付けのある分だけの
#      控えめな見方と、キザシの試算どおりの場合の二通り）。いつ診断は契約・満期の手続きの中で
#      必ず聞き（答えない選択もできる）、聞く経路ごとの人数と、答えない割合を測る精度も出す。
#
# いつ診断は手続きの中で必ず聞くため、回答率（アンケートに答えるかどうか）は置かない。置くのは
# 「答えない」を選ぶ割合（decline_ref、出所は assumptions.csv）だけで、答える割合＝1−答えない割合とする。

read_assumptions <- function(path) {
  a <- read.csv(path, fileEncoding = "UTF-8", stringsAsFactors = FALSE)
  stopifnot(identical(names(a)[1:3], c("parameter", "value", "unit")),
            !anyDuplicated(a$parameter), !anyNA(a$value))
  A <- setNames(as.numeric(a$value), a$parameter)
  stopifnot("decline_ref" %in% names(A), A[["decline_ref"]] >= 0, A[["decline_ref"]] < 1)
  c(A, answer_share = 1 - A[["decline_ref"]])
}

# 精度を最も広く見積もる割合。二項の分散 p(1−p) は p＝0.5 で最大になるため、答えない割合が
# どの値でも、95%区間の半幅はこの値で求めた幅を超えない。
WIDEST_SHARE <- 0.5

# 01　外部調査で裏付けられる「その時」（図表17） ---------------------------------
# キザシの試算は、全店の案内（年18万件）を本人が選んだ時に行う前提である。そのうち、外部調査で
# 投資の意向を確かめられる場面の案内を、場面ごとに
#   当てはまる人の割合 × 時期が分かる割合 × 年の回数 × その場面で投資を考える人の割合
# で積み上げる。外部調査の値（assumptions.csv の interest_*）は、当てはまる人全体のうち、その場面で
# 投資を考える人の割合である。いつ診断は手続きの中で全員に聞き、その場面で投資を考える方は
# 「答えない」を選ばずに場面を登録すると置く（答える割合＝1−答えない割合を上限とする）。
# 答えない割合が 1−（外部調査の割合の最大値）以下なら、件数は答えない割合によらない。
# 控えめな確認として、答えない方が投資を考える方にも同じ割合でいる場合の件数も出す。
# 登録者（答えた方）1人あたりの回数は、外部調査の割合 ÷ 答える割合（上限1）で求める。
# 11月11日の会場アンケート（授業の受講者7人で、銀行の顧客ではない）は人数が少ないため
# 試算には使わず、最後に登録した5人の割合（registered_share）と、六場面の質問で「聞きたい」を
# 選んだ7人の割合（venue_yes_share）を比較のために残す。
moment_supply <- function(bank, practice_csv, A) {
  d <- bank$d[bank$nonholder, ]
  counts <- read.csv(practice_csv, colClasses = "character", fileEncoding = "UTF-8")
  scene <- counts[counts$section == "scene", ]
  venue_people <- sum(as.numeric(scene$n[scene$item == "mature"]))
  yes_share <- function(item) {
    rows <- scene[scene$item == item, ]
    stopifnot(sum(as.numeric(rows$n)) == venue_people)
    as.numeric(rows$n[rows$category == "yes"]) / venue_people
  }
  patterns <- counts[counts$section == "registration", ]
  n_registered <- sum(as.numeric(patterns$category) * as.numeric(patterns$n))
  chosen <- counts[counts$section == "registered_scene", ]
  registered_share <- function(item) {
    k <- as.numeric(chosen$n[chosen$item == item])
    stopifnot(length(k) == 1L, k <= n_registered)
    k / n_registered
  }
  salaried <- c("02_管理職", "03_事務職", "04_技術職", "05_労務職", "06_サービス職")
  is_sal <- d$X2_job %in% salaried
  adult <- d$X1_age != "0_20歳未満"
  age_20_59 <- d$X1_age %in% c("1_20代", "2_30代", "3_40代", "4_50代")
  # 七つの場面。最初の三つ（満期・賞与・NISA）は11月11日の会場でも聞いた場面。
  # 当てはまる割合は授業データから求め、授業データにない出来事（賞与の有無・子ども・就職・定年・
  # 相続）は公的統計から求めた割合を掛ける（assumptions.csv。算出の式は source 列）。
  # 時期が分かる割合：いつ診断は既定で全員に聞く（答えない選択もできる）ため、賞与・初任給・
  # 退職金の時期は入金か本人の回答で分かる。相続だけは時期を予め答えられないため、相続した
  # 資金がA銀行に残り、手続きで分かる割合を掛ける。
  parts <- data.frame(
    moment = c("定期預金の満期", "賞与の入金", "NISA枠の年末案内", "こどもNISAの年間枠",
               "初任給の入金", "退職金の受け取り", "相続した資金の受け取り"),
    applies_to = c("記録上「定期預金あり」", "給与所得の職種×賞与のある事業所", "20歳以上",
                   "20〜59歳×児童のいる世帯÷20〜59歳人口",
                   "20代×その年に大学・大学院を出て働き始める割合",
                   "50代の給与所得×その年に60歳×60歳定年×退職給付制度あり",
                   "20歳以上×（死亡数×相続人÷20歳以上人口）"),
    timing_from = c("預金台帳の満期日", "入金、または本人の回答（夏・冬）", "制度の暦（11月）",
                    "制度の暦（1月）", "入金、または本人の回答（4月）", "本人の回答（退職の予定）",
                    "相続の手続き（資金がA銀行に残る場合）"),
    applies_share = c(mean(d$X16_toutcome == "1_有"), mean(is_sal) * A[["bonus_paid_share"]],
                      mean(adult),
                      mean(age_20_59) * A[["kids_households"]] / A[["pop_20_59"]],
                      mean(d$X1_age == "1_20代") * A[["first_job_share"]],
                      mean(is_sal & d$X1_age == "4_50代") * A[["retire_share"]] *
                        A[["retire_age60_share"]] * A[["retirement_plan_share"]],
                      mean(adult) * A[["deaths_per_year"]] * A[["heirs_per_death"]] / A[["pop_20plus"]]),
    observable_share = c(1, 1, 1, 1, 1, 1, A[["inheritance_observable"]]),
    times_per_year = c(A[["maturity_per_year"]], A[["bonus_per_year"]], A[["nisa_per_year"]],
                       A[["kids_nisa_per_year"]], A[["first_pay_per_year"]],
                       A[["retirement_per_year"]], A[["inheritance_per_year"]]),
    external_share = c(A[["interest_maturity"]], A[["interest_bonus"]], A[["interest_nisa"]],
                       A[["interest_kids_nisa"]], A[["interest_first_pay"]],
                       A[["interest_retirement"]], A[["interest_inheritance"]]),
    decline_ref = A[["decline_ref"]],
    answer_share = A[["answer_share"]],
    venue_yes_share = c(yes_share("mature"), yes_share("bonus"), yes_share("nisa"), NA, NA, NA, NA),
    venue_people = venue_people,
    registered_share = c(registered_share("mature"), registered_share("bonus"),
                         registered_share("nisa"), NA, NA, NA, NA),
    registered_people = n_registered,
    stringsAsFactors = FALSE)
  core <- seq_len(nrow(parts)) <= 3L
  parts$asked_at_venue <- core
  a <- A[["answer_share"]]
  parts$chosen_share <- pmin(1, parts$external_share / a)
  base <- with(parts, applies_share * observable_share * times_per_year)
  parts$moments_per_registrant <- base * parts$chosen_share       # 試算に使う値（答えた方1人あたり）
  parts$moments_venue_registered <- base * parts$registered_share # 参考：最後に登録した5人
  parts$moments_venue_yes <- base * parts$venue_yes_share         # 参考：会場の7人の「聞きたい」
  # 上限：当てはまる場面をすべての登録者が選ぶ場合
  parts$moments_upper <- base
  # 外部調査で裏付けられる「その時」の案内（未保有者1人あたり・年）。その場面で投資を考える方は
  # 答えると置き、答える割合を上限とする：当てはまる×時期×回数×min(答える割合, 外部調査)。
  parts$backed_calls_per_nonholder <- base * pmin(a, parts$external_share)
  parts$backed_calls_per_year <- nrow(d) * parts$backed_calls_per_nonholder
  # 控えめな確認：答えない方が、その場面で投資を考える方にも同じ割合でいる場合（年）。
  parts$backed_calls_if_decline_even <- nrow(d) * base * parts$external_share * a
  # 答える割合 a のときの登録者1人あたりの「その時」。登録者の中の割合は min(1, 外部調査の割合 ÷ a)。
  # 案内件数（未保有者 × a × この値）は、a が外部調査の割合以上なら a によらない
  # （答える方が増えても、増えるのはその場面を選ばない方）。
  per_moment_at <- function(a) base * pmin(1, parts$external_share / a)
  list(parts = parts, eligible = nrow(d),
       per_moment_at = per_moment_at,
       per_registrant_at = function(a) sum(per_moment_at(a)),
       answer_floor = max(parts$external_share),
       decline_limit = 1 - max(parts$external_share),
       backed_calls_if_decline_even = sum(parts$backed_calls_if_decline_even),
       per_registrant = sum(parts$moments_per_registrant),
       per_registrant_core = sum(parts$moments_per_registrant[core]),
       per_registrant_venue = sum(parts$moments_venue_registered[core]),
       per_respondent_venue_yes = sum(parts$moments_venue_yes[core]),
       per_registrant_upper = sum(parts$moments_upper),
       backed_calls = sum(parts$backed_calls_per_year))
}

# 02　試算の照合と感度（図表19〜21） ----------------------------------------------
economics_v2 <- function(A, supply) {
  slots <- A[["branches"]] * A[["calls_per_branch_month"]] * 12
  value_per_call <- function(b1) (b1 - A[["booking_current"]]) * A[["purchase_per_booking"]] *
    A[["ticket_yen"]] * A[["fee_rate"]]
  N <- supply$eligible
  e <- supply$per_registrant
  presented <- slots * value_per_call(A[["booking_kizashi"]])   # 発表時の試算（全員が答える場合）
  # キザシの試算：いつ診断に答えた方の案内を本人が選んだ時に行い、答えない方の案内は現行のままとする。
  kizashi <- presented * A[["answer_share"]]
  # 答えない割合は0〜95%を5%刻みに、参考値（decline_ref）と件数が減り始める境（decline_limit）を加える。
  dec <- sort(unique(round(c(seq(0, 0.95, by = 0.05), A[["decline_ref"]], supply$decline_limit), 6)))
  grid <- expand.grid(decline = dec,
                      booking_at_moment = c(A[["booking_kizashi"]], A[["booking_kizashi_2x"]],
                                            A[["booking_kizashi_25x"]]))
  grid$answer_share <- 1 - grid$decline
  grid$moment_calls <- N * grid$answer_share * vapply(grid$answer_share, supply$per_registrant_at, numeric(1))
  grid$coverage_of_slots <- pmin(grid$moment_calls, slots) / slots
  grid$delta_fee_yen <- pmin(grid$moment_calls, slots) * value_per_call(grid$booking_at_moment)
  grid$delta_fee_manyen <- grid$delta_fee_yen / 10000
  base_calls <- N * A[["answer_share"]] * e   # ＝ supply$backed_calls
  stopifnot(abs(base_calls - supply$backed_calls) < 1e-6 * supply$backed_calls)
  v12 <- value_per_call(A[["booking_kizashi"]])
  reconcile <- data.frame(
    step = c("キザシの試算：全店の案内18万件のうち、答えた方の案内を本人が選んだ時に行い、予約率8%→12%（答えない方は現行のまま、費用控除前）",
             "参考：全員が答えた場合（発表時の試算）",
             "未保有者1人あたりの年間案内（案内枠18万件÷未保有者）",
             "外部調査で裏付けられる『その時』の案内（年、七つの場面）",
             "同・案内枠18万件に占める割合",
             "同・上乗せ手数料（予約率12%、費用控除前。キザシの試算の内数）",
             "件数が減り始める答えない割合（1−外部調査の割合の最大値）",
             "控えめな確認：答えない方が投資を考える方にも同じ割合でいる場合の案内（年）",
             "参考：満期・賞与・NISAの登録者1人あたりの『その時』（年、外部調査から）",
             "参考：同・会場で登録した5人の割合から（年）"),
    value = c(kizashi / 10000, presented / 10000, slots / N, base_calls, 100 * base_calls / slots,
              base_calls * v12 / 10000, 100 * supply$decline_limit,
              supply$backed_calls_if_decline_even,
              supply$per_registrant_core, supply$per_registrant_venue),
    unit = c("万円/年", "万円/年", "回/人・年", "件/年", "%", "万円/年", "%", "件/年",
             "回/人・年", "回/人・年"))
  # キザシの試算の内訳（図表19）：予約率ごとに、本人が選んだ時に行う案内から販売手数料まで
  b3 <- c(A[["booking_kizashi"]], A[["booking_kizashi_2x"]], A[["booking_kizashi_25x"]])
  kz <- data.frame(booking_at_moment = b3, contacts_all = slots, answer_share = A[["answer_share"]],
                   contacts_chosen = slots * A[["answer_share"]])
  kz$bookings_current <- slots * A[["booking_current"]]
  kz$bookings_increase <- kz$contacts_chosen * (b3 - A[["booking_current"]])
  kz$buyers_current <- kz$bookings_current * A[["purchase_per_booking"]]
  kz$buyers_increase <- kz$bookings_increase * A[["purchase_per_booking"]]
  kz$purchases_current_yen <- kz$buyers_current * A[["ticket_yen"]]
  kz$purchases_increase_yen <- kz$buyers_increase * A[["ticket_yen"]]
  kz$fee_current_manyen <- kz$purchases_current_yen * A[["fee_rate"]] / 1e4
  kz$fee_increase_manyen <- kz$purchases_increase_yen * A[["fee_rate"]] / 1e4
  kz$fee_if_all_answer_manyen <- slots * value_per_call(b3) / 1e4
  stopifnot(abs(kz$fee_increase_manyen[1] - kizashi / 1e4) < 1e-6)
  # 答えない割合が decline_limit 以下なら「その時」の案内は変わらない。全員が答えた場合の上乗せと並べる。
  needed <- data.frame(
    booking_at_moment = c(A[["booking_kizashi"]], A[["booking_kizashi_2x"]],
                          A[["booking_kizashi_25x"]]),
    fee_if_all_answer_manyen = pmin(N * supply$per_registrant_at(1), slots) * value_per_call(
      c(A[["booking_kizashi"]], A[["booking_kizashi_2x"]], A[["booking_kizashi_25x"]])) / 10000,
    decline_limit = supply$decline_limit)
  checks <- data.frame(
    metric = c("年間案内枠", "未保有者1人あたりの年間案内", "発表資料の前提が含む年間の初回購入率",
               "案内1件の上乗せ手数料（予約率12%）", "預金100万円の預金スプレッド（年）",
               "販売手数料100万円分（一度きり）", "販売手数料が預金スプレッドの何年分か"),
    value = c(slots, slots / N, slots * A[["booking_current"]] * A[["purchase_per_booking"]] / N,
              value_per_call(A[["booking_kizashi"]]), 1e6 * A[["deposit_spread"]],
              1e6 * A[["fee_rate"]], A[["fee_rate"]] / A[["deposit_spread"]]),
    unit = c("件/年", "件/人・年", "割合", "円/件", "円/年", "円", "年"))
  list(economics_reconcile = reconcile, economics_kizashi = kz, economics_decline_grid = grid,
       economics_needed = needed, economics_checks = checks)
}

# 03　導入と運用の費用と、回収できる予約率（図表29） ----------------------------------
# 費用の値は、外部資料から求めた単価（開発の人月単価、保守の割合、人件費、償却年数）と、本提案の
# 見積もり（人月・研修時間・本部の人数）の積で、導入時の見積もりと行内の人件費で置き換える
# （assumptions.csv の source 列）。費用はキザシ全体（名簿の作り直し、いつ診断、今日の5件、停止の照合）にかかるため、
# 回収の条件は全店の案内（年18万件）の平均予約率の上昇幅で表す：
#   年あたりの費用（毎年の費用＋初期費用÷回収期間）÷（年間の案内枠×予約後の購入率×初回購入額×販売手数料率）
# これは回収に必要な上昇（損益分岐）で、見込む上昇（キザシの試算、8%→12%の4pt）とは別の値である。
# 見込む上昇が回収に必要な上昇の何倍か、外部調査で裏付けられる分だけで費用の何割を賄うか、
# 参考として裏付けのある案内だけで賄う場合の予約率も並べる。キザシの試算での回収期間も出す。
adoption_cost <- function(A, supply) {
  dev <- A[["dev_person_months"]] * A[["dev_cost_per_person_month"]]
  trainees <- A[["branches"]] * A[["training_staff_per_branch"]]
  items <- data.frame(
    item = c("開発（診断画面・名簿連携・停止の照合・試験）",
             "導入時の研修（全支店）", "保守・改修", "本部の運用（名簿・割付・集計・停止の照合）",
             "毎年の補講（異動・新任を含む）"),
    timing = c("初期", "初期", "毎年", "毎年", "毎年"),
    basis = c(sprintf("%g人月×%g万円", A[["dev_person_months"]], A[["dev_cost_per_person_month"]] / 1e4),
              sprintf("%g支店×%g人×%g時間×%s円", A[["branches"]], A[["training_staff_per_branch"]],
                      A[["training_hours"]], format(A[["staff_cost_per_hour"]], big.mark = ",")),
              sprintf("開発費の%g%%", 100 * A[["maintenance_rate"]]),
              sprintf("%g人×%g万円", A[["ops_fte"]], A[["ops_cost_per_fte_year"]] / 1e4),
              sprintf("%g支店×%g人×%g時間×%s円", A[["branches"]], A[["training_staff_per_branch"]],
                      A[["refresher_hours"]], format(A[["staff_cost_per_hour"]], big.mark = ","))),
    yen = c(dev, trainees * A[["training_hours"]] * A[["staff_cost_per_hour"]],
            A[["maintenance_rate"]] * dev, A[["ops_fte"]] * A[["ops_cost_per_fte_year"]],
            trainees * A[["refresher_hours"]] * A[["staff_cost_per_hour"]]),
    stringsAsFactors = FALSE)
  items$manyen <- items$yen / 1e4
  slots <- A[["branches"]] * A[["calls_per_branch_month"]] * 12
  chosen <- slots * A[["answer_share"]]   # 本人が選んだ時に行う案内（答えない方の案内は現行のまま）
  calls <- supply$eligible * A[["answer_share"]] * supply$per_registrant   # ＝ supply$backed_calls
  fee_per_booking_unit <- A[["purchase_per_booking"]] * A[["ticket_yen"]] * A[["fee_rate"]]
  per_year <- function(initial, annual, years) annual + initial / years
  breakeven <- function(cost_per_year) A[["booking_current"]] + cost_per_year / (calls * fee_per_booking_unit)
  initial <- sum(items$yen[items$timing == "初期"])
  annual <- sum(items$yen[items$timing == "毎年"])
  cost_year <- per_year(initial, annual, A[["payback_years"]])
  fee_at <- function(b) calls * (b - A[["booking_current"]]) * fee_per_booking_unit
  kz_fee <- function(b) chosen * (b - A[["booking_current"]]) * fee_per_booking_unit   # キザシの試算
  target_fee <- chosen * (A[["booking_kizashi"]] - A[["booking_current"]]) * fee_per_booking_unit
  bank_uplift <- function(cost) 100 * cost / (chosen * fee_per_booking_unit)      # pt（本人が選んだ時の案内で）
  target_uplift <- 100 * (A[["booking_kizashi"]] - A[["booking_current"]])         # pt（見込む上昇）
  summary <- data.frame(
    metric = c("初期費用", "毎年の費用", "回収期間", "年あたりの費用（初期費用を回収期間で割った分を含む）",
               "予約率1pt上昇あたりの上乗せ手数料（本人が選んだ時の案内）",
               "費用を回収できる予約率の上昇幅（本人が選んだ時の案内）", "同・予約率",
               "毎年の費用だけを賄う予約率の上昇幅",
               "見込む上昇（キザシの試算）", "見込む上昇÷回収に必要な上昇",
               "キザシの試算で初期費用を回収する期間",
               "外部調査で裏付けられる「その時」の案内",
               "裏付けのある分の上乗せ手数料（予約率12%）",
               "裏付けのある分が年あたりの費用に占める割合",
               "裏付けのある分（予約率12%）−年あたりの費用",
               "裏付けのある分（予約率16%）−年あたりの費用",
               "裏付けのある分（予約率20%）−年あたりの費用",
               "裏付けのある案内だけで費用を回収できる予約率", "同・現行の予約率の何倍か",
               "裏付けのある案内だけで毎年の費用を賄う予約率",
               "キザシの試算（予約率12%）−年あたりの費用",
               "キザシの試算（予約率16%）−年あたりの費用",
               "キザシの試算（予約率20%）−年あたりの費用"),
    value = c(initial / 1e4, annual / 1e4, A[["payback_years"]], cost_year / 1e4,
              chosen * 0.01 * fee_per_booking_unit / 1e4,
              bank_uplift(cost_year), 100 * A[["booking_current"]] + bank_uplift(cost_year),
              bank_uplift(annual),
              target_uplift, target_uplift / bank_uplift(cost_year),
              12 * initial / (target_fee - annual),
              calls, fee_at(A[["booking_kizashi"]]) / 1e4,
              fee_at(A[["booking_kizashi"]]) / cost_year,
              (fee_at(A[["booking_kizashi"]]) - cost_year) / 1e4,
              (fee_at(A[["booking_kizashi_2x"]]) - cost_year) / 1e4,
              (fee_at(A[["booking_kizashi_25x"]]) - cost_year) / 1e4,
              100 * breakeven(cost_year), breakeven(cost_year) / A[["booking_current"]],
              100 * breakeven(annual),
              (kz_fee(A[["booking_kizashi"]]) - cost_year) / 1e4,
              (kz_fee(A[["booking_kizashi_2x"]]) - cost_year) / 1e4,
              (kz_fee(A[["booking_kizashi_25x"]]) - cost_year) / 1e4),
    unit = c("万円", "万円/年", "年", "万円/年", "万円/年", "pt", "%", "pt", "pt", "倍", "か月",
             "件/年", "万円/年", "割合", "万円/年", "万円/年", "万円/年", "%", "倍", "%",
             "万円/年", "万円/年", "万円/年"))
  stopifnot(abs(kz_fee(A[["booking_kizashi"]]) - target_fee) < 1e-6)
  # 感度：開発費（半分・基準・2倍）と回収期間（3年・5年）
  sens <- expand.grid(dev_multiplier = c(0.5, 1, 2), payback_years = c(3, 5))
  sens$initial_manyen <- (sens$dev_multiplier * dev +
                            items$yen[items$item == "導入時の研修（全支店）"]) / 1e4
  sens$annual_manyen <- (annual + (sens$dev_multiplier - 1) * A[["maintenance_rate"]] * dev) / 1e4
  sens$cost_per_year_manyen <- sens$annual_manyen + sens$initial_manyen / sens$payback_years
  sens$breakeven_booking <- breakeven(sens$cost_per_year_manyen * 1e4)
  sens$breakeven_bank_uplift_pt <- bank_uplift(sens$cost_per_year_manyen * 1e4)
  list(cost_items = items, cost_summary = summary, cost_sensitivity = sens)
}

# 04　月ごとの「その時」（図表18） ------------------------------------------------
# 1支店あたり、外部調査で裏付けられる案内。満期・退職金・相続は毎月均等、賞与は6・7月に
# 半分ずつと12月、NISAは11月、こどもNISAは1月、初任給は4月に案内する。
monthly_load <- function(A, supply) {
  per_branch <- supply$eligible / A[["branches"]]
  p <- supply$parts
  shares <- rbind(maturity = rep(1 / 12, 12),
                  bonus = c(0, 0, 0, 0, 0, 0.25, 0.25, 0, 0, 0, 0, 0.5),
                  nisa = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0),
                  kids_nisa = c(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0),
                  first_pay = c(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0),
                  retirement = rep(1 / 12, 12),
                  inheritance = rep(1 / 12, 12))
  stopifnot(nrow(shares) == nrow(p), all(abs(rowSums(shares) - 1) < 1e-12))
  # 答えない割合が decline_limit 以下なら件数は同じため、参考値（decline_ref）の一通りだけを出す。
  a <- A[["answer_share"]]
  data.frame(decline = A[["decline_ref"]], month = 1:12,
             calls_per_branch = per_branch * a * colSums(shares * supply$per_moment_at(a)),
             capacity = A[["calls_per_branch_month"]])
}

# 05　試行で見分けられる差（図表22） ----------------------------------------------
mde_individual <- function(p0, n1, n2, A) {
  (qnorm(1 - A[["alpha"]] / 2) + qnorm(A[["power"]])) * sqrt(p0 * (1 - p0) * (1 / n1 + 1 / n2))
}
mde_cluster <- function(p0, clusters_per_arm, m, icc, A, df) {
  de <- 1 + (m - 1) * icc
  (qt(1 - A[["alpha"]] / 2, df) + qt(A[["power"]], df)) *
    sqrt(2 * p0 * (1 - p0) * de / (clusters_per_arm * m))
}

pilot_power <- function(A, supply) {
  N <- supply$eligible
  m <- N / A[["branches"]]
  n_pilot <- A[["pilot_branches"]] * m
  e <- supply$per_registrant
  months <- A[["pilot_months"]]
  # 答えない割合が decline_limit 以下なら効果は同じため、参考値（decline_ref）で求める。
  a <- A[["answer_share"]]
  effects <- data.frame(decline = A[["decline_ref"]], answer_share = a,
                        booking_at_moment = c(A[["booking_kizashi"]], A[["booking_kizashi_2x"]],
                                              A[["booking_kizashi_25x"]]))
  # 主指標は「初回購入のうち、購入から3か月後も保有している人」。対照群の基準値
  # （baseline_purchase_6m_*）も同じ定義で置いているため、効果にも3か月後の保有率を掛ける。
  effects$purchase_effect_6m <- with(effects, answer_share * supply$per_registrant_at(a) * months / 12 *
                                       (booking_at_moment - A[["booking_current"]]) *
                                       A[["purchase_per_booking"]])
  effects$itt_effect_6m <- effects$purchase_effect_6m * A[["hold_3m"]]
  effects$itt_effect_12m <- 2 * effects$itt_effect_6m
  # 上の効果は、外部調査で裏付けられる「その時」の案内だけで見た控えめな値（検出力の設計に使う）。
  # 参考として、キザシの試算どおり（聞いた方への案内がすべて本人が選んだ時）の効果も出す。
  slots <- A[["branches"]] * A[["calls_per_branch_month"]] * 12
  b <- c(A[["booking_kizashi"]], A[["booking_kizashi_2x"]], A[["booking_kizashi_25x"]])
  base_case <- data.frame(
    booking_at_moment = b,
    calls_per_nonholder_year = slots / N,
    answer_share = A[["answer_share"]],
    itt_effect_6m = A[["answer_share"]] * slots / N * months / 12 * (b - A[["booking_current"]]) *
      A[["purchase_per_booking"]] * A[["hold_3m"]])
  base_case$itt_effect_12m <- 2 * base_case$itt_effect_6m
  # 支店単位の主効果は4支店対4支店。自由度は 8 − 3（切片と二つの主効果）とする。
  designs <- list()
  for (p0 in c(A[["baseline_purchase_6m_low"]], A[["baseline_purchase_6m_mid"]],
               A[["baseline_purchase_6m_high"]])) {
    add <- function(design, horizon, baseline, icc, mde) {
      designs[[length(designs) + 1L]] <<- data.frame(
        design = design, horizon_months = horizon, baseline_6m = p0,
        baseline = baseline, icc = icc, mde = mde)
    }
    for (icc in c(A[["icc_low"]], A[["icc_mid"]], A[["icc_high"]]))
      add("8支店・支店単位で4群（各群2支店）", 6, p0, icc,
          mde_cluster(p0, A[["pilot_branches"]] / 2, m, icc, A, df = A[["pilot_branches"]] - 3))
    add("8支店・顧客単位で2群（支店内で無作為）", 6, p0, NA,
        mde_individual(p0, n_pilot / 2, n_pilot / 2, A))
    add("全店・2割を無作為対照（6か月）", 6, p0, NA,
        mde_individual(p0, N * (1 - A[["holdout_share"]]), N * A[["holdout_share"]], A))
    # 12か月は対照群の購入率も概ね2倍になると置く（効果も2倍）。
    add("全店・2割を無作為対照（12か月）", 12, 2 * p0, NA,
        mde_individual(2 * p0, N * (1 - A[["holdout_share"]]), N * A[["holdout_share"]], A))
  }
  designs <- do.call(rbind, designs)
  # 答えない割合は1か月目に、聞いた方全員で測れる。その精度（95%区間の半幅）を、参考値と、
  # 幅が最も広くなる50%（どの値でもこの幅以内）で示す。
  decline_precision <- data.frame(
    invited = n_pilot / 2,
    decline = c(A[["decline_ref"]], WIDEST_SHARE),
    basis = c("参考値", "最も広い場合（どの値でもこの幅以内）"),
    half_width_95 = qnorm(0.975) * sqrt(c(A[["decline_ref"]], WIDEST_SHARE) *
                                          (1 - c(A[["decline_ref"]], WIDEST_SHARE)) / (n_pilot / 2)))
  # 全店・12か月の設計で効果を見分けるのに必要な条件（答えない割合は参考値。decline_limit 以下なら同じ）。
  #   booking_needed：3か月後の保有率を基準値としたとき、必要な「その時」の予約率
  #   hold_needed_at_2x：予約率が現行の2倍（16%）のとき、必要な3か月後の保有率
  per_booking_point <- A[["answer_share"]] * e * A[["purchase_per_booking"]]  # 12か月、予約率1単位あたり
  full12 <- designs[designs$design == "全店・2割を無作為対照（12か月）", ]
  thresholds <- data.frame(
    design = full12$design, baseline = full12$baseline, mde = full12$mde,
    decline = A[["decline_ref"]], hold_3m = A[["hold_3m"]],
    booking_needed = A[["booking_current"]] + full12$mde / (per_booking_point * A[["hold_3m"]]),
    hold_needed_at_2x = full12$mde /
      (per_booking_point * (A[["booking_kizashi_2x"]] - A[["booking_current"]])))
  # 聞く経路（付録D）。8支店の聞く側（半数）のうち、運用の期間に満期が来る方は満期の手続き
  # （お知らせ・窓口）で、それ以外の方はアプリ通知・メールで聞く。どちらも答えない選択ができる。
  # 経路ごとの人数と、答えない割合の95%区間の半幅（幅が最も広くなる50%で求める。どの値でもこの幅以内）。
  asked <- n_pilot / 2
  near <- asked * supply$parts$applies_share[supply$parts$moment == "定期預金の満期"] *
    A[["channel_window_months"]] / 12
  invitation <- data.frame(
    channel = c("満期の手続き（お知らせ・窓口）", "アプリ通知・メール"),
    population = c("運用期間に満期が来る方", "それ以外の方"),
    people = c(near, asked - near),
    share_for_width = WIDEST_SHARE)
  invitation$half_width_95 <- qnorm(0.975) * sqrt(WIDEST_SHARE * (1 - WIDEST_SHARE) / invitation$people)
  list(pilot_expected_effects = effects, pilot_base_case = base_case, pilot_mde = designs,
       pilot_decline_precision = decline_precision, pilot_thresholds = thresholds,
       pilot_invitation = invitation)
}

# 名簿の検証：入れ替わる層（片方の名簿だけに入る人）に同じ方法で一度案内し、予約率を比べる。
roster_test_power <- function(A, overlap) {
  b0 <- A[["booking_current"]]
  data.frame(from = overlap$from, to = overlap$to, per_group = overlap$entered,
             baseline_booking = b0,
             mde_booking = (qnorm(1 - A[["alpha"]] / 2) + qnorm(A[["power"]])) *
               sqrt(b0 * (1 - b0) * 2 / overlap$entered))
}

run_planning <- function(csv_path, practice_csv, assumptions_csv, output_dir,
                         overlap_csv = NULL) {
  A <- read_assumptions(assumptions_csv)
  bank <- prepare_bank(csv_path)
  supply <- moment_supply(bank, practice_csv, A)
  tables <- c(list(moment_supply = transform(supply$parts,
                                             eligible = supply$eligible,
                                             total_per_registrant = supply$per_registrant,
                                             total_per_registrant_core = supply$per_registrant_core,
                                             total_venue_registered = supply$per_registrant_venue,
                                             total_venue_yes = supply$per_respondent_venue_yes,
                                             total_upper = supply$per_registrant_upper,
                                             total_backed_calls = supply$backed_calls,
                                             total_backed_if_decline_even = supply$backed_calls_if_decline_even,
                                             decline_limit = supply$decline_limit)),
              economics_v2(A, supply),
              adoption_cost(A, supply),
              list(monthly_load = monthly_load(A, supply)),
              pilot_power(A, supply))
  if (!is.null(overlap_csv) && file.exists(overlap_csv)) {
    overlap <- read.csv(overlap_csv, fileEncoding = "UTF-8")
    tables$roster_test_power <- roster_test_power(A, overlap)
  }
  if (!dir.exists(output_dir) && !dir.create(output_dir, recursive = TRUE))
    stop("出力先を作成できません。")
  for (name in names(tables))
    write.csv(tables[[name]], file.path(output_dir, paste0(name, ".csv")),
              row.names = FALSE, fileEncoding = "UTF-8")
  message(length(tables), "個の集計表を保存しました：", normalizePath(output_dir))
  invisible(tables)
}
