import SwiftUI

/// Tecla que reacciona al TOCAR (touch-down), como el teclado del sistema.
struct KeyView<Label: View>: View {
    let fill: Color
    let onPress: () -> Void
    let onRelease: (() -> Void)?
    let label: Label
    @State private var pressed = false

    init(fill: Color,
         onPress: @escaping () -> Void,
         onRelease: (() -> Void)? = nil,
         @ViewBuilder label: () -> Label) {
        self.fill = fill
        self.onPress = onPress
        self.onRelease = onRelease
        self.label = label()
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 5)
                .fill(fill.opacity(pressed ? 0.55 : 1))
                .shadow(color: Color.black.opacity(0.25), radius: 0, x: 0, y: 1)
            label.foregroundColor(.primary)
        }
        .padding(.horizontal, 2.5)      // el hueco entre teclas también es "tocable"
        .padding(.vertical, 5)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !pressed { pressed = true; onPress() }
                }
                .onEnded { _ in
                    pressed = false
                    onRelease?()
                }
        )
    }
}

struct KeysView: View {
    @ObservedObject var vm: KeyboardViewModel

    private var rows: [[String]] {
        switch vm.mode {
        case .letters:
            return [["q","w","e","r","t","y","u","i","o","p"],
                    ["a","s","d","f","g","h","j","k","l","ñ"],
                    ["z","x","c","v","b","n","m"]]
        case .numbers:
            return [["1","2","3","4","5","6","7","8","9","0"],
                    ["-","/",":",";","(",")","$","&","@","\""],
                    [".",",","?","!","'"]]
        case .symbols:
            return [["[","]","{","}","#","%","^","*","+","="],
                    ["_","\\","|","~","<",">","€","£","¥","•"],
                    [".",",","?","!","'"]]
        }
    }

    private var shiftIcon: String {
        switch vm.shift {
        case .off:  return "shift"
        case .once: return "shift.fill"
        case .caps: return "capslock.fill"
        }
    }

    var body: some View {
        GeometryReader { geo in
            let unit = geo.size.width / 10
            VStack(spacing: 0) {
                letterRow(rows[0], unit: unit)
                letterRow(rows[1], unit: unit)
                thirdRow(unit: unit)
                bottomRow(unit: unit)
            }
        }
        .frame(height: KeyboardMetrics.rowHeight * 4)
    }

    // MARK: Filas

    private func letterRow(_ keys: [String], unit: CGFloat) -> some View {
        HStack(spacing: 0) {
            ForEach(keys, id: \.self) { letterKey($0).frame(width: unit) }
        }
        .frame(height: KeyboardMetrics.rowHeight)
    }

    private func thirdRow(unit: CGFloat) -> some View {
        HStack(spacing: 0) {
            leftSpecialKey.frame(width: unit * 1.4)
            Spacer(minLength: 0)
            ForEach(rows[2], id: \.self) { letterKey($0).frame(width: unit) }
            Spacer(minLength: 0)
            KeyView(fill: .keySpecial, onPress: vm.beginBackspace, onRelease: vm.endBackspace) {
                Image(systemName: "delete.left").font(.system(size: 18))
            }
            .frame(width: unit * 1.4)
        }
        .frame(height: KeyboardMetrics.rowHeight)
    }

    private func bottomRow(unit: CGFloat) -> some View {
        HStack(spacing: 0) {
            KeyView(fill: .keySpecial, onPress: { vm.setMode(vm.mode == .letters ? .numbers : .letters) }) {
                Text(vm.mode == .letters ? "123" : "ABC").font(.system(size: 16))
            }
            .frame(width: unit * 1.3)

            GlobeKey(controller: vm.controller).frame(width: unit * 1.3)   // 🌐 obligatorio

            KeyView(fill: .keyLetter, onPress: vm.space) {
                Text("espacio").font(.system(size: 16))
            }
            .frame(maxWidth: .infinity)

            KeyView(fill: .keySpecial, onPress: vm.returnKey) {
                Image(systemName: "return").font(.system(size: 18))
            }
            .frame(width: unit * 2.2)
        }
        .frame(height: KeyboardMetrics.rowHeight)
    }

    // MARK: Teclas

    private func letterKey(_ key: String) -> some View {
        KeyView(fill: .keyLetter, onPress: { vm.type(key) }) {
            Text(vm.mode == .letters && vm.shift != .off ? key.uppercased() : key)
                .font(.system(size: 22))
        }
    }

    @ViewBuilder
    private var leftSpecialKey: some View {
        switch vm.mode {
        case .letters:
            KeyView(fill: .keySpecial, onPress: vm.tapShift) {
                Image(systemName: shiftIcon).font(.system(size: 18))
            }
        case .numbers:
            KeyView(fill: .keySpecial, onPress: { vm.setMode(.symbols) }) {
                Text("#+=").font(.system(size: 15))
            }
        case .symbols:
            KeyView(fill: .keySpecial, onPress: { vm.setMode(.numbers) }) {
                Text("123").font(.system(size: 15))
            }
        }
    }
}
