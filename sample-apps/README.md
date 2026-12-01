# 試用版サンプルプログラム（A銀行向けデモアプリ一式）

投信営業ナビ《キザシ》最終報告書（4.2節・付録F）で提案する、お客さま向け「いつ診断」および支店担当者向け「今日の5件」のクライアント確認用サンプルプログラム一式。

## 1. 今すぐ試用できる公開リンク

- **統合配布ポータル（GitHub Pages）**: https://mika-capital.github.io/kizashi-downloads/
- **Webブラウザ即時試用（インストール不要）**:
  - お客さま画面「いつ診断」: https://kizashi-mika.mklmnv.chatgpt.site/customer.html
  - 支店担当者画面「今日の5件」: https://kizashi-mika.mklmnv.chatgpt.site/app?demo=1

## 2. 端末別パッケージ一覧（`downloads/`・Releases）

| アプリ | 対象環境 | パッケージ | 取得・試用リンク |
|---|---|---|---|
| お客さま「いつ診断」 | iOS（iPhone・iPad） | `downloads/kizashi-customer-ios-unsigned.ipa` | https://mika-capital.github.io/kizashi-downloads/?app=customer-ios |
| お客さま「いつ診断」 | Android | `downloads/kizashi-customer-android.apk` | https://mika-capital.github.io/kizashi-downloads/?app=customer-android |
| 支店「今日の5件」 | iOS（iPhone・iPad） | `downloads/kizashi-staff-ios-unsigned.ipa` | https://mika-capital.github.io/kizashi-downloads/?app=staff-ios |
| 支店「今日の5件」 | Android | `downloads/kizashi-staff-android.apk` | https://mika-capital.github.io/kizashi-downloads/?app=staff-android |
| 支店「今日の5件」 | Windows（64-bit） | Release `v1.0-demo`（`kizashi-staff-windows-blue.zip`, 約72.8MB） | https://mika-capital.github.io/kizashi-downloads/?app=staff-windows |
| 支店「今日の5件」 | macOS（Universal） | `downloads/kizashi-staff-mac.zip` | https://mika-capital.github.io/kizashi-downloads/?app=staff-mac |

> 注意：いずれも評価・試用用のデモビルドです。画面に表示される顧客・口座情報はすべて架空のサンプルデータであり、銀行の勘定系・CRM等の実システムには一切接続していません。

## 3. ソースコード構成（`source/`）とビルド手順

- `portal/`: GitHub Pages 配布ポータル（`index.html`, `style.css`, `main.js`, `brand-icon.png`）
- `source/ios.swift`, `source/mac.swift`, `source/build-apple.sh`: Apple 端末（iOS / macOS）向け Swift WebView ラッパー＆ビルドスクリプト
- `source/android/`: Android 向け Gradle プロジェクト
- `source/windows/`: Windows 向け C# / .NET（`Kizashi.csproj`, `Program.cs`）
