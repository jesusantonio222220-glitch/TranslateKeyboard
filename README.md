# Teclado traductor para iOS (Swift + SwiftUI)

Teclado personalizado que traduce lo que escribes y muestra la traducción en su barra superior.
Al tocar la sugerencia, reemplaza tu texto por la traducción.

## 0. Lo que debes saber antes de empezar

1. **No se puede modificar la barra QuickType del sistema.** iOS no lo permite. La barra de sugerencias
   es la de *este* teclado, así que el usuario debe tenerlo seleccionado (se queda en él en todas las apps;
   solo lo cambia con la tecla 🌐). Por eso el proyecto incluye un teclado QWERTY completo (con ñ).
2. **Acceso completo (`RequestsOpenAccess`)**: sin él la extensión no tiene red. El usuario debe activarlo en
   Ajustes. Apple exige que el teclado siga escribiendo sin ese permiso; aquí solo se desactiva la traducción.
3. **Campos seguros** (contraseñas, teléfono…) usan siempre el teclado del sistema. Además el código
   no traduce en campos de correo/URL/numéricos.
4. **`documentContextBeforeInput`** solo da el texto cercano al cursor. Se traduce la línea actual (máx. 280 car.).
5. **API de Apple (framework Translation)**: no es viable con tu toolchain (requiere iOS 17.4+/18 y un Xcode
   mucho más nuevo). Por eso se usa Google Translate o DeepL por HTTPS.

## 1. Compatibilidad con iOS 26 / iOS 27 y tu entorno

**Deployment Target: déjalo en iOS 15.0** (app y extensión). Es el *mínimo* soportado, no la versión
objetivo: una app con target 15.0 corre sin cambios en iOS 26 y 27. Subirlo a 26 solo excluiría usuarios.
Xcode 27 admite deployment targets de iOS 15 a 27, y Apple exige (desde abril de 2027) apps compiladas con
el SDK de iOS 27 y con target iOS 15 o superior; 15.0 cumple.

**`RequestsOpenAccess = true`**: es una clave de Info.plist de iOS 8 en adelante, no depende de la versión de
iOS. No hace falta cambiarla para 26 ni 27. El usuario debe seguir activando *Permitir acceso completo* en Ajustes.

**El cuello de botella es la herramienta, no el código:**

| Pieza | Requisito |
|---|---|
| Xcode 14.2 (el tuyo) | Solo depura en dispositivos hasta iOS 16.2. **No puede instalar en un iPhone con iOS 26/27.** |
| Xcode 26.x | macOS Sequoia 15.6 / Tahoe 26.x |
| Xcode 27 | macOS Tahoe 26.6 o superior y **Mac con Apple silicon** |
| Subir a App Store Connect | Desde el 28 abr 2026, Xcode 26 o superior; desde abril 2027, SDK de iOS 27 |

Tu MacBook Air 2017 llega como máximo a macOS Monterey, así que no puede ejecutar Xcode 26 ni 27.
Opciones: un Mac con Apple silicon (usado o nuevo), un Mac en la nube (p. ej. MacStadium) o CI con imágenes de Xcode 27.
Mientras tanto, el iPhone solo servirá como dispositivo de prueba si sigue en iOS 16.2 o anterior.

**Para cuando compiles con Xcode 26/27:**
- La app contenedora ya usa el ciclo de vida SwiftUI (`@main App`), que está basado en escenas; no necesitas migrar nada.
- Apple ha anunciado que el SDK de iOS 27 quita la opción de excluirse de Liquid Glass; las teclas de este teclado
  usan colores propios, así que revisa visualmente el resultado.
- Se han reportado en foros de Apple (FB24460699) problemas de altura del teclado en las betas de iOS 27
  (hueco extra de ~17 pt tras volver de otra app). No he verificado si persiste en la versión final;
  pruébalo en un dispositivo real.

## 2. Estructura

```
TranslateKeyboard/
├─ App/                         → target "TranslateKeyboard" (app contenedora)
│   ├─ TranslateKeyboardApp.swift
│   └─ OnboardingView.swift
├─ Shared/                      → target membership: app Y extensión
│   ├─ Language.swift
│   └─ SharedSettings.swift
└─ KeyboardExtension/           → target "KeyboardExtension"
    ├─ KeyboardViewController.swift   (UIInputViewController + host SwiftUI)
    ├─ KeyboardViewModel.swift        (textDocumentProxy, debounce, traducción)
    ├─ KeyboardRootView.swift
    ├─ SuggestionBarView.swift        (barra: idioma + traducción)
    ├─ KeysView.swift                 (teclas QWERTY / 123 / símbolos)
    ├─ GlobeButton.swift              (tecla 🌐 obligatoria)
    ├─ TranslationService.swift       (Google / DeepL + caché)
    ├─ Secrets.swift                  (API keys – NO subir a git)
    └─ Info-NSExtension.plist.xml     (bloque para el Info.plist)
```

## 3. Pasos de configuración en Xcode

1. **File › New › Project › iOS › App** → nombre `TranslateKeyboard`, Interface *SwiftUI*, Language *Swift*.
   Bundle ID ejemplo: `com.tuempresa.TranslateKeyboard`.
2. **File › New › Target › iOS › Custom Keyboard Extension** → nombre `KeyboardExtension`
   (Bundle ID `com.tuempresa.TranslateKeyboard.KeyboardExtension`). Acepta *Activate scheme*.
3. Borra los archivos que generó Xcode (`ContentView.swift`, `…App.swift` y el `KeyboardViewController.swift`
   de plantilla) y arrastra los archivos de este paquete a su grupo correspondiente.
   En **Target Membership** (panel derecho):
   - `App/*` → solo la app.
   - `Shared/*` → **app y extensión**.
   - `KeyboardExtension/*.swift` → solo la extensión.
4. Ambos targets: **General › Minimum Deployments = iOS 15.0** (ver sección 1), y selecciona tu *Team* en Signing.
5. **Info.plist de la extensión**: verifica el bloque `NSExtension` con el contenido de
   `Info-NSExtension.plist.xml`. Lo crítico: `RequestsOpenAccess = YES`,
   `NSExtensionPointIdentifier = com.apple.keyboard-service`,
   `NSExtensionPrincipalClass = $(PRODUCT_MODULE_NAME).KeyboardViewController`.
6. **App Group (opcional pero recomendado)**: en ambos targets *Signing & Capabilities › + Capability › App Groups*
   y crea `group.com.tuempresa.translatekeyboard`; actualiza `SharedSettings.appGroupID`.
   Si tu cuenta gratuita no permite la capability, quítala: el idioma se guardará solo dentro de la extensión.
7. **API de traducción** (`Secrets.swift`):
   - *Google*: Google Cloud Console › habilita *Cloud Translation API* › crea una API key (restríngela a la API).
   - *DeepL*: crea cuenta API Free › copia la Auth Key.
   - Elige el proveedor en `TranslationService.shared` (`GoogleTranslateProvider()` o `DeepLProvider()`).
8. **Ejecutar**: selecciona el scheme `KeyboardExtension`, tu iPhone, ▶︎; Xcode pide una app host (Notas, Mensajes).
   La primera vez, en el iPhone: Ajustes › General › Teclado › Teclados › Añadir teclado › *Traductor*
   › toca *Traductor* › **Permitir acceso completo**.
9. En cualquier app: mantén pulsada 🌐 y elige *Traductor*. Escribe una frase en español → tras ~0.5 s
   aparece la traducción arriba; tócala para insertarla. El chip 🇺🇸 EN cambia el idioma de destino.

## 4. Memoria de la extensión

Apple no publica el límite exacto (suele citarse del orden de 50–70 MB); si se supera, iOS mata la extensión
y vuelve el teclado del sistema. Lo que ya hace este código:
- Sin dependencias de terceros, sin imágenes (SF Symbols), sin cargar diccionarios.
- `URLSession.ephemeral` sin caché de disco; `NSCache` limitada a 100 entradas y vaciada con `didReceiveMemoryWarning`.
- Debounce de 450 ms + cancelación de `Task` anteriores; solo 1 petición viva.
- Vigila en Xcode: *Debug navigator › Memory* con la extensión adjunta.

## 5. Checklist App Store

- Tecla 🌐 siempre presente (`handleInputModeList`) ✔
- Funciona sin acceso completo (solo se desactiva la traducción) ✔
- La app contenedora explica cómo activar el teclado y qué datos se envían ✔
- **Política de privacidad** (URL) y *App Privacy* en App Store Connect: declara que el texto que el usuario
  escribe se envía a un tercero (Google/DeepL) para traducirlo. Sin esto, riesgo de rechazo.
- No registres ni almacenes lo que escribe el usuario (el código no lo hace).
- Producción: **no incluyas la API key en el binario**; usa un backend propio que haga de proxy.

## 6. Problemas típicos

| Síntoma | Causa |
|---|---|
| El teclado no aparece en la lista | La extensión no se compiló/instaló; revisa Bundle IDs y que el Info.plist tenga `NSExtension`. |
| Mensaje «Activa Permitir acceso completo» | Falta el permiso en Ajustes › Teclados › Traductor. |
| «No se pudo traducir» | API key inválida/sin cuota, o sin red. Revisa `Secrets.swift` y la consola. |
| Se cierra al abrirlo | Posible exceso de memoria o `NSExtensionPrincipalClass` mal escrito. |
| No se puede archivar | Embebe la extensión en la app (Target app › General › *Frameworks, Libraries…* o *Embed Foundation Extensions*). |

## 7. Mejoras futuras

Autocorrección y sugerencias de palabras (`UITextChecker`), vista previa al pulsar teclas, acentos con
pulsación larga, doble espacio = punto, selector de proveedor en la app, detección de idioma de origen,
más idiomas, y un proxy propio para la clave.
