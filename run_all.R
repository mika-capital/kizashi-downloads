# 投信営業ナビ《キザシ》最終報告書　分析一式の実行入口
# 著者：Mika Limonova（データサイエンス・コンサルティング、2026年秋学期）
#
# 端末：  Rscript --vanilla run_all.R "data/Bank_marketing_training_001.csv" ["results"]
#         （Linux の C ロケールでは先頭に LANG=C.UTF-8 を付ける。macOS・RStudio は通常そのままでよい）
# RStudio：このファイルを開いて Source し、コンソールで run_all(file.choose()) を実行。
#
# 標準のRだけで動く（確認環境 R 4.3.3 / 4.6.2）。UTF-8 のロケールで実行する。
# 出力は五つのフォルダーに分かれる。
#   results/bank        01 名簿と前向き検証（授業配布CSV）
#   results/operations  02 会場の匿名集計と発表時の収支試算
#   results/robustness  03 名簿の比較・不確かさ・安定性（復元抽出）
#   results/planning    04 「その時」の供給、試算の照合、検証設計
#   results/model       05 記述統計、推定したロジットモデルの係数、後続記録でのAUC

script_dir <- function() {
  for (frame in rev(sys.frames())) {
    if (!is.null(frame$ofile)) return(dirname(normalizePath(frame$ofile, mustWork = TRUE)))
  }
  arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
  if (length(arg) == 1L) {
    path <- sub("^--file=", "", arg)
    if (!file.exists(path)) path <- gsub("~+~", " ", path, fixed = TRUE)
    return(dirname(normalizePath(path, mustWork = TRUE)))
  }
  stop("run_all.R を Source するか、Rscript で開いてください。")
}

root <- script_dir()
if (!l10n_info()[["UTF-8"]])
  stop("UTF-8 のロケールで実行してください（例：Linux は LANG=C.UTF-8、macOS は LANG=ja_JP.UTF-8 を先頭に付ける）。")
for (f in c("01_roster_analysis.R", "02_operations.R", "03_robustness.R", "04_planning.R",
            "05_model_details.R"))
  source(file.path(root, "R", f), local = TRUE, encoding = "UTF-8")

run_all <- function(bank_csv, output_dir = file.path(root, "results"),
                    reps_forward = 1000L, reps_roster = 200L) {
  expected_sha <- "0f44b580cdf8d5a73dfb1e9879c3dd618ba65c7899ae615450d45c314011f5ba"
  sha <- tryCatch(unname(tools::md5sum(bank_csv)), error = function(e) NA)
  # SHA-256 は README の手順で別に確認する（標準Rには SHA-256 関数がないため）。
  message("入力：", normalizePath(bank_csv), "（期待する SHA-256：", expected_sha, "）")
  started <- Sys.time()
  run_analysis(bank_csv, file.path(output_dir, "bank"))
  run_operations(file.path(root, "inputs", "practice_counts.csv"),
                 file.path(output_dir, "operations"))
  run_robustness(bank_csv, file.path(output_dir, "robustness"), reps_forward, reps_roster)
  run_planning(bank_csv, file.path(root, "inputs", "practice_counts.csv"),
               file.path(root, "inputs", "assumptions.csv"),
               file.path(output_dir, "planning"),
               overlap_csv = file.path(output_dir, "robustness", "roster_overlap3.csv"))
  run_model_details(bank_csv, file.path(output_dir, "model"))
  message("完了（", format(round(difftime(Sys.time(), started, units = "secs"))), "）　保存先：",
          normalizePath(output_dir))
  invisible(output_dir)
}

if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  if (!length(args) || length(args) > 2L)
    stop('使い方：Rscript --vanilla run_all.R "配布CSV" ["出力フォルダー"]', call. = FALSE)
  if (length(args) == 2L) run_all(args[1L], args[2L]) else run_all(args[1L])
}
