import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Hides the on-screen keyboard by resigning whichever field is focused.
func dismissKeyboard() {
    #if os(iOS) || os(visionOS)
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    #endif
}

/// Shared colors and styling for the WYLD brand.
enum WyldTheme {
    // WYLD vintage palette: deep olive-forest, olive-tinted paper, muted burgundy.
    static let forest = Color(red: 0x3F / 255, green: 0x5A / 255, blue: 0x2A / 255)
    static let mint = Color(red: 0xE6 / 255, green: 0xE4 / 255, blue: 0xCC / 255)
    static let error = Color(red: 0x8C / 255, green: 0x3A / 255, blue: 0x2E / 255)
    static let fieldBorder = Color.secondary.opacity(0.25)
    static let horizontalPadding: CGFloat = 24
}

// MARK: - Buttons

/// Onboarding buttons, built from the system Liquid Glass button styles so they look and
/// behave like iOS's own (capsule, full width, extra-large, press and disabled states).
enum WyldButtonKind {
    /// Forest green filled capsule: the main action ("Get Started", "Continue").
    case primary
    /// Plain forest-green text, no box: the quieter choice ("I already have an account").
    case secondary
    /// Black filled capsule, for Sign in with Apple.
    case apple
    /// Clear glass capsule, for Continue with Google.
    case google
}

extension View {
    @ViewBuilder
    func wyldButton(_ kind: WyldButtonKind) -> some View {
        switch kind {
        case .primary:
            buttonStyle(.glassProminent)
                .tint(WyldTheme.forest)
                .wyldButtonSize()
        case .apple:
            buttonStyle(.glassProminent)
                .tint(.black)
                .wyldButtonSize()
        case .google:
            buttonStyle(.glass)
                .wyldButtonSize()
        case .secondary:
            buttonStyle(.borderless)
                .tint(WyldTheme.forest)
                .fontWeight(.semibold)
                .controlSize(.large)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
    }

    fileprivate func wyldButtonSize() -> some View {
        self
            .fontWeight(.semibold)
            .buttonBorderShape(.capsule)
            .controlSize(.extraLarge)
            .buttonSizing(.flexible)
    }
}

/// Round glass back button for screens that live outside the NavigationStack (as in iOS 27 bars).
struct WyldBackButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "chevron.left")
                .fontWeight(.semibold)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .controlSize(.large)
        .tint(.primary)
        .accessibilityLabel("Back")
    }
}

// MARK: - Text fields

/// A caption label above a rounded, bordered input.
/// When `error` is set, the border turns red and the message shows underneath.
struct LabeledField<Field: View>: View {
    let label: LocalizedStringKey
    var error: LocalizedStringKey? = nil
    @ViewBuilder var field: Field

    private var isInvalid: Bool { error != nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(AppFont.font(.caption))
                .foregroundStyle(.secondary)
            field
                .font(AppFont.font(.subheadline))
                .padding(.horizontal, 14)
                .frame(minHeight: 48)
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(
                            isInvalid ? WyldTheme.error : WyldTheme.fieldBorder,
                            lineWidth: isInvalid ? 1.5 : 1
                        )
                }
            if let error {
                Text(error)
                    .font(AppFont.font(.caption))
                    .foregroundStyle(WyldTheme.error)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// Password input with a "Show"/"Hide" toggle on the trailing edge.
struct PasswordField: View {
    @Binding var text: String
    var isNewPassword = false
    @State private var isRevealed = false
    @FocusState private var isFocused: Bool

    #if canImport(UIKit)
    private typealias PlatformContentType = UITextContentType
    #else
    private typealias PlatformContentType = NSTextContentType
    #endif

    /// `.newPassword` triggers Strong Password AutoFill, which blocks focus on simulators
    /// without iCloud Keychain, so it's only used on real devices.
    private var contentType: PlatformContentType {
        #if targetEnvironment(simulator)
        return .password
        #else
        return isNewPassword ? .newPassword : .password
        #endif
    }

    var body: some View {
        HStack {
            Group {
                if isRevealed {
                    TextField("Password", text: $text)
                } else {
                    SecureField("Password", text: $text)
                }
            }
            .labelsHidden()
            .textContentType(contentType)
            .autocorrectionDisabled()
            .plainInputStyle()
            .focused($isFocused)

            Button(isRevealed ? "Hide" : "Show") {
                // Swapping SecureField and TextField drops focus, so restore it
                // once the new field is in place to keep the keyboard up.
                let wasFocused = isFocused
                isRevealed.toggle()
                if wasFocused {
                    Task { isFocused = true }
                }
            }
            .font(AppFont.font(.caption))
            .foregroundStyle(.secondary)
            .buttonStyle(.plain)
        }
    }
}

extension View {
    /// Configures a text field for email entry (keyboard and capitalization are iOS/visionOS only).
    func emailInputStyle() -> some View {
        self
            .textContentType(.emailAddress)
            .autocorrectionDisabled()
            #if os(iOS) || os(visionOS)
            .keyboardType(.emailAddress)
            .textInputAutocapitalization(.never)
            #endif
            .plainInputStyle()
    }

    func plainInputStyle() -> some View {
        self
            .textFieldStyle(.plain)
            #if os(iOS) || os(visionOS)
            .textInputAutocapitalization(.never)
            #endif
    }
}

// MARK: - Branding

/// The Figma "Mark · peaks" glyph above the "WYLD" wordmark.
struct WyldLogo: View {
    var color: Color = WyldTheme.forest
    var size: CGFloat = 22

    var body: some View {
        VStack(spacing: size * 0.1) {
            // Figma: 26×13.5 mark over a 31pt wordmark, so it scales with `size`.
            Image("wyld_logo_mark")
                .resizable()
                .frame(width: size * 26.03 / 31, height: size * 13.51 / 31)
            Text("WYLD")
                .font(AppFont.system(size: size, weight: .heavy))
                .tracking(size * 0.08)
        }
        .foregroundStyle(color)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("WYLD")
    }
}

// MARK: - Artwork

extension Image {
    /// Returns the named image from the asset catalog, or `nil` if it hasn't been added yet.
    static func asset(named name: String) -> Image? {
        #if canImport(UIKit)
        guard UIImage(named: name) != nil else { return nil }
        #elseif canImport(AppKit)
        guard NSImage(named: name) != nil else { return nil }
        #endif
        return Image(name)
    }
}

/// Shows the photo for `assetName` if it exists in Assets.xcassets,
/// otherwise a gradient placeholder with an SF Symbol.
struct AdventureArtwork: View {
    let assetName: String
    let colors: [Color]
    let symbol: String

    var body: some View {
        if let image = Image.asset(named: assetName) {
            image
                .resizable()
                .scaledToFill()
        } else {
            LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
                .overlay {
                    Image(systemName: symbol)
                        .font(AppFont.system(size: 34, weight: .light))
                        .foregroundStyle(.white.opacity(0.55))
                }
        }
    }
}

/// A jagged mountain silhouette. Peaks are normalized (0...1) points within the rect.
struct MountainRange: Shape {
    let peaks: [CGPoint]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        for peak in peaks {
            path.addLine(to: CGPoint(
                x: rect.minX + peak.x * rect.width,
                y: rect.minY + peak.y * rect.height
            ))
        }
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
