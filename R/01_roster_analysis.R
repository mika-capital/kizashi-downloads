# 01　データ点検・同じ時期で比べた比・名簿・前向き検証
# 投信営業ナビ《キザシ》最終報告書（第1章、3.1〜3.3、付録A・B）
# 著者：Mika Limonova
# 11月20日版（発表時）の計算をそのまま残している。発表時の数値はこのファイルだけで再現できる。
# 入力：授業配布の Bank_marketing_training_001.csv（CP932、配布時の記録順）。
# 使用環境：R、追加パッケージ不要。出力：指定フォルダー内の集計表（UTF-8）。
# Rscript --vanilla kizashi_analysis.R "Bank_marketing_training_001.csv" "results"
# RStudio: source("kizashi_analysis.R", encoding = "UTF-8")
#          run_analysis(file.choose(), "results")
#
# 由来：中間発表_分析.R の層別保有率比、モデルから施策への分析.R の
# 説明変数・弱いL2罰則・記録順の前向き検証を使用。さらに年齢・婚姻を外す
# 比較、選定枠と推定区間数の感度分析を加えた。個人別名簿は出力しない。

# 01　入力・前処理（付録A）
# 初回案内の時点で分かる6項目、事後判明の2項目、比較から外す項目を分ける。
# 年齢3区分は「20代以下」「30～59歳」「60歳以上」。所得の「不明」は一つの区分。
read_course_data <- function(path) {
  d <- read.csv(path, fileEncoding = "CP932", stringsAsFactors = FALSE,
                check.names = FALSE, na.strings = c("", "NA"))
  required <- c("ID", "X1_age", "X3_marital", "X4_salary", "X6_balance",
                "X7_housing", "X8_loan", "X9_contact", "X13_campaign",
                "X15_previous", "X16_toutcome", "X17_ioutcome")
  if (!all(required %in% names(d)) || nrow(d) != 45000L || ncol(d) != 14L)
    stop("授業配布CSV（45,000行・14列）と列名・サイズが一致しません。")
  if (anyNA(d) || !identical(d$ID, sprintf("TR%08d", seq_len(nrow(d)))))
    stop("配布CSVの空欄・重複・欠番・行順を確認してください。")
  stopifnot(all(d$X17_ioutcome %in% c("0_無", "1_有")),
            all(d$X16_toutcome %in% c("0_無", "1_有")), all(d$X6_balance >= 0),
            all(d$X1_age %in% c("0_20歳未満", "1_20代", "2_30代", "3_40代",
                                "4_50代", "5_60歳以上")))
  d
}

make_features <- function(d, age, version) {
  levels_used <- list(age = c("20代以下", "30～59歳", "60歳以上"),
                      X3_marital = c("1_未婚", "2_既婚", "3_離婚"),
                      X4_salary = c("1_低", "2_中", "3_高", "X_不明"),
                      X7_housing = c("0_無", "1_有"), X8_loan = c("0_無", "1_有"),
                      X13_campaign = c("1回", "2回", "3回以上"))
  d$age <- age
  if (version != "original8") levels_used$X13_campaign <- NULL
  if (version %in% c("no_marital", "no_age_marital")) levels_used$X3_marital <- NULL
  if (version == "no_age_marital") levels_used$age <- NULL
  columns <- list()
  for (field in names(levels_used)) {
    categories <- levels_used[[field]]
    stopifnot(all(d[[field]] %in% categories))
    # 先頭の区分を基準とし、残りを0/1で表す。
    for (value in categories[-1L])
      columns[[paste(field, value, sep = "_")]] <- as.numeric(d[[field]] == value)
  }
  if (version == "original8") columns$email <- as.numeric(d$X9_contact == "2_e-mail")
  columns$log_balance <- log1p(d$X6_balance)
  do.call(cbind, columns)
}

# 02　同じ記録区間での比較（第1章 1.3）
# a・bは比較する二群の保有者数、n1・n0は各群の全人数。片方の群がいない
# 区間は層別推定に使わない。全体の比とMH法の保有率比・近似95%区間を返す。
mh_ratio <- function(y, exposed, reference, block) {
  by_block <- split(seq_along(y), block)
  counts <- t(vapply(by_block, function(i) {
    c(a = sum(y[i] * exposed[i]), b = sum(y[i] * reference[i]),
      n1 = sum(exposed[i]), n0 = sum(reference[i]))
  }, numeric(4)))
  counts <- counts[counts[, "n1"] > 0 & counts[, "n0"] > 0, , drop = FALSE]
  with(as.data.frame(counts), {
    n <- n1 + n0
    numerator <- sum(a * n0 / n)
    denominator <- sum(b * n1 / n)
    ratio <- numerator / denominator
    variance_term <- sum((n1 * n0 * (a + b) - a * b * n) / n^2)
    se <- sqrt(variance_term / (numerator * denominator))
    data.frame(crude_rr = mean(y[exposed]) / mean(y[reference]),
               mh_rr = ratio, lower95 = ratio * exp(-1.96 * se),
               upper95 = ratio * exp(1.96 * se), usable_blocks = length(n))
  })
}

# 03　スコア推定（3.1〜3.3、付録B）。補正なし／ありで説明変数は同じ。
# 記録区間の固定効果を学習時だけ加えて、保有水準の違いを吸収する。
# 弱いL2罰則付きロジスティック回帰を反復推定する。全体切片に罰則は置かない。
fit_score <- function(features, y, training, block = NULL) {
  X <- cbind(intercept = 1, features[training, , drop = FALSE])
  if (!is.null(block)) {
    period <- factor(block[training])
    indicators <- model.matrix(~ period)[, -1L, drop = FALSE]
    X <- cbind(X, indicators)
  }
  # 学習期間で全て同値の列は推定できない。未出現の顧客区分の係数は0と置く。
  keep <- apply(X, 2L, function(v) min(v) != max(v))
  keep["intercept"] <- TRUE
  X <- X[, keep, drop = FALSE]
  beta <- setNames(numeric(ncol(X)), colnames(X))
  penalty <- diag(1e-4, ncol(X))
  penalty[1L, 1L] <- 0
  for (iteration in seq_len(100L)) {
    prob <- plogis(drop(X %*% beta))
    weight <- prob * (1 - prob)
    hessian <- crossprod(X, X * weight) + penalty
    step <- drop(solve(hessian, crossprod(X, y[training] - prob) - penalty %*% beta))
    beta <- beta + step
    if (max(abs(step)) < 1e-9) break
  }
  if (max(abs(step)) >= 1e-9 || any(!is.finite(beta))) stop("係数が収束しません。")
  # 区間の切片はここで除く。未来の特定区間の水準を知っていると仮定しない。
  terms <- intersect(colnames(features), names(beta))
  drop(features[, terms, drop = FALSE] %*% beta[terms])
}

# 04　同じ枠数で名簿を比較（3.1、付録B）
# 未保有者の人数に比例して3,975席を20区間へ配分。端数の大きい区間から
# 残席を1席ずつ配る。得点が同じ場合だけ、配布時の記録順で決める。
top_ids <- function(score, index, number) {
  index[order(-score[index], index)[seq_len(number)]]
}

select_roster <- function(score, eligible, block, total_slots) {
  candidates <- split(which(eligible), block[eligible])
  exact <- lengths(candidates) * total_slots / sum(eligible)
  slots <- floor(exact)
  remainder <- total_slots - sum(slots)
  extra <- head(order(-(exact - slots), as.integer(names(slots))), remainder)
  slots[extra] <- slots[extra] + 1L
  stopifnot(sum(slots) == total_slots)
  unlist(Map(function(i, k) top_ids(score, i, k), candidates, slots), use.names = FALSE)
}

# 05　前向き検証（3.2）
# 最初は27,000件で学習し、次の4,500件を評価する。4,500件ずつ学習期間を
# 延長して4回検証。比較の席数を2,250件単位で固定し、同じ区間同士を比べる。
validate_forward <- function(features, y, block, version) {
  windows <- list()
  for (end in c(27000L, 31500L, 36000L, 40500L)) {
    training <- seq_len(end)
    test <- end + seq_len(4500L)
    before <- fit_score(features, y, training)
    after <- fit_score(features, y, training, block)
    strata <- split(test, block[test])
    for (share in c(0.05, 0.10, 0.15, 0.20, 0.30)) {
      # 112.5席は113席とする（Rの偶数丸めとは異なる）。
      slots <- floor(lengths(strata) * share + 0.5)
      selected_before <- unlist(Map(function(i, k) top_ids(before, i, k), strata, slots))
      selected_after <- unlist(Map(function(i, k) top_ids(after, i, k), strata, slots))
      old <- sum(y[selected_before])
      new <- sum(y[selected_after])
      windows[[length(windows) + 1L]] <- data.frame(
        version = version, train_end = end, share = share, selected = sum(slots),
        unadjusted = old, adjusted = new, diff = new - old)
    }
  }
  do.call(rbind, windows)
}

# 06　表の出力（無名の行番号を除いてCSV化）
# 対応は docs/report_map.md を参照。率は、列名に pct があるもの以外は0～1で表す。
run_analysis <- function(csv_path, output_dir) {
  d <- read_course_data(csv_path)
  n <- nrow(d)
  idx <- seq_len(n)
  y <- as.integer(d$X17_ioutcome == "1_有")
  nonholder <- y == 0L
  block <- (idx - 1L) %/% 2250L + 1L
  age <- ifelse(d$X1_age %in% c("0_20歳未満", "1_20代"), "20代以下",
                ifelse(d$X1_age == "5_60歳以上", "60歳以上", "30～59歳"))
  deposit <- d$X16_toutcome == "1_有"
  previous_contact <- d$X15_previous != "0回"
  last4500 <- idx > n - 4500L
  facts <- c(records = n, fields = ncol(d), holders = sum(y), nonholders = sum(nonholder),
             missing_cells = sum(is.na(d)), duplicate_ids = sum(duplicated(d$ID)),
             unknown_channel = sum(d$X9_contact == "X_不明"),
             # 記録順の構造：連絡手段「不明」が最初の6区間（2,250件×6）に集まるか
             unknown_channel_first6blocks_share = mean(block[d$X9_contact == "X_不明"] <= 6L),
             unknown_channel_rate_first6blocks = mean(d$X9_contact[block <= 6L] == "X_不明"),
             unknown_channel_rate_after6blocks = mean(d$X9_contact[block > 6L] == "X_不明"),
             unknown_income = sum(d$X4_salary == "X_不明"),
             history_disagreement = sum(deposit != previous_contact),
             nonholders_contacted_3plus = sum(nonholder & d$X13_campaign == "3回以上"),
             rate_contact1 = mean(y[d$X13_campaign == "1回"]),
             rate_contact3plus = mean(y[d$X13_campaign == "3回以上"]),
             first4500_rate = mean(y[idx <= 4500L]), last4500_rate = mean(y[last4500]),
             last4500_share_age60 = mean(last4500[age == "60歳以上"]),
             last4500_share_age30to59 = mean(last4500[age == "30～59歳"]))
  period20 <- aggregate(cbind(records = rep(1L, n), holders = y), list(block = block), sum)
  period20$rate <- period20$holders / period20$records
  ratios <- rbind(mh_ratio(y, deposit, !deposit, block),
                  mh_ratio(y, d$X4_salary == "3_高", d$X4_salary == "1_低", block),
                  mh_ratio(y, age == "60歳以上", age == "30～59歳", block))
  ratios$comparison <- c("定期預金あり／なし", "所得区分 高／低", "60歳以上／30～59歳")
  slots <- floor(sum(nonholder) * 0.10 + 0.5)
  overlaps <- profiles <- windows <- selected_after <- list()
  for (version in c("original8", "initial6", "no_marital", "no_age_marital")) {
    x <- make_features(d, age, version)
    score_before <- fit_score(x, y, idx)
    score_after <- fit_score(x, y, idx, block)
    old <- select_roster(score_before, nonholder, block, slots)
    new <- select_roster(score_after, nonholder, block, slots)
    selected_after[[version]] <- new
    groups <- list(common = intersect(old, new), left = setdiff(old, new),
                   entered = setdiff(new, old))
    overlaps[[version]] <- data.frame(version, slots, common = length(groups$common),
                                       left = length(groups$left), entered = length(groups$entered))
    for (group in names(groups)) {
      i <- groups[[group]]
      profiles[[length(profiles) + 1L]] <- data.frame(
        version, group, records = length(i), age30to59_share = mean(age[i] == "30～59歳"),
        high_income_share = mean(d$X4_salary[i] == "3_高"), balance_median_yen = median(d$X6_balance[i]))
    }
    windows[[version]] <- validate_forward(x, y, block, version)
    if (version == "initial6") {
      # 配分は同じ20区間のまま、回帰の固定効果だけを4・10・20・40区間に変える。
      sensitivity <- lapply(c(4L, 10L, 20L, 40L), function(groups_fit) {
        # 乗算を先に計算する。4区間なら1～11,250件が同一区間。
        fit_block <- ((idx - 1L) * groups_fit) %/% n + 1L
        score <- if (groups_fit == 20L) score_after else fit_score(x, y, idx, fit_block)
        changed <- length(setdiff(select_roster(score, nonholder, block, slots), old))
        data.frame(fit_blocks = groups_fit, quota_blocks = 20L, slots = slots, entered = changed,
                   entered_pct = 100 * changed / slots)
      })
    }
  }
  forward <- do.call(rbind, windows)
  totals <- aggregate(cbind(selected, unadjusted, adjusted, diff) ~ version + share, forward, sum)

  # 6項目は比較の基準。年齢層内の選定率と名簿全体の年齢構成比は分母が違う。
  comparisons <- age_rates <- list()
  for (version in c("initial6", "no_marital", "no_age_marital")) {
    selected <- selected_after[[version]]
    ten <- totals[totals$version == version & totals$share == .10, ]
    comparisons[[version]] <- data.frame(version, slots,
      entered_vs_adjusted_six = length(setdiff(selected, selected_after$initial6)),
      heldout_slots = ten$selected, heldout_holders = ten$adjusted)
    for (age_band in c("20代以下", "30～59歳", "60歳以上")) {
      denominator <- sum(nonholder & age == age_band)
      count <- sum(age[selected] == age_band)
      age_rates[[length(age_rates) + 1L]] <- data.frame(
        version, age_band, eligible = denominator, selected = count, selected_pct = 100 * count / denominator)
    }
  }
  tables <- list(audit = data.frame(metric = names(facts), value = unname(facts)),
                 period20 = period20, mh_risk_ratio = ratios, roster = do.call(rbind, overlaps),
                 roster_profile = do.call(rbind, profiles), forward_windows = forward,
                 forward_totals = totals, model_comparison = do.call(rbind, comparisons),
                 age_selection = do.call(rbind, age_rates), period_sensitivity = do.call(rbind, sensitivity))
  if (!dir.exists(output_dir) && !dir.create(output_dir, recursive = TRUE))
    stop("出力先を作成できません。")
  for (name in names(tables))
    write.csv(tables[[name]], file.path(output_dir, paste0(name, ".csv")),
              row.names = FALSE, fileEncoding = "UTF-8")
  print(tables$model_comparison, row.names = FALSE)
  message(length(tables), "個の集計表を保存しました：", normalizePath(output_dir))
  invisible(tables)
}

# RStudioでsourceした場合は関数を読み込むだけ。Rscriptで呼んだ場合にのみ実行。
if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) != 2L)
    stop('使用例：Rscript --vanilla kizashi_analysis.R "配布CSVのパス" "結果フォルダー"')
  run_analysis(args[1L], args[2L])
}
