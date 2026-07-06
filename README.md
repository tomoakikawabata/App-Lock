# アプリロック 🔒🐣 — ゲーミフィケーション付きアプリロッカー

「選んだアプリを指定した時刻までロックして使えなくする」iPhoneアプリです。
ただ我慢させるのではなく、**集中した時間がそのままゲームの進行になる**設計で、
続けたくなる仕掛け(ストリーク・相棒の育成・バッジ収集)を組み込んでいます。

## できること

- **アプリロック**: FamilyActivityPicker で選んだアプリ/カテゴリ/Webサイトを、指定した解除時刻までブロック(最短15分)
- **自動解除**: 解除時刻になると、アプリを開いていなくても DeviceActivity Extension が自動でロックを解除
- **カスタムロック画面**: ロック中のアプリを開くと、相棒キャラと「あと◯分がまんすれば🪙◯枚」という表示が出る
- **報酬と成長**: 完了するとコイン・XP・ストリークが伸び、相棒が進化する
- **記録**: 週間グラフ・累計集中時間・バッジコレクション

## ゲーミフィケーション設計(万人受けの根拠)

実績のある定番パターンだけを組み合わせ、**罰を与えない**設計にしています。

| 仕掛け | 内容 | 元ネタ(実績) |
|---|---|---|
| 🔥 ストリーク | 1日1回ロックを完了すると連続日数が伸びる。ボーナスコイン付き | Duolingo |
| 🐣 相棒の育成 | 集中1分 = 1XP。レベルが上がると 🥚→🐣→🐥→🐦→🦉→🦅→🐉 と進化 | たまごっち / Forest |
| 🪙 コイン | 集中1分 = 🪙1 + 完了ボーナス + ストリークボーナス | ポイ活・ゲーム全般 |
| 🏅 バッジ | 「三日坊主卒業」「集中の森」など12種類のコレクション | 実績システム全般 |
| 🎯 デイリーゴール | 1日の目標分数をリング表示。達成すると相棒が喜ぶ | Apple Watch リング |
| 🛡️ ロック画面の演出 | ブロック画面に「がまんすれば報酬」と表示し、我慢自体をゲーム化 | 行動経済学(損失回避) |

**万人受けのための意図的な設計判断:**

- **ペナルティなし**: 早期解除してもコインは減らない(そのセッションの報酬がもらえないだけ)。相棒も死なない。罰ゲーム系は刺さる人を選ぶため排除
- **絵文字ベースのビジュアル**: 誰にでも伝わり、好みが分かれるキャラ絵に依存しない
- **ランダム報酬(ガチャ)なし**: 射幸性のある仕掛けは避け、報酬は常に予測可能
- **緊急解除は常に可能**: 自己管理ツールとして、ユーザーを完全に閉じ込めない

## 技術構成

Apple の Screen Time API 3点セットを使った、3ターゲット構成です。

```
┌─────────────────────────────────────────────┐
│ AppLock(アプリ本体・SwiftUI)                │
│  ・FamilyActivityPicker でロック対象を選択     │
│  ・ManagedSettings でシールドを即時適用        │
│  ・DeviceActivity で解除スケジュールを登録      │
│  ・GameEngine が報酬/ストリーク/バッジを計算    │
├─────────────────────────────────────────────┤
│ LockMonitor(DeviceActivityMonitor Extension)│
│  ・解除時刻になったらシールドを自動クリア        │
├─────────────────────────────────────────────┤
│ ShieldConfig(ShieldConfiguration Extension) │
│  ・ロック画面に相棒と残り時間・報酬予告を表示    │
├─────────────────────────────────────────────┤
│ Shared(3ターゲット共通)                     │
│  ・App Group の UserDefaults で状態を共有      │
│  ・GameState / ActiveSession / ShieldController│
└─────────────────────────────────────────────┘
```

- 状態は App Group(`group.com.tomoakikawabata.AppLock`)の UserDefaults に JSON で保存
- シールドは名前付き `ManagedSettingsStore`(`appLockShield`)を共用し、本体とExtensionのどちらからでも解除可能
- 報酬付与はアプリ本体の `GameEngine.reconcile()` に一元化(Extensionはシールド解除のみ担当)。完了時にはローカル通知で「報酬を受け取ろう」と誘導

## セットアップ

**要件: Xcode 16以降 / iOS 17以降の実機**(Family Controls はシミュレータでは動作しません)

1. `AppLock.xcodeproj` を Xcode で開く
2. **3つのターゲットすべて**(AppLock / LockMonitor / ShieldConfig)の Signing & Capabilities で自分の Team を設定
3. Bundle ID を自分のものに変更(Extension は本体のIDのサフィックスにする):
   - `com.example.AppLock` / `com.example.AppLock.LockMonitor` / `com.example.AppLock.ShieldConfig`
4. App Group ID を自分のものに変更(**4箇所**、すべて同じ値にする):
   - `AppLock/AppLock.entitlements`
   - `LockMonitor/LockMonitor.entitlements`
   - `ShieldConfig/ShieldConfig.entitlements`
   - `Shared/AppGroup.swift` の `AppGroup.identifier`
5. 実機で Run し、初回起動時にスクリーンタイムのアクセスを許可

> **Note**: Family Controls の entitlement は開発ビルドではそのまま動きますが、
> App Store 配布には [Apple への申請](https://developer.apple.com/contact/request/family-controls-distribution) が必要です。

## 既知の制約

- DeviceActivity の仕様により、ロックは**最短15分**から
- ロックは自己管理用途です(アプリを削除すれば解除できてしまうため、強制力は本人の意思に依存)
- シールド画面の残り時間表示は、画面が再描画されたタイミングの値です(リアルタイムカウントダウンはExtensionの制約上不可)

## 今後のアイデア

- コインの使い道(相棒のきせかえ、テーマカラー解放)
- ウィジェット / Live Activity で残り時間をホーム画面に表示
- 友だちとストリークを競うランキング
- 繰り返しスケジュール(毎晩22時〜朝7時は自動ロックなど)
