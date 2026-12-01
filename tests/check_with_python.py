"""『キザシ』最終報告書　Python による前向き検証の独立照合（第3章 3.2、付録F）。

必要なもの: Python 3、numpy、pandas、scipy、授業で配布された CP932 の CSV。
python tests/check_with_python.py data/Bank_marketing_training_001.csv --output results/python_check.json
python tests/check_with_python.py data/Bank_marketing_training_001.csv --compare-r results/bank/forward_totals.csv

--compare-r を付けると、R の出力（forward_totals.csv）の8項目・6項目の値と、件数が完全に一致するかを確かめる。

Rの係数を読み込まず、8項目・6項目を各評価窓で学習し直す。保存するのは集計値だけ。
Rの既存の行別参照表が手元にあれば、モデル・学習終点・記録番号・ID・実績をそろえて、
全検証スコアの最大絶対差も計算する。参照表なしでも統計量は計算できる。
"""
import argparse
import json
from pathlib import Path

import numpy as np
import pandas as pd
from scipy.special import expit


BLOCK_SIZE = 2_250
WINDOW_SIZE = 4_500
TRAIN_ENDS = (27_000, 31_500, 36_000, 40_500)
SHARES = (5, 10, 15, 20, 30)
MODELS = ("original8", "initial6")
ALLOWED_DIFFERENCE = 1e-7
LEVELS = {
    "age3": ["20代以下", "30～50代", "60歳以上"],
    "X3_marital": ["1_未婚", "2_既婚", "3_離婚"],
    "X4_salary": ["1_低", "2_中", "3_高", "X_不明"],
    "X7_housing": ["0_無", "1_有"],
    "X8_loan": ["0_無", "1_有"],
    "X13_campaign": ["1回", "2回", "3回以上"],
}
AGE_GROUP = {
    "0_20歳未満": "20代以下", "1_20代": "20代以下", "2_30代": "30～50代",
    "3_40代": "30～50代", "4_50代": "30～50代", "5_60歳以上": "60歳以上",
}


def read_course_data(path):
    data = pd.read_csv(path, encoding="cp932")
    row = np.arange(len(data))
    if len(data) != 45_000 or not data["ID"].str.fullmatch(r"TR\d{8}").all():
        raise ValueError("入力は授業の全45,000行（TR番号付き）が必要です。")
    if not np.array_equal(data["ID"].str[2:].astype(int), row + 1):
        raise ValueError("IDの順番、欠番、重複を確認してください。")
    if not data["X17_ioutcome"].isin(["0_無", "1_有"]).all():
        raise ValueError("投信保有の符号が想定スキーマと異なります。")
    data["age3"] = data["X1_age"].map(AGE_GROUP)
    return data


def feature_matrix(data, version):
    # 先頭水準を基準にする。連絡回数・メール利用は初回案内前には得られないため6項目版から外す。
    columns = []
    for field, levels in LEVELS.items():
        if field == "X13_campaign" and version == "initial6":
            continue
        if not data[field].isin(levels).all():
            raise ValueError(f"想定外の水準または欠損が含まれます: {field}")
        columns.extend(data[field].eq(level).to_numpy() for level in levels[1:])
    if version == "original8":
        if not data["X9_contact"].isin(["1_Tel", "2_e-mail", "X_不明"]).all():
            raise ValueError("連絡手段の水準が想定スキーマと異なります。")
        columns.append(data["X9_contact"].eq("2_e-mail").to_numpy())
    balance = data["X6_balance"].to_numpy(dtype=float)
    if not np.isfinite(balance).all() or np.any(balance < 0):
        raise ValueError("預金残高の欠損・負値を確認してください。")
    columns.append(np.log1p(balance))
    return np.column_stack(columns).astype(float)


def rank_scores(features, outcome, blocks, end, adjusted):
    # 先頭end行のみで二項ロジットを推定。区間固定効果は学習時にだけ使う。
    columns = [np.ones(len(outcome)), *features.T]
    if adjusted:
        columns.extend(blocks == k for k in np.unique(blocks[:end])[1:])
    design = np.column_stack(columns)[:end]
    active = np.ptp(design, axis=0) > 0
    active[0] = True
    design = design[:, active]
    coef = np.zeros(design.shape[1])
    penalty = np.eye(design.shape[1]) * 1e-4
    penalty[0, 0] = 0
    for _ in range(60):
        prob = expit(design @ coef)
        weight = prob * (1 - prob)
        curvature = (design * weight[:, None]).T @ design + penalty
        gradient = design.T @ (outcome[:end] - prob) - penalty @ coef
        step = np.linalg.solve(curvature, gradient)
        coef += step
        if np.max(np.abs(step)) < 1e-9:
            break
    else:
        raise RuntimeError("ロジット推定が収束しませんでした。")
    all_coef = np.zeros(len(columns))
    all_coef[active] = coef
    # 未来の区間切片は未知。評価では顧客属性の線形得点だけで同じ区間内の順位を付ける。
    return features @ all_coef[1:1 + features.shape[1]]


def count_selected(scores, outcome, start, share):
    n_selected = captured = 0
    for first in (start, start + BLOCK_SIZE):
        rows = np.arange(first, first + BLOCK_SIZE)
        # 区間ごとの人数は半端を切り上げる四捨五入。同点は記録順で決める。
        quota = (BLOCK_SIZE * share + 50) // 100
        selected = rows[np.lexsort((rows, -scores[rows]))[:quota]]
        captured += int(outcome[selected].sum())
        n_selected += len(selected)
    return n_selected, captured


def compare_reference(reference, version, model, end, data, outcome, scores):
    group = reference.loc[(reference["version"] == version) &
                          (reference["model"] == model) &
                          (reference["train_end"] == end)].sort_values("idx")
    rows = np.arange(end, end + WINDOW_SIZE)
    consistent = (
        np.array_equal(group["idx"], rows)
        and np.array_equal(group["ID"], data["ID"].iloc[rows])
        and np.array_equal(group["y"], outcome[rows])
        and np.isfinite(group["score"]).all()
    )
    if not consistent:
        raise ValueError(f"参照CSVの行・ID・目的変数・得点を照合できません: {version}/{model}/{end}")
    return float(np.max(np.abs(scores[rows] - group["score"].to_numpy())))


def run(csv_path, reference_path):
    data = read_course_data(csv_path)
    outcome = data["X17_ioutcome"].eq("1_有").to_numpy(dtype=np.int8)
    blocks = np.arange(len(data)) // BLOCK_SIZE
    reference = None
    if reference_path is not None:
        fields = ["ID", "idx", "y", "train_end", "version", "model", "score"]
        reference = pd.read_csv(reference_path, usecols=fields, encoding="utf-8-sig")
        if len(reference) != len(MODELS) * 2 * len(TRAIN_ENDS) * WINDOW_SIZE:
            raise ValueError("参照CSVは2仕様×補正の有無×4窓×4,500件の72,000行を指定してください。")
    result = {"input_rows": len(data), "input_holders": int(outcome.sum()),
              "forward_records": len(TRAIN_ENDS) * WINDOW_SIZE, "models": {}}
    for version in MODELS:
        features = feature_matrix(data, version)
        counts = {share: {"selected": 0, "unadjusted": 0, "adjusted": 0, "window_diffs": []}
                  for share in SHARES}
        differences = []
        for end in TRAIN_ENDS:
            scores = {"unadjusted": rank_scores(features, outcome, blocks, end, False),
                      "adjusted": rank_scores(features, outcome, blocks, end, True)}
            if reference is not None:
                for model, values in scores.items():
                    differences.append(compare_reference(reference, version, model, end,
                                                         data, outcome, values))
            for share in SHARES:
                total, old = count_selected(scores["unadjusted"], outcome, end, share)
                _, new = count_selected(scores["adjusted"], outcome, end, share)
                cell = counts[share]
                cell["selected"] += total
                cell["unadjusted"] += old
                cell["adjusted"] += new
                cell["window_diffs"].append(new - old)
        model_result = {"capacity_percent": counts}
        if differences:
            error = max(differences)
            if error > ALLOWED_DIFFERENCE:
                raise ValueError(f"{version}: 最大絶対差{error:.3g}が許容値{ALLOWED_DIFFERENCE:.0e}を超えました。")
            model_result["reference_scores_compared"] = 2 * len(TRAIN_ENDS) * WINDOW_SIZE
            model_result["max_abs_score_diff"] = error
        result["models"][version] = model_result
    result["reference_check"] = "照合済み" if reference is not None else "参照CSVを省略"
    return result


def compare_with_r(result, totals_path):
    """R の forward_totals.csv と、選定件数・保有者数が完全に一致するかを確かめる。"""
    r = pd.read_csv(totals_path, encoding="utf-8")
    mismatches = []
    for version in MODELS:
        for share in SHARES:
            row = r[(r["version"] == version) & (np.isclose(r["share"], share / 100))]
            if len(row) != 1:
                mismatches.append(f"{version}/{share}%: Rの行がありません")
                continue
            mine = result["models"][version]["capacity_percent"][share]
            for key in ("selected", "unadjusted", "adjusted"):
                if int(row[key].iloc[0]) != int(mine[key]):
                    mismatches.append(f"{version}/{share}%/{key}: R={int(row[key].iloc[0])} Python={mine[key]}")
    return "一致" if not mismatches else mismatches


def main():
    parser = argparse.ArgumentParser(description="授業CSVから8・6項目モデルを独立に推定し、前向き検証を照合します。")
    parser.add_argument("csv", type=Path, help="授業で配布されたCP932形式のCSV")
    parser.add_argument("--reference", type=Path, help="元のR分析の行別予測（前向き検証_予測.csv、任意）")
    parser.add_argument("--compare-r", type=Path, help="Rの出力 results/bank/forward_totals.csv（任意）")
    parser.add_argument("--output", type=Path, help="集計結果を書き出すJSON（省略時は画面表示のみ）")
    args = parser.parse_args()
    if args.output is not None and args.output.resolve() in {
        p.resolve() for p in (args.csv, args.reference, args.compare_r) if p is not None
    }:
        parser.error("出力先と入力ファイルは分けてください。")
    result = run(args.csv, args.reference)
    if args.compare_r is not None:
        result["r_totals_check"] = compare_with_r(result, args.compare_r)
        if result["r_totals_check"] != "一致":
            print(json.dumps(result["r_totals_check"], ensure_ascii=False, indent=2))
            raise SystemExit("R の出力と一致しません。")
    payload = json.dumps(result, ensure_ascii=False, indent=2)
    if args.output is not None:
        args.output.write_text(payload + "\n", encoding="utf-8")
    print(payload)


if __name__ == "__main__":
    main()
