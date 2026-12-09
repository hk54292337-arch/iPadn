// iPadn — 卡密激活页（新增文件）
// 基于 mengangs/ipadn 修改，仍按 GNU General Public License v2.0 (GPL-2.0) 开源。
//
// 未授权时全屏显示：先买卡密 → 输入卡密 → 调 LicenseManager.activate(code:) →
// 成功保存 token 并进入主界面；失败直接显示服务端返回的 message。
// 没有有效 token 绝不进主界面（入口分流在 iPadnApp.swift，不留后门）。
//
// 样式对齐 iPadn 原生设置页：系统字体、Form 分组、.tint 跟随 App 主色；
// 购买入口用应用内 SFSafariViewController 打开，不跳出 App；
// 按钮只写“购卡点我”，不在界面上显示购买链接地址。

import SafariServices
import SwiftUI

/// 应用内 Safari 打开购买页（不跳出 App）。
struct SafariView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        SFSafariViewController(url: url)
    }

    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}

struct LicenseActivationView: View {
    @ObservedObject var manager: LicenseManager = .shared

    @State private var code = ""
    @State private var errorMessage: String?
    @State private var isBusy = false
    @State private var activatedPlan: String?
    @State private var showPurchase = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 12) {
                            Image(systemName: "key.fill")
                                .font(.system(size: 28, weight: .semibold))
                                .foregroundStyle(.tint)
                                .frame(width: 52, height: 52)
                                .background(.tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            VStack(alignment: .leading, spacing: 2) {
                                Text("iPadn 需要激活")
                                    .font(.headline)
                                Text("先购买卡密，再输入卡密激活后使用。")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Text("一台设备激活一次，换设备需要重新激活。")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }

                Section {
                    Button {
                        showPurchase = true
                    } label: {
                        Label("购卡点我", systemImage: "cart")
                    }
                    .disabled(isBusy)
                } footer: {
                    Text("第 1 步：点上面购买卡密　·　第 2 步：在下面输入卡密激活")
                }

                Section {
                    TextField("请输入卡密", text: $code)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .disabled(isBusy)
                        .onSubmit { Task { await activate() } }

                    if let activatedPlan {
                        Text("激活成功：\(activatedPlan)")
                            .foregroundStyle(.green)
                    }

                    if let errorMessage {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                    }

                    Button {
                        Task { await activate() }
                    } label: {
                        HStack {
                            Spacer()
                            Text(isBusy ? "激活中…" : "激活")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                    .disabled(code.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isBusy)
                }
            }
            .navigationTitle("卡密激活")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showPurchase) {
                SafariView(url: LicenseManager.PURCHASE_URL)
            }
        }
    }

    private func activate() async {
        let trimmed = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isBusy else { return }
        isBusy = true
        errorMessage = nil
        activatedPlan = nil
        defer { isBusy = false }
        do {
            let result = try await manager.activate(code: trimmed)
            activatedPlan = result.plan ?? "已激活"
            // manager.isLicensed 已置 true，iPadnApp 会自动切到主界面。
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
