# 03　名簿の頑健性（最終報告書 第3章 図表8〜11、付録B）
# 著者：Mika Limonova
# 01_roster_analysis.R の関数（read_course_data, make_features, fit_score,
# select_roster, top_ids）を先に読み込んで使う。追加パッケージは不要。
#
# この章で答える問い
#   1. 三つの名簿（現行6項目／時期補正6項目／時期補正4項目）は、誰を選ぶか。
#   2. 後続の記録で、どれだけ保有者を見つけられるか。差は偶然の幅を超えるか。
#   3. 名簿の入れ替わりは、標本のばらつきだけで起こる程度か。
# 個人別の名簿は出力しない。出力はすべて集計表（UTF-8 CSV）。

# 01　共通の準備 ---------------------------------------------------------------
prepare_bank <- function(csv_path) {
  d <- read_course_data(csv_path)
  n <- nrow(d)
  idx <- seq_len(n)
  y <- as.integer(d$X17_ioutcome == "1_有")
  block <- (idx - 1L) %/% 2250L + 1L
  age <- ifelse(d$X1_age %in% c("0_20歳未満", "1_20代"), "20代以下",
                ifelse(d$X1_age == "5_60歳以上", "60歳以上", "30～59歳"))
  nonholder <- y == 0L
  list(d = d, n = n, idx = idx, y = y, block = block, age = age,
       nonholder = nonholder, slots = floor(sum(nonholder) * 0.10 + 0.5))
}

# 比べる名簿の定義。version は make_features() の項目セット、adjusted は
# 推定時に記録区間の固定効果を入れるかどうか（順位付けには使わない）。
roster_specs <- function() {
  data.frame(
    roster = c("current6", "adjusted6", "adjusted4"),
    version = c("initial6", "initial6", "no_age_marital"),
    adjusted = c(FALSE, TRUE, TRUE),
    label = c("現行：6項目・時期未補正", "補正：6項目・時期補正",
              "推奨：4項目・時期補正"),
    stringsAsFactors = FALSE)
}

score_spec <- function(bank, spec, training = bank$idx) {
  x <- make_features(bank$d, bank$age, spec$version)
  fit_score(x, bank$y, training, if (spec$adjusted) bank$block else NULL)
}

# 02　三つの名簿の顔ぶれ（図表8） -------------------------------------------------
roster_options <- function(bank) {
  specs <- roster_specs()
  rosters <- list()
  for (k in seq_len(nrow(specs))) {
    score <- score_spec(bank, specs[k, ])
    rosters[[specs$roster[k]]] <- select_roster(score, bank$nonholder, bank$block, bank$slots)
  }
  d <- bank$d
  profile <- do.call(rbind, lapply(names(rosters), function(r) {
    i <- rosters[[r]]
    data.frame(roster = r, label = specs$label[specs$roster == r], slots = length(i),
               age_under30_share = mean(bank$age[i] == "20代以下"),
               age_30to59_share = mean(bank$age[i] == "30～59歳"),
               age_60plus_share = mean(bank$age[i] == "60歳以上"),
               high_income_share = mean(d$X4_salary[i] == "3_高"),
               balance_median_yen = median(d$X6_balance[i]),
               housing_loan_share = mean(d$X7_housing[i] == "1_有"),
               other_loan_share = mean(d$X8_loan[i] == "1_有"))
  }))
  # 年齢層ごとの選定率（その年齢層の未保有者のうち、名簿に入った割合）
  bands <- c("20代以下", "30～59歳", "60歳以上")
  age_rates <- do.call(rbind, lapply(names(rosters), function(r) {
    i <- rosters[[r]]
    do.call(rbind, lapply(bands, function(b) {
      eligible <- sum(bank$nonholder & bank$age == b)
      data.frame(roster = r, age_band = b, eligible = eligible,
                 selected = sum(bank$age[i] == b),
                 selected_pct = 100 * sum(bank$age[i] == b) / eligible)
    }))
  }))
  pairs <- list(c("current6", "adjusted6"), c("current6", "adjusted4"),
                c("adjusted6", "adjusted4"))
  overlap <- do.call(rbind, lapply(pairs, function(p) {
    a <- rosters[[p[1]]]
    b <- rosters[[p[2]]]
    only_b <- setdiff(b, a)
    only_a <- setdiff(a, b)
    data.frame(from = p[1], to = p[2], slots = length(a), common = length(intersect(a, b)),
               left = length(only_a), entered = length(only_b),
               entered_pct = 100 * length(only_b) / length(a),
               entered_age30to59_share = mean(bank$age[only_b] == "30～59歳"),
               left_age30to59_share = mean(bank$age[only_a] == "30～59歳"),
               entered_age60plus_share = mean(bank$age[only_b] == "60歳以上"),
               left_age60plus_share = mean(bank$age[only_a] == "60歳以上"),
               left_under30_share = mean(bank$age[only_a] == "20代以下"))
  }))
  list(rosters = rosters, roster_profile3 = profile, roster_age_rates3 = age_rates,
       roster_overlap3 = overlap)
}

# 03　後続の記録での比較と不確かさ（図表9） ---------------------------------------
# 01の validate_forward と同じ窓・同じ枠数。各窓で学習した得点を保存し、
# 名簿どうしの差を (a) 片方だけが選んだ記録の比較、(b) 区間内の復元抽出で評価する。
forward_scores <- function(bank) {
  specs <- roster_specs()
  out <- list()
  for (end in c(27000L, 31500L, 36000L, 40500L)) {
    training <- seq_len(end)
    test <- end + seq_len(4500L)
    s <- sapply(seq_len(nrow(specs)), function(k) score_spec(bank, specs[k, ], training)[test])
    colnames(s) <- specs$roster
    out[[length(out) + 1L]] <- data.frame(train_end = end, idx = test,
                                          block = bank$block[test], y = bank$y[test], s)
  }
  do.call(rbind, out)
}

# 区間ごとに上位を選ぶ。同点は記録順（key が小さい方）を優先する（01と同じ規則）。
select_in_blocks <- function(score, key, group, share) {
  groups <- split(seq_along(score), group)
  slots <- vapply(groups, function(i) floor(length(i) * share + 0.5), numeric(1))
  unlist(Map(function(i, k) i[order(-score[i], key[i])[seq_len(k)]], groups, slots),
         use.names = FALSE)
}

forward_compare <- function(fs, shares = c(0.05, 0.10, 0.15, 0.20, 0.30),
                            pairs = list(c("current6", "adjusted6"),
                                         c("current6", "adjusted4"),
                                         c("adjusted6", "adjusted4"))) {
  rows <- list()
  for (share in shares) {
    picked <- lapply(c(current6 = "current6", adjusted6 = "adjusted6", adjusted4 = "adjusted4"),
                     function(r) select_in_blocks(fs[[r]], fs$idx,
                                                  paste(fs$train_end, fs$block), share))
    for (p in pairs) {
      a <- picked[[p[1]]]
      b <- picked[[p[2]]]
      only_a <- setdiff(a, b)
      only_b <- setdiff(b, a)
      ya <- fs$y[only_a]
      yb <- fs$y[only_b]
      diff <- sum(yb) - sum(ya)
      se <- sqrt(sum(ya) * (1 - mean(ya)) + sum(yb) * (1 - mean(yb)))
      rows[[length(rows) + 1L]] <- data.frame(
        share = share, from = p[1], to = p[2], selected = length(a),
        holders_from = sum(fs$y[a]), holders_to = sum(fs$y[b]), diff = diff,
        discordant_each = length(only_a), holders_only_from = sum(ya),
        holders_only_to = sum(yb), lower95 = diff - 1.96 * se, upper95 = diff + 1.96 * se)
    }
  }
  do.call(rbind, rows)
}

# 区間（2,250件）の中で記録を復元抽出し、同じ枠数で選び直す。
forward_bootstrap <- function(fs, reps = 1000L, seed = 20261125L,
                              shares = c(0.10, 0.20)) {
  set.seed(seed)
  strata <- split(seq_len(nrow(fs)), paste(fs$train_end, fs$block))
  res <- list()
  for (share in shares) {
    draws <- matrix(NA_real_, reps, 3, dimnames = list(NULL, c("adj6_minus_cur6",
                                                                "adj4_minus_cur6",
                                                                "adj4_minus_adj6")))
    for (r in seq_len(reps)) {
      found <- c(current6 = 0, adjusted6 = 0, adjusted4 = 0)
      for (g in strata) {
        i <- g[sample.int(length(g), length(g), replace = TRUE)]
        k <- floor(length(i) * share + 0.5)
        for (m in names(found)) {
          top <- i[order(-fs[[m]][i], fs$idx[i])[seq_len(k)]]
          found[m] <- found[m] + sum(fs$y[top])
        }
      }
      draws[r, ] <- c(found["adjusted6"] - found["current6"],
                      found["adjusted4"] - found["current6"],
                      found["adjusted4"] - found["adjusted6"])
    }
    res[[length(res) + 1L]] <- data.frame(
      share = share, comparison = colnames(draws),
      mean_diff = colMeans(draws),
      lower95 = apply(draws, 2, quantile, 0.025),
      upper95 = apply(draws, 2, quantile, 0.975),
      share_positive = colMeans(draws > 0), reps = reps, row.names = NULL)
  }
  do.call(rbind, res)
}

# 04　入れ替わりは標本のばらつきで説明できるか（図表10） ---------------------------
# 区間ごとに記録を復元抽出して推定し直し、復元抽出する前の未保有者から同じ枠数で選ぶ。
# 「同じ方法のまま推定し直しただけで何人入れ替わるか」と「補正の有無で何人入れ替わるか」
# を同じ抽出の中で比べる。
roster_stability <- function(bank, base_rosters, reps = 200L, seed = 20261125L) {
  set.seed(seed)
  specs <- roster_specs()
  strata <- split(bank$idx, bank$block)
  out <- matrix(NA_real_, reps, 5, dimnames = list(NULL, c(
    "resample_current6", "resample_adjusted6", "resample_adjusted4",
    "correction_6items", "adjusted6_vs_adjusted4")))
  for (r in seq_len(reps)) {
    boot <- unlist(lapply(strata, function(i) i[sample.int(length(i), length(i), TRUE)]),
                   use.names = FALSE)
    rost <- list()
    for (k in seq_len(nrow(specs))) {
      score <- score_spec(bank, specs[k, ], boot)
      rost[[specs$roster[k]]] <- select_roster(score, bank$nonholder, bank$block, bank$slots)
    }
    changed <- function(a, b) length(setdiff(b, a))
    out[r, ] <- c(changed(base_rosters$current6, rost$current6),
                  changed(base_rosters$adjusted6, rost$adjusted6),
                  changed(base_rosters$adjusted4, rost$adjusted4),
                  changed(rost$current6, rost$adjusted6),
                  changed(rost$adjusted6, rost$adjusted4))
  }
  data.frame(quantity = colnames(out), slots = bank$slots,
             median = apply(out, 2, median),
             lower95 = apply(out, 2, quantile, 0.025),
             upper95 = apply(out, 2, quantile, 0.975),
             median_pct = 100 * apply(out, 2, median) / bank$slots,
             reps = reps, row.names = NULL)
}

# 05　接触回数と保有（第1章 図表2） ----------------------------------------------
# 今期の接触回数ごとの保有率と、同じ区間で比べた比（3回以上／1回）。
# 接触回数はくじで決めていないため、追加の電話の効果ではなく現状の記述として扱う。
contact_profile <- function(bank) {
  d <- bank$d
  rates <- aggregate(cbind(records = 1L, holders = bank$y) ~ campaign,
                     data.frame(campaign = d$X13_campaign, y = bank$y), sum)
  rates$rate <- rates$holders / rates$records
  rates$nonholders <- vapply(rates$campaign, function(k)
    sum(bank$nonholder & d$X13_campaign == k), numeric(1))
  ratio <- mh_ratio(bank$y, d$X13_campaign == "3回以上", d$X13_campaign == "1回", bank$block)
  ratio$comparison <- "今期の接触 3回以上／1回"
  list(contact_rates = rates, contact_mh = ratio)
}

# 06　記録区間ごとの年齢構成（第1章 図表4） ----------------------------------------
# 保有率の高い後半の区間に、どの年齢層の記録が集まっているか。
period_age_profile <- function(bank) {
  do.call(rbind, lapply(split(bank$idx, bank$block), function(i) {
    data.frame(block = bank$block[i[1L]], records = length(i), holders = sum(bank$y[i]),
               rate = mean(bank$y[i]),
               age60plus_share = mean(bank$age[i] == "60歳以上"),
               age30to59_share = mean(bank$age[i] == "30～59歳"),
               under30_share = mean(bank$age[i] == "20代以下"))
  }))
}

run_robustness <- function(csv_path, output_dir, reps_forward = 1000L, reps_roster = 200L) {
  bank <- prepare_bank(csv_path)
  options3 <- roster_options(bank)
  fs <- forward_scores(bank)
  contact <- contact_profile(bank)
  tables <- list(
    period_age = period_age_profile(bank),
    contact_rates = contact$contact_rates,
    contact_mh = contact$contact_mh,
    roster_profile3 = options3$roster_profile3,
    roster_age_rates3 = options3$roster_age_rates3,
    roster_overlap3 = options3$roster_overlap3,
    forward_compare = forward_compare(fs),
    forward_bootstrap = forward_bootstrap(fs, reps_forward),
    roster_stability = roster_stability(bank, options3$rosters, reps_roster))
  if (!dir.exists(output_dir) && !dir.create(output_dir, recursive = TRUE))
    stop("出力先を作成できません。")
  for (name in names(tables))
    write.csv(tables[[name]], file.path(output_dir, paste0(name, ".csv")),
              row.names = FALSE, fileEncoding = "UTF-8")
  message(length(tables), "個の集計表を保存しました：", normalizePath(output_dir))
  invisible(tables)
}
