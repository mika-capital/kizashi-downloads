# 出力の照合：results/ を expected/（最終報告書の数値）と比べる
# 使い方：Rscript --vanilla tests/verify_outputs.R [results フォルダー]
#         （Linux の C ロケールでは先頭に LANG=C.UTF-8 を付ける）
# 件数・文字列は完全一致、小数は 1e-9 以内を一致とみなす。
# さらに、本文の主要な数値（見出しや要約に出る値）を個別に確かめる。

args <- commandArgs(trailingOnly = TRUE)
file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
root <- if (length(file_arg)) dirname(dirname(normalizePath(sub("^--file=", "", file_arg)))) else getwd()
results <- if (length(args)) normalizePath(args[1L], mustWork = TRUE) else file.path(root, "results")
expected <- file.path(root, "expected")
if (!l10n_info()[["UTF-8"]]) stop("UTF-8 のロケールで実行してください（例：Linux は LANG=C.UTF-8、macOS は LANG=ja_JP.UTF-8）。")

read <- function(path) read.csv(path, fileEncoding = "UTF-8", stringsAsFactors = FALSE, check.names = FALSE)
files <- sort(list.files(expected, pattern = "\\.csv$", recursive = TRUE))
problems <- character()
for (f in files) {
  got_path <- file.path(results, f)
  if (!file.exists(got_path)) { problems <- c(problems, paste0(f, "：出力がありません")); next }
  want <- read(file.path(expected, f))
  got <- read(got_path)
  if (!identical(names(want), names(got)) || nrow(want) != nrow(got)) {
    problems <- c(problems, paste0(f, "：列または行数が違います")); next
  }
  for (col in names(want)) {
    a <- want[[col]]; b <- got[[col]]
    same <- if (is.numeric(a) && is.numeric(b)) {
      all((is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) & abs(a - b) <= 1e-9 * pmax(1, abs(a))))
    } else identical(as.character(a), as.character(b))
    if (!same) problems <- c(problems, paste0(f, "：列 ", col, " が一致しません"))
  }
}

# 本文の主要な数値
check <- function(label, value, target, tol = 0) {
  ok <- abs(value - target) <= tol
  cat(sprintf("%s  %-46s %s\n", if (ok) "一致" else "相違", label, format(value, big.mark = ",")))
  if (!ok) problems <<- c(problems, paste0("主要な数値：", label))
}
cat("\n本文の主要な数値\n")
audit <- read(file.path(results, "bank/audit.csv"))
a <- setNames(audit$value, audit$metric)
check("未保有者（人）", a[["nonholders"]], 39748)
check("今期3回以上連絡した未保有者（人）", a[["nonholders_contacted_3plus"]], 13774)
ft <- read(file.path(results, "bank/forward_totals.csv"))
pick <- function(v, s, col) ft[ft$version == v & abs(ft$share - s) < 1e-9, col]
check("前向き検証 現行6項目 上位10%（人）", pick("initial6", 0.1, "unadjusted"), 505)
check("前向き検証 補正6項目 上位10%（人）", pick("initial6", 0.1, "adjusted"), 507)
check("前向き検証 推奨4項目 上位10%（人）", pick("no_age_marital", 0.1, "adjusted"), 523)
ov <- read(file.path(results, "robustness/roster_overlap3.csv"))
check("入れ替わり 現行→補正6項目（人）", ov$entered[ov$from == "current6" & ov$to == "adjusted6"], 1063)
check("入れ替わり 現行→推奨4項目（人）", ov$entered[ov$from == "current6" & ov$to == "adjusted4"], 2286)
eb <- read(file.path(results, "operations/economics_base.csv"))
check("発表時の試算（円/年、全員が答える場合）", eb$sales_fees_yen[eb$method == "増分"], 43200000)
kz <- read(file.path(results, "planning/economics_kizashi.csv"))
k12 <- kz[abs(kz$booking_at_moment - 0.12) < 1e-9, ]
check("キザシの試算（万円/年、答えない方は現行の案内）", round(k12$fee_increase_manyen), 4104)
check("キザシの試算 予約の増加（件/年）", round(k12$bookings_increase), 6840)
check("キザシの試算 初回購入の増加（人/年）", round(k12$buyers_increase), 2736)
check("キザシの試算 予約率20%（万円/年）", round(kz$fee_increase_manyen[abs(kz$booking_at_moment - 0.20) < 1e-9]), 12312)
ms <- read(file.path(results, "planning/moment_supply.csv"))
check("外部調査で裏付けられる「その時」の案内（件/年、七つの場面）", round(ms$total_backed_calls[1]), 20189)
check("件数が減り始める答えない割合（%）", round(100 * ms$decline_limit[1], 1), 68.5)
check("控えめな確認：答えない方が同じ割合でいる場合（件/年）", round(ms$total_backed_if_decline_even[1]), 19179)
check("満期・賞与・NISAの登録者1人あたり（回/年、外部調査から）", round(ms$total_per_registrant_core[1], 2), 0.49)
check("参考：同・会場で登録した5人の割合から（回/年）", round(ms$total_venue_registered[1], 2), 1.86)
gr <- read(file.path(results, "planning/economics_decline_grid.csv"))
gd <- function(dec, b) gr$delta_fee_manyen[abs(gr$decline - dec) < 1e-9 & abs(gr$booking_at_moment - b) < 1e-9]
check("裏付けのある分 答えない5%・予約率12%（万円/年）", round(gd(0.05, 0.12)), 485)
check("裏付けのある分 答えない5%・予約率20%（万円/年）", round(gd(0.05, 0.20)), 1454)
check("裏付けのある分 答えない68.5%・予約率12%（万円/年、境でも同じ）", round(gd(0.685, 0.12)), 485)
rc <- read(file.path(results, "planning/economics_reconcile.csv"))
check("裏付けのある案内が案内枠18万件に占める割合（%）", round(rc$value[grepl("占める割合", rc$step)], 1), 11.2)
check("キザシの試算（照合表、万円/年）", round(rc$value[grepl("^キザシの試算", rc$step)]), 4104)
check("参考：全員が答えた場合（発表時の試算、万円/年）", round(rc$value[grepl("^参考：全員が答えた", rc$step)]), 4320)
cs <- read(file.path(results, "planning/cost_summary.csv"))
cv <- setNames(cs$value, cs$metric)
check("導入の初期費用（万円）", round(cv[["初期費用"]]), 1043)
check("毎年の費用（万円/年）", round(cv[["毎年の費用"]]), 327)
check("費用を回収できる予約率の上昇幅（pt、本人が選んだ時の案内）", round(cv[["費用を回収できる予約率の上昇幅（本人が選んだ時の案内）"]], 2), 0.52)
check("見込む上昇（4pt）÷回収に必要な上昇（倍）", round(cv[["見込む上昇÷回収に必要な上昇"]], 2), 7.66)
check("キザシの試算で初期費用を回収する期間（か月）", round(cv[["キザシの試算で初期費用を回収する期間"]], 1), 3.3)
check("キザシの試算（予約率12%）−年あたりの費用（万円/年）", round(cv[["キザシの試算（予約率12%）−年あたりの費用"]]), 3568)
bc <- read(file.path(results, "planning/pilot_base_case.csv"))
check("キザシの試算どおりの効果（6か月、pt）", round(100 * bc$itt_effect_6m[abs(bc$booking_at_moment - 0.12) < 1e-9], 2), 3.1)
check("参考：裏付けのある案内だけで回収できる予約率（%）", round(cv[["裏付けのある案内だけで費用を回収できる予約率"]], 1), 12.4)
iv <- read(file.path(results, "planning/pilot_invitation.csv"))
check("満期の手続きで聞く方（8支店・4か月、人）", round(iv$people[grepl("満期", iv$population)]), 169)
dp <- read(file.path(results, "planning/pilot_decline_precision.csv"))
check("答えない割合の精度（95%区間の半幅、最も広い場合、pt）", round(100 * max(dp$half_width_95), 1), 1.7)
ml <- read(file.path(results, "planning/monthly_load.csv"))
check("11月の裏付けのある案内（1支店、件）", round(ml$calls_per_branch[ml$month == 11]), 158)
check("連絡手段「不明」のうち最初の6区間にある割合（%）", round(100 * a[["unknown_channel_first6blocks_share"]]), 97)
mc <- read(file.path(results, "model/model_coefficients.csv"))
check("推奨4項目 所得「高」のオッズ比", round(mc$odds_ratio[mc$roster == "adjusted4" & mc$term == "X4_salary_3_高"], 2), 1.47)
fa <- read(file.path(results, "model/forward_auc.csv"))
check("後続記録のAUC 推奨4項目（4窓の合計）", round(fa$auc[fa$roster == "adjusted4" & fa$window == "4窓の合計"], 3), 0.569)

# 前提値の算出の照合：assumptions.csv の「外部資料から算出」などの値を、source 列に書いた
# 公開資料の数値から計算し直して一致を確かめる（丸めの幅の中で一致すればよい）。
cat("\n前提値の算出\n")
asm <- read(file.path(root, "inputs", "assumptions.csv"))
A <- setNames(as.numeric(asm$value), asm$parameter)
nisa_rate <- (2821e4 - 2559e4) / (A[["pop_20plus"]] - 2821e4)
slides_rate <- A[["branches"]] * A[["calls_per_branch_month"]] * 12 * A[["booking_current"]] *
  A[["purchase_per_booking"]] / a[["nonholders"]]
derived <- list(
  list("案内枠（3人×5件×20営業日）", A[["calls_per_branch_month"]], 3 * 5 * 20, 0),
  list("満期の回数（残存1年以内÷定期預金）", A[["maturity_per_year"]], (101712 + 128366 + 197498) / 484103, 0.005),
  list("相続人（相続人÷被相続人）", A[["heirs_per_death"]], 493955 / 206485, 0.005),
  list("初任給（大学・大学院の就職者÷20代）", A[["first_job_share"]], (449638 + 60674 + 11388) / 11459171, 5e-5),
  list("その年に60歳（55〜59歳÷5÷50代）", A[["retire_share"]], 8461779 / 5 / 18070695, 5e-5),
  list("対照群の購入率・低（NISAを始める割合）", A[["baseline_purchase_6m_low"]], nisa_rate * 0.5 * A[["hold_3m"]], 5e-4),
  list("対照群の購入率・高（発表資料の前提）", A[["baseline_purchase_6m_high"]], slides_rate * 0.5 * A[["hold_3m"]], 5e-4),
  list("対照群の購入率・中（低と高の中点）", A[["baseline_purchase_6m_mid"]],
       (nisa_rate + slides_rate) * 0.5 * A[["hold_3m"]] / 2, 5e-4),
  list("人件費（円/時間）", A[["staff_cost_per_hour"]], 6989000 * 610565 / 472669 / (160.5 * 12), 5),
  list("本部の担当者1人の年間人件費（円）", A[["ops_cost_per_fte_year"]], 6989000 * 610565 / 472669, 5000),
  list("本部の運用（4業務×月8時間÷月160.5時間）", A[["ops_fte"]], 4 * 8 / 160.5, 0.005))
for (x in derived) check(x[[1]], x[[2]], round(x[[3]], 6), x[[4]])

cat("\n照合したファイル：", length(files), "\n")
if (length(problems)) {
  cat("相違：\n", paste0(" - ", problems, collapse = "\n"), "\n")
  quit(status = 1)
}
cat("すべて一致しました。\n")
