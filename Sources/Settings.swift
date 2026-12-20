import ServiceManagement
import SwiftUI
import UniformTypeIdentifiers

@MainActor
struct SettingsView: View {
  @ObservedObject var model: Controller
  @State private var search = ""
  @State private var apps: [String: String] = [:]
  @State private var scenario = 1
  @State private var modifier = false
  @State private var confirmReset = false

  private var id: String { model.selectedID }
  private var ids: [String] {
    var values = Set(model.prefs.rules.keys).union(apps.keys)
    if !id.isEmpty { values.insert(id) }
    return values.filter {
      search.isEmpty || name($0).localizedCaseInsensitiveContains(search)
        || $0.localizedCaseInsensitiveContains(search)
    }.sorted { name($0).localizedStandardCompare(name($1)) == .orderedAscending }
  }
  private func name(_ key: String) -> String { apps[key] ?? key }

  private func updateApps() {
    var list = [String: String]()
    for app in NSWorkspace.shared.runningApplications where app.activationPolicy == .regular {
      if let key = app.bundleIdentifier?.lowercased(), accepts(key, []), Preferences.validID(key) {
        list[key] = app.localizedName ?? key
      }
    }
    for key in model.prefs.rules.keys where list[key] == nil {
      if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: key) {
        list[key] = url.deletingPathExtension().lastPathComponent
      }
    }
    apps = list
    if id.isEmpty { model.selectedID = ids.first ?? "" }
  }

  private func choose() {
    let panel = NSOpenPanel()
    panel.allowedContentTypes = [.applicationBundle]
    panel.directoryURL = URL(fileURLWithPath: "/Applications")
    panel.allowsMultipleSelection = false
    guard panel.runModal() == .OK, let url = panel.url else { return }
    guard let key = Bundle(url: url)?.bundleIdentifier?.lowercased(),
      Preferences.validID(key), accepts(key, [])
    else {
      model.note = "Esta aplicación está protegida o no tiene un identificador válido."
      return
    }
    search = ""
    apps[key] = url.deletingPathExtension().lastPathComponent
    model.selectedID = key
  }

  var body: some View {
    VStack(spacing: 0) {
      HStack(spacing: 12) {
        Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 54, height: 54)
          .accessibilityHidden(true)
        VStack(alignment: .leading, spacing: 4) {
          Text("PouchKit").font(.title2.bold())
          Label(
            model.state,
            systemImage: !model.connected
              ? "exclamationmark.triangle"
              : model.prefs.paused ? "pause.circle" : "checkmark.circle"
          ).foregroundStyle(.secondary)
        }
        Spacer()
        if !model.trusted {
          Button("Dar permiso…") { model.permission() }.buttonStyle(.borderedProminent)
        } else if !model.connected && !model.blocked {
          Button("Reintentar") { model.watch() }
        }
        Button(model.prefs.paused ? "Reanudar" : "Pausar") { model.toggle() }.disabled(
          model.blocked)
      }.padding(.horizontal, 22).padding(.vertical, 12)
      Picker("Sección", selection: $model.tab) {
        Text("General").tag(0)
        Text("Aplicaciones").tag(1)
        Text("Probar regla").tag(2)
        Text("Diagnóstico").tag(3)
      }.pickerStyle(.segmented).labelsHidden().padding(.horizontal, 22).padding(.bottom, 12)
      Divider()
      Group {
        switch model.tab {
        case 1: applications
        case 2: simulation
        case 3: diagnostics
        default: general
        }
      }.frame(maxWidth: .infinity, maxHeight: .infinity)
      if !model.note.isEmpty {
        Divider()
        HStack {
          Text(model.note).font(.callout).fixedSize(horizontal: false, vertical: true)
          Spacer()
          Button("Cerrar aviso", systemImage: "xmark") { model.note = "" }.labelStyle(.iconOnly)
            .buttonStyle(.plain)
        }.padding(12)
      }
    }.frame(width: 600, height: 560).background(Color(nsColor: .windowBackgroundColor))
      .task(id: model.tab) { updateApps() }
      .onReceive(
        NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
      ) { _ in
        updateApps()
        model.readLogin()
      }
  }

  private var general: some View {
    Form {
      if model.blocked {
        Section("Ajustes dañados o incompatibles") {
          Text(
            "El filtro está detenido. Recupera una copia o vuelve a los valores iniciales en Diagnóstico."
          )
          Button("Abrir recuperación") { model.tab = 3 }
        }
      } else {
        Section("Al hacer clic en el botón rojo") {
          Picker(
            "Regla general",
            selection: Binding(
              get: { model.prefs.general },
              set: { rule in
                var value = model.prefs
                value.general = rule
                model.apply(value)
              })
          ) {
            Text("Salir de toda la aplicación").tag(Rule.quit)
            Text("Mantener el cierre habitual").tag(Rule.native)
          }
          Text(
            model.prefs.general == .quit
              ? "Un clic solicita salir con todas las ventanas. Mantén Mayús antes de pulsar para cerrar solo una."
              : "macOS controla el botón rojo. Puedes activar PouchKit solo para las apps que elijas."
          )
          .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
          Button("Configurar excepciones…") { model.tab = 1 }
        }
        Section("Al iniciar sesión") {
          Toggle(
            "Abrir PouchKit al iniciar sesión",
            isOn: Binding(get: { model.login }, set: { model.setLogin($0) }))
          if model.loginPending {
            Button("Autorizar en Ajustes del Sistema…") {
              SMAppService.openSystemSettingsLoginItems()
            }
          }
        }
        Section("Privacidad") {
          Text(
            "Accesibilidad permite reconocer el botón bajo el puntero. PouchKit no guarda clics ni envía datos. Finder está protegido."
          )
          .fixedSize(horizontal: false, vertical: true)
          if model.trusted { Button("Abrir Accesibilidad…") { model.permission() } }
        }
      }
    }.formStyle(.grouped)
  }

  private var applications: some View {
    HStack(spacing: 0) {
      VStack(spacing: 8) {
        TextField("Buscar aplicación", text: $search).textFieldStyle(.roundedBorder).padding(
          [.top, .horizontal], 10)
        List(
          selection: Binding<String?>(
            get: { id }, set: { if let key = $0 { model.selectedID = key } })
        ) {
          ForEach(ids, id: \.self) { key in
            HStack {
              Text(name(key)).lineLimit(1)
              Spacer()
              if model.prefs.rules[key] != nil {
                Image(systemName: "slider.horizontal.3").accessibilityLabel("Regla propia")
              }
            }.tag(key)
          }
        }
        HStack {
          Button("Añadir…") { choose() }
          Spacer()
          Button("Actualizar") { updateApps() }
        }.padding([.bottom, .horizontal], 12)
      }.frame(width: 222)
      Divider()
      Form {
        if id.isEmpty {
          Text("Añade una aplicación para empezar.")
        } else {
          Section(name(id)) {
            Text(id).font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
            Picker(
              "Comportamiento",
              selection: Binding<Rule?>(
                get: { model.prefs.rules[id] }, set: { model.setRule($0, id: id) })
            ) {
              Text("Heredar · " + model.prefs.general.label).tag(nil as Rule?)
              ForEach(Rule.allCases, id: \.self) { rule in
                Text(rule.label).tag(Optional(rule)).disabled(
                  rule == .last && id != "com.apple.textedit")
              }
            }.pickerStyle(.radioGroup)
            Button("Probar regla…") { model.tab = 2 }
          }
          if id == "com.apple.textedit" && model.prefs.rules[id] == .last {
            calibration
          } else {
            Text(
              "Última ventana está en pruebas solo para TextEdit. Mantén Mayús para conservar el clic habitual."
            )
            .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
          }
        }
      }.formStyle(.grouped)
    }.disabled(model.blocked)
  }

  private var calibration: some View {
    Section("Última ventana · Experimental") {
      if model.calibration?.verified == true {
        Text(
          "Recuento comprobado para esta sesión. Usa solo ventanas independientes en el mismo escritorio."
        )
        Button("Desactivar comprobación") { model.calibration = nil }
      } else {
        Text(
          "Hasta completar la prueba, se usa el cierre habitual. Pausa PouchKit. Usa documentos vacíos, sin pestañas, en un solo escritorio."
        )
        .fixedSize(horizontal: false, vertical: true)
        let step = model.calibration?.stage ?? 0
        Text(["Abre dos ventanas.", "Cierra una ventana.", "Abre otra ventana."][step])
        Button("Comprobar paso \(step+1) de 3") { model.calibrate() }.disabled(
          !model.prefs.paused || !model.connected)
      }
    }
  }

  private var simulation: some View {
    Form {
      Section("Simulación local") {
        Picker("Aplicación", selection: $model.selectedID) {
          if id.isEmpty { Text("Elige una aplicación").tag("") }
          ForEach(
            Set(apps.keys).union(model.prefs.rules.keys).union([id]).filter { !$0.isEmpty }
              .sorted(), id: \.self
          ) { key in
            Text(name(key)).tag(key)
          }
        }
        Picker("Ventanas", selection: $scenario) {
          Text("Una").tag(1)
          Text("Dos o más").tag(2)
          Text("Recuento incierto").tag(0)
        }.pickerStyle(.segmented)
        Toggle("Mantener Mayús", isOn: $modifier)
      }
      Section("Resultado con los ajustes actuales") {
        let rule = model.prefs.rule(id)
        let ok = model.calibration?.verified == true && model.calibration?.id == id
        let wouldQuit =
          !modifier && model.connected && rule.requestsQuit(windows: scenario, verified: ok)
        Label(
          wouldQuit ? "Solicitar salir de la aplicación" : "Conservar el cierre habitual",
          systemImage: wouldQuit ? "power" : "macwindow"
        ).font(.headline)
        Text(
          !model.connected
            ? model.state
            : modifier
              ? "Mayús tiene prioridad"
              : rule == .last && !ok
                ? "Falta comprobar las ventanas" : model.prefs.reason(id) + " · " + rule.label)
        Text(
          "La simulación no envía clics ni cierra ventanas. En las demás apps, PouchKit conserva su estado actual."
        )
        .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
      }
    }.formStyle(.grouped)
  }

  private var diagnostics: some View {
    Form {
      Section("Preferencias locales") {
        Text(
          "La exportación contiene identificadores de apps. Importar guarda una copia anterior y deja el filtro en pausa."
        )
        .fixedSize(horizontal: false, vertical: true)
        HStack {
          Button("Exportar…") { model.transfer(importing: false) }.disabled(model.blocked)
          Button("Importar…") { model.transfer(importing: true) }
          Button("Recuperar copia") { model.restore() }
        }
        Button("Restablecer ajustes…") { confirmReset = true }
          .confirmationDialog(
            "¿Restablecer las reglas y dejar PouchKit en pausa?", isPresented: $confirmReset
          ) {
            Button("Restablecer", role: .destructive) {
              model.apply(Preferences(paused: true), backup: true, recovering: true)
            }
          }
      }
      Section("Rendimiento del filtro") {
        Button(model.recording ? "Detener y ver resultados" : "Medir en memoria") {
          model.measure()
        }
        Text(
          "Hasta 1.000 tiempos por categoría. No se guardan las posiciones ni los nombres de las apps."
        ).foregroundStyle(.secondary)
        if model.report.count == 5 {
          ForEach(0..<4, id: \.self) { i in
            LabeledContent(
              ["Modificados", "Interceptados", "Otros", "Otros ≥ 45 ms"][i], value: model.report[i])
          }
          Text(model.report[4])
        }
      }
      Text("PouchKit 2.0 · Candidata de prueba").font(.caption).foregroundStyle(.secondary)
    }.formStyle(.grouped)
  }
}
