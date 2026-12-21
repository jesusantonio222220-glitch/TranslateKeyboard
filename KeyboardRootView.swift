import SwiftUI

enum KeyboardMetrics {
    static let barHeight: CGFloat = 44
    static let rowHeight: CGFloat = 54
    static var totalHeight: CGFloat { barHeight + 1 + rowHeight * 4 + 4 }
}

extension Color {
    static let keyLetter = Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 0.42, alpha: 1) : .white })
    static let keySpecial = Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 0.26, alpha: 1) : UIColor(white: 0.68, alpha: 1) })
    static let keyboardBackground = Color(UIColor { $0.userInterfaceStyle == .dark
        ? UIColor(white: 0.12, alpha: 1)
        : UIColor(red: 0.82, green: 0.84, blue: 0.86, alpha: 1) })
}

struct KeyboardRootView: View {
    @ObservedObject var vm: KeyboardViewModel

    var body: some View {
        VStack(spacing: 0) {
            SuggestionBarView(vm: vm)
                .frame(height: KeyboardMetrics.barHeight)
            Divider()
            KeysView(vm: vm)
        }
        .background(Color.keyboardBackground.ignoresSafeArea())
    }
}
