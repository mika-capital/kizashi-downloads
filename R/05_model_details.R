# 05　推定したロジットモデルの詳細と記述統計（最終報告書 付録A-2・B-2）
# 著者：Mika Limonova
# 01_roster_analysis.R と 03_robustness.R の関数（read_course_data, make_features,
# prepare_bank, roster_specs, score_spec, forward_scores）を先に読み込んで使う。
# 追加パッケージは不要。個人別の値は出力しない。出力はすべて集計表（UTF-8 CSV）。
#
# この章で答える問い
#   1. 保有者と未保有者は、各項目でどう違うか（記述統計）。
#   2. 三つのロジットモデルは、どんな係数を推定したか（係数・標準誤差・オッズ比）。
#   3. 記録区間の固定効果は、どれだけの時期の差を吸収したか。
#   4. 学習に使っていない後続の記録で、各モデルの点数は保有者をどれだけ上位に並べたか
#      （同じ記録区間の中で比べた AUC と AR＝2×AUC−1）。

# 01　推定の詳細 ----------------------------------------------------------------
# fit_score（R/01）と同じ反復・同じ弱いL2罰則で推定し、係数のほかに標準誤差と
# 対数尤度を返す。標準誤差は罰則つきヘッセ行列の逆行列から求める（罰則は10^-4と弱く、
# 通常の最尤推定の標準誤差とほぼ同じ）。
fit_logit_detail <- function(features, y, block = NULL) {
  X <- cbind(intercept = 1, features)
  if (!is.null(block)) {
    period <- factor(block)
    X <- cbind(X, model.matrix(~ period)[, -1L, drop = FALSE])
  }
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
    step <- drop(solve(hessian, crossprod(X, y - prob) - penalty %*% beta))
    beta <- beta + step
    if (max(abs(step)) < 1e-9) break
  }
  if (max(abs(step)) >= 1e-9 || any(!is.finite(beta))) stop("係数が収束しません。")
  prob <- plogis(drop(X %*% beta))
  hessian <- crossprod(X, X * (prob * (1 - prob))) + penalty
  list(beta = beta, se = sqrt(diag(solve(hessian))), parameters = ncol(X),
       loglik = sum(y * log(prob) + (1 - y) * log(1 - prob)))
}

# 説明変数の表示名と比較の基準（make_features の列名に対応）
term_table <- function() {
  data.frame(
    term = c("intercept", "age_30～59歳", "age_60歳以上", "X3_marital_2_既婚", "X3_marital_3_離婚",
             "X4_salary_2_中", "X4_salary_3_高", "X4_salary_X_不明", "log_balance",
             "X7_housing_1_有", "X8_loan_1_有"),
    label = c("切片", "年齢：30〜59歳", "年齢：60歳以上", "婚姻：既婚", "婚姻：離婚",
              "所得：中", "所得：高", "所得：不明", "預金残高：log(1＋円)",
              "住宅ローン：有", "その他ローン：有"),
    reference = c("", "20代以下", "20代以下", "未婚", "未婚", "低", "低", "低",
                  "連続値（1増える＝残高が約2.7倍）", "無", "無"),
    stringsAsFactors = FALSE)
}

# 02　三つのモデルの推定結果 ------------------------------------------------------
# 全45,000件で推定する（名簿の点数と同じ推定）。推定した係数から計算した点数が、
# 名簿に使った点数（score_spec）と一致することを確かめてから出力する。
model_estimates <- function(bank) {
  specs <- roster_specs()
  labels <- term_table()
  rate <- mean(bank$y)
  null_loglik <- sum(bank$y * log(rate) + (1 - bank$y) * log(1 - rate))
  period_only <- fit_logit_detail(matrix(numeric(0), nrow = bank$n, ncol = 0L), bank$y, bank$block)
  coefficients <- list()
  periods <- list()
  fits <- list()
  for (k in seq_len(nrow(specs))) {
    spec <- specs[k, ]
    x <- make_features(bank$d, bank$age, spec$version)
    f <- fit_logit_detail(x, bank$y, if (spec$adjusted) bank$block else NULL)
    attr_terms <- intersect(colnames(x), names(f$beta))
    score <- drop(x[, attr_terms, drop = FALSE] %*% f$beta[attr_terms])
    stopifnot(max(abs(score - score_spec(bank, spec))) < 1e-8)
    terms <- c("intercept", attr_terms)
    est <- f$beta[terms]
    se <- f$se[terms]
    z <- est / se
    lab <- labels[match(terms, labels$term), ]
    coefficients[[k]] <- data.frame(
      roster = spec$roster, term = terms, label = lab$label, reference = lab$reference,
      estimate = unname(est), se = unname(se), z = unname(z), p_value = unname(2 * pnorm(-abs(z))),
      odds_ratio = unname(exp(est)), or_lower95 = unname(exp(est - 1.96 * se)),
      or_upper95 = unname(exp(est + 1.96 * se)), stringsAsFactors = FALSE)
    if (spec$adjusted) {
      g <- grep("^period", names(f$beta), value = TRUE)
      periods[[length(periods) + 1L]] <- data.frame(
        roster = spec$roster, block = c(1L, as.integer(sub("^period", "", g))),
        estimate = c(0, unname(f$beta[g])), se = c(NA, unname(f$se[g])),
        odds_ratio = exp(c(0, unname(f$beta[g]))))
    }
    fits[[k]] <- data.frame(
      roster = spec$roster, label = spec$label, records = bank$n, holders = sum(bank$y),
      attribute_terms = length(attr_terms), period_terms = if (spec$adjusted) 19L else 0L,
      parameters = f$parameters, loglik = f$loglik, aic = 2 * f$parameters - 2 * f$loglik,
      null_loglik = null_loglik, mcfadden_r2 = 1 - f$loglik / null_loglik,
      period_only_loglik = period_only$loglik,
      r2_beyond_period = if (spec$adjusted) 1 - f$loglik / period_only$loglik else NA_real_,
      stringsAsFactors = FALSE)
  }
  list(model_coefficients = do.call(rbind, coefficients),
       model_period_effects = do.call(rbind, periods),
       model_fit = do.call(rbind, fits))
}

# 03　後続の記録での並べ方（AUC・AR） --------------------------------------------
# 前向き検証（R/03 の forward_scores）と同じ窓・同じ点数を使う。保有率は区間ごとに
# 大きく違うため、AUC は同じ記録区間の中の「保有者と未保有者の組」だけで数え、
# 全区間の組を合わせて求める。AR＝2×AUC−1（授業資料の定義）。
auc_within_blocks <- function(score, y, block) {
  parts <- lapply(split(seq_along(y), block), function(i) {
    yi <- y[i]
    n1 <- sum(yi)
    n0 <- length(yi) - n1
    if (!n1 || !n0) return(c(pairs = 0, wins = 0))
    r <- rank(score[i])                      # 同点は平均順位（0.5勝として数える）
    c(pairs = n1 * n0, wins = sum(r[yi == 1L]) - n1 * (n1 + 1) / 2)
  })
  m <- do.call(rbind, parts)
  sum(m[, "wins"]) / sum(m[, "pairs"])
}

forward_auc <- function(bank, fs = forward_scores(bank)) {
  specs <- roster_specs()
  windows <- c(split(seq_len(nrow(fs)), fs$train_end), list(all = seq_len(nrow(fs))))
  rows <- list()
  for (w in names(windows)) {
    i <- windows[[w]]
    for (r in specs$roster) {
      auc <- auc_within_blocks(fs[[r]][i], fs$y[i], fs$block[i])
      rows[[length(rows) + 1L]] <- data.frame(
        window = if (w == "all") "4窓の合計" else paste0("学習", w, "件まで"),
        records = length(i), holders = sum(fs$y[i]), roster = r,
        auc = auc, ar = 2 * auc - 1, stringsAsFactors = FALSE)
    }
  }
  do.call(rbind, rows)
}

# 04　記述統計：保有者と未保有者 --------------------------------------------------
holder_profile <- function(bank) {
  d <- bank$d
  y <- bank$y
  fields <- c(X1_age = "年齢", X2_job = "職種", X3_marital = "婚姻", X4_salary = "所得",
              X5_default = "デフォルト履歴", X7_housing = "住宅ローン", X8_loan = "その他ローン",
              X9_contact = "直近の連絡手段", X13_campaign = "今期の接触回数",
              X15_previous = "前期の接触回数", X16_toutcome = "定期預金")
  rows <- list()
  for (f in names(fields)) {
    v <- d[[f]]
    for (category in sort(unique(v))) {
      rows[[length(rows) + 1L]] <- data.frame(
        field = f, field_label = unname(fields[f]), category = category,
        holders = sum(v == category & y == 1L), nonholders = sum(v == category & y == 0L),
        holder_share = mean(v[y == 1L] == category), nonholder_share = mean(v[y == 0L] == category),
        holding_rate = mean(y[v == category]), stringsAsFactors = FALSE)
    }
  }
  q <- c(0.10, 0.25, 0.50, 0.75, 0.90)
  balance <- do.call(rbind, lapply(list(holders = y == 1L, nonholders = y == 0L,
                                        all = rep(TRUE, length(y))), function(g) {
    b <- d$X6_balance[g]
    v <- quantile(b, q, type = 7, names = FALSE)
    data.frame(records = sum(g), mean_yen = mean(b), zero_share = mean(b == 0),
               p10_yen = v[1], p25_yen = v[2], p50_yen = v[3], p75_yen = v[4], p90_yen = v[5])
  }))
  balance <- cbind(group = c("holders", "nonholders", "all"), balance)
  list(holder_profile = do.call(rbind, rows), balance_quantiles = balance)
}

# 05　実行 --------------------------------------------------------------------
run_model_details <- function(csv_path, output_dir) {
  bank <- prepare_bank(csv_path)
  tables <- c(holder_profile(bank), model_estimates(bank),
              list(forward_auc = forward_auc(bank)))
  if (!dir.exists(output_dir) && !dir.create(output_dir, recursive = TRUE))
    stop("出力先を作成できません。")
  for (name in names(tables))
    write.csv(tables[[name]], file.path(output_dir, paste0(name, ".csv")),
              row.names = FALSE, fileEncoding = "UTF-8")
  message(length(tables), "個の集計表を保存しました：", normalizePath(output_dir))
  invisible(tables)
}
