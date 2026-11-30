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
check("発表時の試算（円/年）", eb$sales_fees_yen[eb$method == "増分"], 43200000)
ms <- read(file.path(results, "planning/moment_supply.csv"))
check("外部調査で裏付けられる「その時」の案内（件/年、七つの場面）", round(ms$total_backed_calls[1]), 22143)
check("満期・賞与・NISAの登録者1人あたり（回/年、外部調査から）", round(ms$total_per_registrant_core[1], 2), 1.71)
check("参考：同・会場で登録した5人の割合から（回/年）", round(ms$total_venue_registered[1], 2), 2.08)
gr <- read(file.path(results, "planning/economics_response_grid.csv"))
g30 <- gr[abs(gr$response - 0.3) < 1e-9, ]
check("裏付けのある分 回答率30%・予約率12%（万円/年）", round(g30$delta_fee_manyen[abs(g30$booking_at_moment - 0.12) < 1e-9]), 531)
check("裏付けのある分 回答率30%・予約率20%（万円/年）", round(g30$delta_fee_manyen[abs(g30$booking_at_moment - 0.20) < 1e-9]), 1594)
rc <- read(file.path(results, "planning/economics_reconcile.csv"))
check("裏付けのある案内が案内枠18万件に占める割合（%）", round(rc$value[grepl("占める割合", rc$step)], 1), 12.3)
cs <- read(file.path(results, "planning/cost_summary.csv"))
cv <- setNames(cs$value, cs$metric)
check("導入の初期費用（万円、仮定）", round(cv[["初期費用"]]), 960)
check("毎年の費用（万円/年、仮定）", round(cv[["毎年の費用"]]), 328)
check("費用を回収できる予約率の上昇幅（pt、全店18万件）", round(cv[["費用を回収できる予約率の上昇幅（全店18万件）"]], 1), 0.6)
check("見込む上昇（4pt）÷回収に必要な上昇（倍）", round(cv[["見込む上昇÷回収に必要な上昇"]], 2), 6.67)
check("参考：裏付けのある案内だけで回収できる予約率（%）", round(cv[["裏付けのある案内だけで費用を回収できる予約率"]], 1), 12.9)
iv <- read(file.path(results, "planning/pilot_invitation.csv"))
check("満期の手続きで聞く方（8支店・4か月、人）", round(iv$people[grepl("満期", iv$population)]), 169)
g50 <- gr[abs(gr$response - 0.5) < 1e-9, ]
check("裏付けのある分 回答率50%・予約率12%（万円/年）", round(g50$delta_fee_manyen[abs(g50$booking_at_moment - 0.12) < 1e-9]), 532)
ml <- read(file.path(results, "planning/monthly_load.csv"))
check("回答率50%の11月の裏付けのある案内（1支店、件）", round(ml$calls_per_branch[abs(ml$response - 0.5) < 1e-9 & ml$month == 11]), 158)
mc <- read(file.path(results, "model/model_coefficients.csv"))
check("推奨4項目 所得「高」のオッズ比", round(mc$odds_ratio[mc$roster == "adjusted4" & mc$term == "X4_salary_3_高"], 2), 1.47)
fa <- read(file.path(results, "model/forward_auc.csv"))
check("後続記録のAUC 推奨4項目（4窓の合計）", round(fa$auc[fa$roster == "adjusted4" & fa$window == "4窓の合計"], 3), 0.569)

cat("\n照合したファイル：", length(files), "\n")
if (length(problems)) {
  cat("相違：\n", paste0(" - ", problems, collapse = "\n"), "\n")
  quit(status = 1)
}
cat("すべて一致しました。\n")
