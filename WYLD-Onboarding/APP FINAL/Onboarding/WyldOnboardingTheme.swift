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

struct WyldButtonStyle: ButtonStyle {
    enum Kind {
        /// Forest green fill, uppercase label ("GET STARTED", "CONTINUE").
        case primary
        /// White outlined, uppercase label ("I ALREADY HAVE AN ACCOUNT").
        case secondary
        /// Black fill, used for Sign in with Apple.
        case apple
        /// White outlined, used for Continue with Google.
        case google
    }

    let kind: Kind
    /// Fully rounded capsule, 52 pt tall, that shrinks slightly when pressed (native iOS feel).
    var pill = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: pill ? 26 : 12, style: .continuous)
        let isUppercase = kind == .primary || kind == .secondary

        configuration.label
            .font(isUppercase ? NewspaperFont.font(.caption).weight(.bold) : NewspaperFont.font(.subheadline).weight(.semibold))
            .tracking(isUppercase ? 1.2 : 0)
            .textCase(isUppercase ? .uppercase : nil)
            .foregroundStyle(foreground)
            .frame(maxWidth: .infinity, minHeight: pill ? 52 : 50)
            .background(background, in: shape)
            .overlay {
                if kind == .secondary || kind == .google {
                    shape.strokeBorder(WyldTheme.fieldBorder)
                }
            }
            .contentShape(shape)
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.45)
            .scaleEffect(pill && configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.2), value: configuration.isPressed)
    }

    private var foreground: Color {
        switch kind {
        case .primary, .apple: .white
        case .secondary: .secondary
        case .google: .primary
        }
    }

    private var background: Color {
        switch kind {
        case .primary: WyldTheme.forest
        case .apple: .black
        case .secondary, .google: Color(white: 1, opacity: 0.001)
        }
    }
}

extension ButtonStyle where Self == WyldButtonStyle {
    static func wyld(_ kind: WyldButtonStyle.Kind, pill: Bool = false) -> WyldButtonStyle {
        WyldButtonStyle(kind: kind, pill: pill)
    }
}

/// Chevron back button for screens that live outside the NavigationStack.
struct WyldBackButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "chevron.left")
                .font(NewspaperFont.font(.body).weight(.semibold))
                .foregroundStyle(.primary)
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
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
                .font(NewspaperFont.font(.caption))
                .foregroundStyle(.secondary)
            field
                .font(NewspaperFont.font(.subheadline))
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
                    .font(NewspaperFont.font(.caption))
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
            .font(NewspaperFont.font(.caption))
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
                .font(NewspaperFont.system(size: size, weight: .heavy))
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
                        .font(NewspaperFont.system(size: 34, weight: .light))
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
