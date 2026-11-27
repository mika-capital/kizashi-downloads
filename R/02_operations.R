# 02　会場の連絡希望と、発表時の収支試算
# 投信営業ナビ《キザシ》最終報告書（3.4、3.6、付録D）
# 発表時（11月20日版）の試算をそのまま残す。供給の制約を入れた照合は R/04_planning.R。
# 必要なソフト：R（外部パッケージ不要）。入力CSVはUTF-8。
# 端末：Rscript --vanilla kizashi_operations.R practice_counts.csv results
# RStudio：2ファイルのあるフォルダを作業ディレクトリにして以下を実行する。
#   source("kizashi_operations.R", encoding = "UTF-8")
#   result <- run_operations("practice_counts.csv", "results")
#   result$practice_scenes       # 場面別の件数と割合
#   result$economics_sensitivity # 旧方式と新方式の販売手数料の差

# 1. 11月11日の六場面、希望登録（3.4）
# 11月20日に保存した発表練習の会場記録から、完成回答だけを集計した。
# section=scene の n は該当する場面・回答を選んだ人数（0も記録）。
# section=registration は最終登録。category=k は同じ組合せを選んだ人数、
# n は k 人が選んだ組合せの種類数。section=registered_scene は、最終登録で
# その場面を選んだ人数（R/04 の「その時」の供給に使う）。元の個人IDや選択の軌跡は含まない。
practice_summary <- function(input_csv) {
  counts <- read.csv(input_csv, colClasses = "character", fileEncoding = "UTF-8",
                     stringsAsFactors = FALSE)
  stopifnot(identical(names(counts), c("section", "item", "category", "n")),
            all(counts$section %in% c("scene", "registration", "registered_scene")),
            !anyNA(counts), all(grepl("^[0-9]+$", counts$n)),
            !anyDuplicated(counts[c("section", "item", "category")]))
  counts$n <- as.numeric(counts$n)

  scenes <- c(usual = "普段の日", mature = "定期預金の満期", bonus = "賞与の入金",
              nisa = "NISA枠のお知らせ", crash = "株価の急落", expense = "大きな出費")
  responses <- c(yes = "聞きたい", later = "今はタイミングが悪い", no = "興味がない")
  cells <- counts[counts$section == "scene", ]
  stopifnot(nrow(cells) == length(scenes) * length(responses),
            all(cells$item %in% names(scenes)), all(cells$category %in% names(responses)))
  cells$item <- factor(cells$item, levels = names(scenes))
  cells$category <- factor(cells$category, levels = names(responses))

  # 各行は同じ7人が答えた一つの場面。各行の人数で割った割合が場面内割合。
  # 六行の合計42は延べ回答数。42人の独立した観測とは扱わない。
  scene_table <- xtabs(n ~ item + category, data = cells)
  participants <- rowSums(scene_table)
  stopifnot(length(unique(participants)) == 1L, participants[1L] > 0)
  registered <- counts[counts$section == "registration", ]
  stopifnot(all(registered$item == "pattern_frequency"),
            all(grepl("^[1-9][0-9]*$", registered$category)), all(registered$n > 0))
  # 例：1人だけが選んだ組合せが3種類、2人が選んだ組合せが1種類なら
  # 登録人数は3×1＋1×2＝5人、登録の組合せは3＋1＝4種類となる。
  n_registered <- sum(as.numeric(registered$category) * registered$n)
  stopifnot(n_registered <= participants[1L])
  chosen <- counts[counts$section == "registered_scene", ]
  stopifnot(all(chosen$item %in% names(scenes)), all(chosen$category == "registered"),
            all(chosen$n <= n_registered))
  overview <- data.frame(participants = unname(participants[1L]),
                         repeated_answers = sum(scene_table),
                         yes_answers = unname(sum(scene_table[, "yes"])),
                         later_answers = unname(sum(scene_table[, "later"])),
                         no_answers = unname(sum(scene_table[, "no"])),
                         registered_people = n_registered,
                         distinct_registered_patterns = sum(registered$n))
  scene_results <- data.frame(scene = unname(scenes),
                              n_same_people = unname(participants),
                              yes = as.numeric(scene_table[, "yes"]),
                              later = as.numeric(scene_table[, "later"]),
                              no = as.numeric(scene_table[, "no"]))
  for (choice in names(responses)) {
    scene_results[[paste0(choice, "_pct")]] <-
      100 * scene_results[[choice]] / scene_results$n_same_people
  }
  list(practice_scenes = scene_results, practice_overview = overview)
}

# 2. 発表時の試算｜50支店が1年を通じて動いた場合の販売手数料（3.6で照合）
# u=案内実施件数／計画枠数、p=予約／案内、c=初回購入／予約。
# 重複予約・重複購入は名寄せ済みと仮定する。人数・件数は条件付き期待値。
# 下記の値は標準シナリオ。8支店の試行中の売上とは区別する。
fee_model <- function(slots, utilisation, booking_rate, purchase_rate,
                      ticket_yen, fee_rate) {
  inquiries <- slots * utilisation
  reservations <- inquiries * booking_rate
  buyers <- reservations * purchase_rate
  purchases_yen <- buyers * ticket_yen
  data.frame(inquiries = inquiries, reservations = reservations,
             first_buyers = buyers, purchases_yen = purchases_yen,
             sales_fees_yen = purchases_yen * fee_rate)
}

economics <- function() {
  yearly_slots <- 50 * 300 * 12
  old_booking <- 0.08
  new_booking <- 0.12
  base_purchase <- 0.40
  ticket_yen <- 1000000
  fee_rate <- 0.015
  old <- fee_model(yearly_slots, 1, old_booking, base_purchase, ticket_yen, fee_rate)
  new <- fee_model(yearly_slots, 1, new_booking, base_purchase, ticket_yen, fee_rate)
  gain <- new - old
  base <- data.frame(method = c("旧方式", "新方式", "増分"),
                     rbind(old, new, gain), row.names = NULL)

  # 3. 発表時の感度表｜新方式の実施率・予約後購入率を同時に動かす。
  # 計画枠は新旧で同一。未消化枠を除外した成約率から年収益を逆算しない。
  grid <- expand.grid(purchase = c(0.30, 0.40, 0.50),
                      utilisation = c(0.60, 0.80, 1.00))
  varied <- fee_model(yearly_slots, grid$utilisation, new_booking,
                      grid$purchase, ticket_yen, fee_rate)
  sensitivity <- data.frame(utilisation = grid$utilisation,
                            purchase_per_booking = grid$purchase,
                            delta_fee_yen = round(varied$sales_fees_yen - old$sales_fees_yen))
  sensitivity$delta_fee_manyen <- sensitivity$delta_fee_yen / 10000

  # 発表時の損益分岐｜新方式の販売手数料が「旧方式の手数料＋追加費用」に並ぶ水準。
  # 1計画枠の追加費用を100円とした場合の参考値も出す。
  extra_cost_yen <- yearly_slots * 100
  unit_revenue <- yearly_slots * new_booking * ticket_yen * fee_rate
  thresholds <- data.frame(
    yearly_planned_slots = yearly_slots,
    break_even_utilisation_at_base_purchase = old$sales_fees_yen /
      (unit_revenue * base_purchase),
    break_even_purchase_at_full_capacity = old$sales_fees_yen / unit_revenue,
    cost_ceiling_per_planned_slot_yen = gain$sales_fees_yen / yearly_slots,
    example_extra_cost_yen = extra_cost_yen,
    net_gain_after_example_cost_yen = gain$sales_fees_yen - extra_cost_yen,
    break_even_purchase_after_example_cost = (old$sales_fees_yen + extra_cost_yen) /
      unit_revenue,
    months_7_to_12_gain_yen = gain$sales_fees_yen * 6 / 12
  )
  list(economics_base = base, economics_sensitivity = sensitivity,
       economics_thresholds = thresholds)
}

# 4. 集計結果をCSVで保存。本文と照合する際は円と万円を区別する。
# 戻り値から表を個別に取り出せる。RStudioで source() するだけでは実行しない。
run_operations <- function(input_csv, output_dir = "results") {
  results <- c(practice_summary(input_csv), economics())
  if (!dir.exists(output_dir)) dir.create(output_dir, recursive = TRUE)
  if (!dir.exists(output_dir)) stop("出力フォルダを作成できません。")
  for (name in names(results)) {
    write.csv(results[[name]], file.path(output_dir, paste0(name, ".csv")),
              row.names = FALSE, fileEncoding = "UTF-8")
  }
  print(results$practice_overview, row.names = FALSE)
  print(results$economics_sensitivity, row.names = FALSE)
  invisible(results)
}

if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) != 2L) {
    stop("使い方: Rscript --vanilla kizashi_operations.R practice_counts.csv results",
         call. = FALSE)
  }
  run_operations(args[1L], args[2L])
}
