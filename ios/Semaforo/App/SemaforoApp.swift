import SwiftUI
import ReplayKit
import UserNotifications

@main
struct SemaforoApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

struct BotaoTransmissao: UIViewRepresentable {
    func makeUIView(context: Context) -> RPSystemBroadcastPickerView {
        let view = RPSystemBroadcastPickerView(frame: CGRect(x: 0, y: 0, width: 60, height: 60))
        view.preferredExtension = "com.lclab.semaforo.extensao"
        view.showsMicrophoneButton = false
        return view
    }
    func updateUIView(_ uiView: RPSystemBroadcastPickerView, context: Context) {}
}

struct ContentView: View {
    @State private var cfg = Configuracao.carregar()

    var body: some View {
        NavigationView {
            Form {
                Section("Monitoramento") {
                    HStack {
                        Text("Ligar leitura de tela")
                        Spacer()
                        BotaoTransmissao().frame(width: 60, height: 60)
                    }
                    Text("Ligue antes de ficar online. A leitura acontece só no seu iPhone, nada é gravado nem enviado.")
                        .font(.footnote).foregroundColor(.secondary)
                }
                Section("Carro e combustível") {
                    TextField("Carro", text: $cfg.nomeCarro)
                    TextField("Combustível", text: $cfg.combustivel)
                    campo("Preço do combustível (R$/litro)", valor: $cfg.precoCombustivel)
                    campo("Consumo (km/litro)", valor: $cfg.consumoKmPorLitro)
                    campo("Manutenção e desgaste (R$/km)", valor: $cfg.custoExtraPorKm)
                    Text("Custo real: \(moeda(cfg.custoKm))/km").bold()
                }
                Section("Suas regras") {
                    campo("Verde a partir de (R$/km)", valor: $cfg.verdeRsKm)
                    campo("Amarelo a partir de (R$/km)", valor: $cfg.amareloRsKm)
                    campo("Passageiro no máximo a (km)", valor: $cfg.kmEmbarqueMax)
                }
                Section {
                    Button("Salvar") { cfg.salvar() }
                    Button("Testar notificação") {
                        let conteudo = UNMutableNotificationContent()
                        conteudo.title = "Farol: teste"
                        conteudo.body = "Se você está vendo isso, as notificações estão funcionando."
                        conteudo.sound = .default
                        UNUserNotificationCenter.current().add(
                            UNNotificationRequest(identifier: UUID().uuidString, content: conteudo, trigger: UNTimeIntervalNotificationTrigger(timeInterval: 2, repeats: false)))
                    }
                }
            }
            .navigationTitle("Semáforo de Corridas")
            .onAppear {
                UNUserNotificationCenter.current()
                    .requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
            }
        }
    }

    private func campo(_ titulo: String, valor: Binding<Double>) -> some View {
        HStack {
            Text(titulo)
            Spacer()
            TextField("", value: valor, format: .number)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 90)
        }
    }
}
