import SwiftUI

struct SettingsView: View {
    @AppStorage("hapticFeedbackEnabled") private var hapticFeedbackEnabled = true
    @AppStorage("defaultDecimalPlaces") private var defaultDecimalPlaces = 2
    @AppStorage("showQuickConversion") private var showQuickConversion = true

    @Environment(\.managedObjectContext) private var viewContext

    @State private var showingDeleteAllAlert = false
    @State private var showingAbout = false

    var body: some View {
        NavigationStack {
            List {
                // 一般設定
                generalSection

                // 表示設定
                displaySection

                // データ管理
                dataSection

                // アプリ情報
                aboutSection
            }
            .navigationTitle("設定")
            .alert("すべての履歴を削除", isPresented: $showingDeleteAllAlert) {
                Button("削除", role: .destructive) {
                    deleteAllHistory()
                }
                Button("キャンセル", role: .cancel) {}
            } message: {
                Text("すべての計算履歴が削除されます。この操作は取り消せません。")
            }
            .sheet(isPresented: $showingAbout) {
                AboutView()
            }
        }
    }

    // MARK: - General Section

    private var generalSection: some View {
        Section {
            Toggle(isOn: $hapticFeedbackEnabled) {
                HStack {
                    Image(systemName: "hand.tap.fill")
                        .foregroundColor(.appPrimary)
                        .frame(width: 28)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("触覚フィードバック")
                        Text("ボタンタップ時の振動")
                            .font(.caption)
                            .foregroundColor(.appSecondaryText)
                    }
                }
            }
            .tint(.appPrimary)
        } header: {
            Text("一般")
        }
    }

    // MARK: - Display Section

    private var displaySection: some View {
        Section {
            Picker(selection: $defaultDecimalPlaces) {
                Text("1桁").tag(1)
                Text("2桁").tag(2)
                Text("3桁").tag(3)
                Text("4桁").tag(4)
            } label: {
                HStack {
                    Image(systemName: "number")
                        .foregroundColor(.appPrimary)
                        .frame(width: 28)

                    Text("小数点以下の桁数")
                }
            }

            Toggle(isOn: $showQuickConversion) {
                HStack {
                    Image(systemName: "bolt.fill")
                        .foregroundColor(.appPrimary)
                        .frame(width: 28)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("クイック変換を表示")
                        Text("単位変換でよく使う値を表示")
                            .font(.caption)
                            .foregroundColor(.appSecondaryText)
                    }
                }
            }
            .tint(.appPrimary)
        } header: {
            Text("表示")
        }
    }

    // MARK: - Data Section

    private var dataSection: some View {
        Section {
            Button(role: .destructive) {
                showingDeleteAllAlert = true
            } label: {
                HStack {
                    Image(systemName: "trash")
                        .foregroundColor(.red)
                        .frame(width: 28)

                    Text("すべての履歴を削除")
                        .foregroundColor(.red)
                }
            }
        } header: {
            Text("データ管理")
        } footer: {
            Text("計算履歴はこのデバイスにのみ保存されています。削除すると復元できません。")
        }
    }

    // MARK: - About Section

    private var aboutSection: some View {
        Section {
            Button {
                showingAbout = true
            } label: {
                HStack {
                    Image(systemName: "info.circle")
                        .foregroundColor(.appPrimary)
                        .frame(width: 28)

                    Text("このアプリについて")
                        .foregroundColor(.appText)

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 12))
                        .foregroundColor(.appSecondaryText)
                }
            }

            HStack {
                Image(systemName: "app.badge")
                    .foregroundColor(.appPrimary)
                    .frame(width: 28)

                Text("バージョン")

                Spacer()

                Text(appVersion)
                    .foregroundColor(.appSecondaryText)
            }
        } header: {
            Text("アプリ情報")
        }
    }

    // MARK: - Helpers

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    private func deleteAllHistory() {
        PersistenceController.shared.deleteAllHistory()
        HapticFeedback.notification(.success)
    }
}

// MARK: - About View

struct AboutView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 32) {
                    // アプリアイコン
                    VStack(spacing: 16) {
                        Image(systemName: "function")
                            .font(.system(size: 60, weight: .medium))
                            .foregroundColor(.white)
                            .frame(width: 120, height: 120)
                            .background(
                                LinearGradient(
                                    colors: [.orange, .red],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .cornerRadius(28)
                            .shadow(color: .orange.opacity(0.3), radius: 10, x: 0, y: 5)

                        VStack(spacing: 4) {
                            Text("現場計算Pro")
                                .font(.system(size: 24, weight: .bold))

                            Text("建設・製造業の現場専門計算アプリ")
                                .font(.system(size: 14))
                                .foregroundColor(.appSecondaryText)
                        }
                    }
                    .padding(.top, 20)

                    // 機能一覧
                    VStack(alignment: .leading, spacing: 16) {
                        Text("主な機能")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.appSecondaryText)

                        FeatureRow(icon: "angle", color: .slopeColor, title: "勾配・角度計算", description: "屋根勾配、階段勾配の計算")
                        FeatureRow(icon: "ruler.fill", color: .pitchColor, title: "ピッチ間隔計算", description: "等間隔配置の位置計算")
                        FeatureRow(icon: "drop.fill", color: .materialColor, title: "材料配合計算", description: "塗料、コンクリート、モルタルの配合")
                        FeatureRow(icon: "arrow.left.arrow.right", color: .unitColor, title: "単位変換", description: "尺貫法とメートル法の相互変換")
                        FeatureRow(icon: "clock.arrow.circlepath", color: .gray, title: "計算履歴", description: "過去の計算を保存・参照")
                    }
                    .padding()
                    .background(Color.appSecondaryBackground)
                    .cornerRadius(16)

                    // 特徴
                    VStack(alignment: .leading, spacing: 12) {
                        Text("特徴")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.appSecondaryText)

                        VStack(alignment: .leading, spacing: 8) {
                            FeatureBullet(text: "完全オフライン動作（通信不要）")
                            FeatureBullet(text: "手袋でも操作しやすい大きなボタン")
                            FeatureBullet(text: "見やすい大きな結果表示")
                            FeatureBullet(text: "ダークモード対応")
                            FeatureBullet(text: "iPad対応（ユニバーサル）")
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(Color.appSecondaryBackground)
                    .cornerRadius(16)

                    // コピーライト
                    Text("© 2024 現場計算Pro")
                        .font(.system(size: 12))
                        .foregroundColor(.appSecondaryText)
                        .padding(.bottom, 20)
                }
                .padding()
            }
            .background(Color.appBackground)
            .navigationTitle("このアプリについて")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("閉じる") {
                        dismiss()
                    }
                }
            }
        }
    }
}

struct FeatureRow: View {
    let icon: String
    let color: Color
    let title: String
    let description: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundColor(.white)
                .frame(width: 36, height: 36)
                .background(color)
                .cornerRadius(8)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.appText)

                Text(description)
                    .font(.system(size: 12))
                    .foregroundColor(.appSecondaryText)
            }

            Spacer()
        }
    }
}

struct FeatureBullet: View {
    let text: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 14))
                .foregroundColor(.green)

            Text(text)
                .font(.system(size: 14))
                .foregroundColor(.appText)
        }
    }
}

#Preview {
    SettingsView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}

#Preview("About") {
    AboutView()
}
