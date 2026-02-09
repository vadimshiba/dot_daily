import SwiftUI
import UserNotifications

struct OnboardingView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false
    @State private var animate = false
    @State private var requesting = false
    @State private var errorMessage: String?
    @State private var isDenied: Bool = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            DiaryBackground()
            VStack(spacing: 24) {
                ZStack {
                    Circle()
                        .fill(AppTheme.accent.opacity(0.12))
                        .frame(width: 160, height: 160)
                        .scaleEffect(animate ? 1.05 : 0.95)
                        .animation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true), value: animate)
                    Image(systemName: "calendar.badge.clock")
                        .font(.system(size: 56, weight: .semibold))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(AppTheme.accent)
                        .scaleEffect(animate ? 1.0 : 0.92)
                        .animation(.spring(response: 0.8, dampingFraction: 0.8).repeatForever(autoreverses: true), value: animate)
                }
                .padding(.top, 10)

                VStack(spacing: 8) {
                    Text("Добро пожаловать в Мой Дневник")
                        .font(AppTheme.display(22))
                    Text("Организуйте записи, задачи и напоминания в одном месте — спокойно и без лишнего шума.")
                        .multilineTextAlignment(.center)
                        .font(AppTheme.body(14))
                        .foregroundStyle(AppTheme.ink.opacity(0.6))
                        .padding(.horizontal)
                }

                if let message = errorMessage {
                    VStack(spacing: 8) {
                        Text(message)
                            .foregroundStyle(.red)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                        if isDenied {
                            Button {
                                NotificationPermissionHelper.openSystemSettings()
                            } label: {
                                Label("Открыть настройки уведомлений", systemImage: "gear")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(AppTheme.accent)
                            .padding(.horizontal)
                        }
                    }
                }

                Button {
                    requestNotifications()
                } label: {
                    HStack {
                        if requesting { ProgressView().tint(.white) }
                        Text(requesting ? "Запрашиваем..." : "Продолжить")
                            .font(AppTheme.title(16))
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(
                        LinearGradient(
                            colors: [AppTheme.accent, AppTheme.accentWarm],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .shadow(color: AppTheme.shadow, radius: 12, x: 0, y: 8)
                }
                .buttonStyle(.plain)
                .padding(.horizontal)
                .disabled(requesting)

                Button("Напомнить позже") {
                    hasCompletedOnboarding = true
                    dismiss()
                }
                .font(AppTheme.body(14))
                .foregroundStyle(AppTheme.ink.opacity(0.6))
                .padding(.bottom, 8)

                Spacer(minLength: 20)
            }
            .padding(.horizontal, 16)
            .paperCard(cornerRadius: 24)
            .padding(.horizontal, 16)
        }
        .onAppear { animate = true }
    }

    private func requestNotifications() {
        requesting = true
        errorMessage = nil
        isDenied = false
        NotificationPermissionHelper.getStatus { status in
            DispatchQueue.main.async {
                switch status {
                case .authorized, .provisional, .ephemeral:
                    self.requesting = false
                    self.hasCompletedOnboarding = true
                    self.dismiss()
                case .denied:
                    self.requesting = false
                    self.isDenied = true
                    self.errorMessage = "Уведомления отключены. Включите их в настройках системы или продолжите без них."
                case .notDetermined:
                    NotificationPermissionHelper.requestAuthorization { newStatus in
                        DispatchQueue.main.async {
                            self.requesting = false
                            switch newStatus {
                            case .authorized, .provisional, .ephemeral:
                                self.hasCompletedOnboarding = true
                                self.dismiss()
                            case .denied:
                                self.isDenied = true
                                self.errorMessage = "Уведомления отключены. Включите их в настройках системы или продолжите без них."
                            case .notDetermined:
                                // Если система не показывает диалог — скипаем как вы просили
                                self.hasCompletedOnboarding = true
                                self.dismiss()
                            }
                        }
                    }
                }
            }
        }
    }
}

#if os(macOS)
import AppKit
struct VisualEffectView: NSViewRepresentable {
    let material: NSVisualEffectView.Material
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.state = .active
        view.blendingMode = .behindWindow
        return view
    }
    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}
#endif

#Preview {
    OnboardingView()
}
