import ReplayKit
import Vision
import UserNotifications
import CoreImage

class SampleHandler: RPBroadcastSampleHandler {
    private var ultimoProcessamento = Date.distantPast
    private var ultimaChave = ""
    private var processando = false

    override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {}

    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        guard sampleBufferType == .video, !processando else { return }
        let agora = Date()
        guard agora.timeIntervalSince(ultimoProcessamento) >= 0.7 else { return }
        ultimoProcessamento = agora
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        processando = true

        let pedido = VNRecognizeTextRequest { [weak self] request, _ in
            defer { self?.processando = false }
            guard let self,
                  let observacoes = request.results as? [VNRecognizedTextObservation] else { return }
            let texto = observacoes
                .compactMap { $0.topCandidates(1).first?.string }
                .joined(separator: "\n")
            guard let oferta = ParserOferta.extrair(de: texto) else { return }
            let chave = "\(oferta.valor)-\(oferta.kmTotal)-\(oferta.minTotal)"
            guard chave != self.ultimaChave else { return }
            self.ultimaChave = chave
            self.notificar(oferta)
        }
        pedido.recognitionLevel = .fast
        pedido.recognitionLanguages = ["pt-BR"]
        pedido.usesLanguageCorrection = false

        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, options: [:])
        DispatchQueue.global(qos: .userInitiated).async {
            try? handler.perform([pedido])
        }
    }

    private func notificar(_ oferta: Oferta) {
        let cfg = Configuracao.carregar()
        let av = avaliar(oferta, cfg)
        let conteudo = UNMutableNotificationContent()
        conteudo.title = "\(av.cor) \(moeda(oferta.valor))  \(moeda(oferta.rsKm))/km"
        conteudo.body = "\(oferta.categoria) \(String(format: "%.1f", oferta.kmTotal)) km em \(oferta.minTotal) min, \(moeda(oferta.rsHora))/hora, lucro est. \(moeda(av.lucro))"
        conteudo.sound = .default
        conteudo.interruptionLevel = .timeSensitive
        let pedido = UNNotificationRequest(identifier: UUID().uuidString, content: conteudo, trigger: nil)
        UNUserNotificationCenter.current().add(pedido)
    }
}
