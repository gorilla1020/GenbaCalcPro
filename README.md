# 現場計算Pro

建設・製造業の現場で必要な専門計算を1タップで実行できる買い切り型iOSアプリ

## 概要

現場計算Proは、建設現場や製造現場で頻繁に必要となる専門的な計算を、シンプルな操作で実行できるiOSアプリです。完全オフラインで動作し、手袋をしたままでも操作しやすい大きなボタンと見やすい結果表示を特徴としています。

## 機能一覧

### 1. 勾配・角度計算
- **屋根勾配計算**: 寸/尺（日本の伝統的な勾配表記）から角度を計算
- **階段勾配計算**: 蹴上/踏面から角度を算出、建築基準法の基準チェック付き

### 2. ピッチ間隔計算
- 全体長さと分割数から等間隔位置を算出
- ボルト穴、支柱位置などの計算に対応
- 両端を含む/含まないオプション

### 3. 材料配合計算
- **塗料配合**: 主剤:硬化剤の比率計算（1:1〜10:1）
- **コンクリート配合**: セメント:砂:砂利の配合（標準/富配合/貧配合）
- **モルタル配合**: セメント:砂の配合

### 4. 単位変換
- 尺 ⇔ cm
- 坪 ⇔ m²
- 寸 ⇔ mm

### 5. 計算履歴
- 過去の計算を一覧表示
- 各計算にメモを追加可能
- 日付順・種類別に並び替え
- スワイプで削除

## 技術仕様

| 項目 | 詳細 |
|------|------|
| フレームワーク | SwiftUI |
| データ保存 | Core Data（完全オフライン） |
| 対応OS | iOS 17.0以上 |
| 対応デバイス | iPhone / iPad（ユニバーサル） |
| 画面対応 | 縦画面・横画面対応 |
| ダークモード | 対応 |
| アクセシビリティ | VoiceOver, Dynamic Type対応 |

## プロジェクト構成

```
GenbaCalcPro/
├── GenbaCalcPro.xcodeproj/
│   └── project.pbxproj
├── GenbaCalcPro/
│   ├── App/
│   │   ├── GenbaCalcProApp.swift      # アプリエントリーポイント
│   │   ├── ContentView.swift           # メインTabView
│   │   └── Info.plist                  # アプリ設定
│   ├── Models/
│   │   └── CalculationModels.swift     # データモデル定義
│   ├── Views/
│   │   ├── Calculation/
│   │   │   ├── CalculationListView.swift
│   │   │   ├── SlopeCalculatorView.swift
│   │   │   ├── StairCalculatorView.swift
│   │   │   ├── PitchCalculatorView.swift
│   │   │   ├── MaterialMixView.swift
│   │   │   └── UnitConverterView.swift
│   │   ├── History/
│   │   │   ├── HistoryView.swift
│   │   │   └── HistoryDetailView.swift
│   │   ├── Settings/
│   │   │   └── SettingsView.swift
│   │   └── Components/
│   │       ├── LargeButton.swift
│   │       ├── NumericInputField.swift
│   │       └── ResultDisplayView.swift
│   ├── ViewModels/
│   │   └── HistoryViewModel.swift
│   ├── Services/
│   │   └── CalculationEngine.swift     # 計算ロジック
│   ├── CoreData/
│   │   ├── PersistenceController.swift
│   │   └── GenbaCalcPro.xcdatamodeld/
│   ├── Extensions/
│   │   └── Extensions.swift
│   └── Resources/
│       └── Assets.xcassets/
└── README.md
```

## ビルド手順

### 必要環境
- macOS 14.0以上
- Xcode 15.0以上
- iOS 17.0以上のシミュレーターまたは実機

### ビルド方法

1. **プロジェクトを開く**
   ```bash
   cd GenbaCalcPro
   open GenbaCalcPro.xcodeproj
   ```

2. **署名設定**
   - Xcodeで `GenbaCalcPro` ターゲットを選択
   - Signing & Capabilities タブを開く
   - Team を選択（Apple Developer Programのアカウントが必要）
   - Bundle Identifier を一意のものに変更（例: `com.yourname.genbacalcpro`）

3. **ビルド & 実行**
   - シミュレーターまたは実機を選択
   - `Cmd + R` でビルド＆実行

### TestFlight用ビルド

1. **Archive作成**
   - Product > Archive を選択
   - ビルドが完了するとOrganizerが開く

2. **App Store Connectへアップロード**
   - Organizer で Distribute App を選択
   - App Store Connect を選択
   - Upload を実行

## App Store スクリーンショット推奨サイズ

### iPhone
| デバイス | サイズ (px) |
|----------|------------|
| 6.9" (iPhone 16 Pro Max) | 1320 x 2868 |
| 6.7" (iPhone 15 Plus) | 1290 x 2796 |
| 6.5" (iPhone 11 Pro Max) | 1284 x 2778 |
| 5.5" (iPhone 8 Plus) | 1242 x 2208 |

### iPad
| デバイス | サイズ (px) |
|----------|------------|
| 13" (iPad Pro) | 2064 x 2752 |
| 12.9" (iPad Pro 3rd gen) | 2048 x 2732 |

### 推奨スクリーンショット
1. 計算メニュー画面（全機能一覧）
2. 屋根勾配計算画面（入力と結果）
3. ピッチ間隔計算画面（ビジュアライゼーション付き）
4. 単位変換画面
5. 計算履歴画面

## App Store審査対策

### 想定されるリジェクト理由と対策

#### 1. Guideline 4.2 - Minimum Functionality
**理由**: 機能が少なすぎる、またはWebサイトで代替可能
**対策**:
- 複数の計算機能を統合
- オフライン動作、計算履歴、メモ機能など付加価値を提供
- 現場での使用を想定した大きなUI

#### 2. Guideline 2.1 - App Completeness
**理由**: クラッシュ、未完成な機能
**対策**:
- 全機能の動作テストを実施
- エラーハンドリングを適切に実装
- すべての入力パターンでテスト

#### 3. Guideline 2.3.3 - Accurate Screenshots
**理由**: スクリーンショットが実際のアプリと異なる
**対策**:
- 実際のアプリから撮影したスクリーンショットを使用
- モックアップではなく実機スクリーンショットを推奨

#### 4. Guideline 3.1.1 - In-App Purchase
**理由**: 機能制限や追加機能の購入がある場合
**対策**:
- 買い切りアプリとして全機能を提供
- In-App Purchaseなしで提出

#### 5. Guideline 5.1.1 - Data Collection and Storage
**理由**: プライバシーポリシーの不備
**対策**:
- 個人情報を収集しない（計算データはローカル保存のみ）
- App Store Connect の Privacy セクションで「データ収集なし」を選択

### App Store Connect 設定

```
カテゴリ: ユーティリティ
年齢制限: 4+
価格: 有料（買い切り）
利用可能地域: 日本
言語: 日本語
```

### 必要なメタデータ

**アプリ名**: 現場計算Pro - 建設・製造業専門計算機

**サブタイトル**: 勾配・ピッチ・配合・単位変換

**説明文（例）**:
```
建設・製造業の現場で必要な専門計算を1タップで実行。
手袋をしたままでも使いやすい大きなボタンと見やすい結果表示。
完全オフラインで動作し、現場での使用に最適です。

【主な機能】
・屋根勾配計算（寸勾配⇔角度）
・階段勾配計算（建築基準法チェック付き）
・ピッチ間隔計算（等間隔配置）
・材料配合計算（塗料・コンクリート・モルタル）
・単位変換（尺貫法⇔メートル法）
・計算履歴（メモ機能付き）

【特徴】
・完全オフライン動作
・大きなボタンで手袋でも操作可能
・見やすい大きな結果表示
・ダークモード対応
・iPad対応
```

**キーワード**:
```
建設,製造,計算機,勾配,角度,ピッチ,配合,単位変換,尺,坪,現場,工事
```

## ライセンス

Copyright © 2024 現場計算Pro. All rights reserved.

## 更新履歴

### v1.0.0
- 初回リリース
- 勾配計算機能
- ピッチ間隔計算機能
- 材料配合計算機能
- 単位変換機能
- 計算履歴機能
