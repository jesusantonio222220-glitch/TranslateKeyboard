import SwiftUI

/// La app contenedora es obligatoria (la extensión viaja dentro de ella) y debe
/// aportar algo útil: instrucciones de activación, idioma por defecto y un campo de prueba.
struct OnboardingView: View {
    @State private var testText = ""
    @State private var target = SharedSettings.targetLanguageID

    var body: some View {
        NavigationView {
            Form {
                Section("Activar el teclado") {
                    Text("1. Ajustes › General › Teclado › Teclados › Añadir teclado…")
                    Text("2. Elige «Traductor» y ábrelo en la lista.")
                    Text("3. Activa «Permitir acceso completo» (necesario solo para traducir; puedes escribir sin él).")
                    Button("Abrir Ajustes") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                }
                Section("Idioma de destino") {
                    Picker("Traducir a", selection: $target) {
                        ForEach(Language.all) { Text("\($0.flag) \($0.name)").tag($0.id) }
                    }
                    .onChange(of: target) { SharedSettings.targetLanguageID = $0 }
                }
                Section("Probar") {
                    TextField("Escribe aquí y mantén 🌐 para elegir el teclado", text: $testText)
                }
                Section("Privacidad") {
                    Text("Con «Acceso completo», el texto de la frase que estás escribiendo se envía al servicio de traducción para obtener la traducción. No se guarda en el dispositivo ni se usa en campos de contraseña.")
                        .font(.footnote)
                }
            }
            .navigationTitle("Traductor")
        }
        .navigationViewStyle(.stack)
    }
}
