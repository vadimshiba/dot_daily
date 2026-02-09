import SwiftUI

enum AppTheme {
    static let ink = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
        ? UIColor(red: 0.95, green: 0.95, blue: 0.98, alpha: 1.0)
        : UIColor(red: 0.12, green: 0.12, blue: 0.16, alpha: 1.0)
    })

    static let paper = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
        ? UIColor(red: 0.08, green: 0.09, blue: 0.12, alpha: 1.0)
        : UIColor(red: 0.99, green: 0.97, blue: 0.94, alpha: 1.0)
    })

    static let paperSoft = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
        ? UIColor(red: 0.12, green: 0.13, blue: 0.16, alpha: 1.0)
        : UIColor(red: 0.98, green: 0.97, blue: 0.96, alpha: 1.0)
    })

    static let accent = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
        ? UIColor(red: 0.39, green: 0.58, blue: 0.98, alpha: 1.0)
        : UIColor(red: 0.20, green: 0.36, blue: 0.86, alpha: 1.0)
    })

    static let accentWarm = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
        ? UIColor(red: 0.98, green: 0.63, blue: 0.36, alpha: 1.0)
        : UIColor(red: 0.93, green: 0.49, blue: 0.25, alpha: 1.0)
    })

    static let accentFresh = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
        ? UIColor(red: 0.34, green: 0.85, blue: 0.62, alpha: 1.0)
        : UIColor(red: 0.16, green: 0.64, blue: 0.48, alpha: 1.0)
    })

    static let shadow = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
        ? UIColor.black.withAlphaComponent(0.6)
        : UIColor.black.withAlphaComponent(0.14)
    })

    static let cardTop = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
        ? UIColor(red: 0.14, green: 0.15, blue: 0.19, alpha: 1.0)
        : UIColor(red: 1.00, green: 1.00, blue: 1.00, alpha: 1.0)
    })

    static let cardBottom = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
        ? UIColor(red: 0.12, green: 0.13, blue: 0.16, alpha: 1.0)
        : UIColor(red: 0.98, green: 0.97, blue: 0.96, alpha: 1.0)
    })

    static let cardStroke = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
        ? UIColor.white.withAlphaComponent(0.08)
        : UIColor.black.withAlphaComponent(0.08)
    })

    static func display(_ size: CGFloat) -> Font {
        .custom("AvenirNext-DemiBold", size: size)
    }

    static func title(_ size: CGFloat) -> Font {
        .custom("AvenirNext-Medium", size: size)
    }

    static func body(_ size: CGFloat) -> Font {
        .custom("AvenirNext-Regular", size: size)
    }
}

struct DiaryBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            LinearGradient(
                colors: colorScheme == .dark
                    ? [AppTheme.paper, AppTheme.paperSoft, Color.black]
                    : [AppTheme.paper, AppTheme.paperSoft, Color.white],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Soft color blobs
            Circle()
                .fill(AppTheme.accent.opacity(colorScheme == .dark ? 0.20 : 0.14))
                .frame(width: 280, height: 280)
                .blur(radius: 40)
                .offset(x: -120, y: -220)

            Circle()
                .fill(AppTheme.accentWarm.opacity(colorScheme == .dark ? 0.18 : 0.12))
                .frame(width: 240, height: 240)
                .blur(radius: 50)
                .offset(x: 140, y: -80)

            Circle()
                .fill(AppTheme.accentFresh.opacity(colorScheme == .dark ? 0.16 : 0.12))
                .frame(width: 220, height: 220)
                .blur(radius: 50)
                .offset(x: 120, y: 220)
        }
        .ignoresSafeArea()
    }
}

extension View {
    func paperCard(cornerRadius: CGFloat = 18) -> some View {
        self
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [AppTheme.cardTop, AppTheme.cardBottom],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(AppTheme.cardStroke, lineWidth: 1)
            )
            .shadow(color: AppTheme.shadow, radius: 16, x: 0, y: 10)
    }
}
