import ReplayKit
import Vision
import UserNotifications
import CoreImage
import AVFoundation

class SampleHandler: RPBroadcastSampleHandler {
    private var ultimoProcessamento = Date.distantPast
    private var ultimaChave = ""
    private var processando = false
    private let voz = AVSpeechSynthesizer()
    private let contextoCI = CIContext(options: [.useSoftwareRenderer: false])

    override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
        avisar(titulo: "Farol ligado", corpo: "Lendo a tela. Quando uma oferta aparecer, eu aviso aqui.")
    }

    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        guard sampleBufferType == .video, !processando else { return }
        let agora = Date()
        guard agora.timeIntervalSince(ultimoProcessamento) >= 0.7 else { return }
        ultimoProcessamento = agora
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        processando = true

        // Recorta a metade inferior (cartão da oferta) e reduz, para caber
        // no limite de memória da extensão e o OCR ficar rápido.
        let imagem = CIImage(cvPixelBuffer: pixelBuffer)
        let largura = imagem.extent.width
        let altura = imagem.extent.height
        let recorte = imagem.cropped(to: CGRect(x: 0, y: 0, width: largura, height: altura * 0.62))
        let escala: CGFloat = 900.0 / max(largura, 1)
        let reduzida = recorte.transformed(by: CGAffineTransform(scaleX: escala, y: escala))
        guard let cg = contextoCI.createCGImage(reduzida, from: reduzida.extent) else {
            processando = false
            return
        }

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
        pedido.recognitionLevel = .accurate
        pedido.recognitionLanguages = ["pt-BR"]
        pedido.usesLanguageCorrection = false

        let handler = VNImageRequestHandler(cgImage: cg, options: [:])
        DispatchQueue.global(qos: .userInitiated).async {
            try? handler.perform([pedido])
        }
    }

    private func notificar(_ oferta: Oferta) {
        let cfg = Configuracao.carregar()
        let av = avaliar(oferta, cfg)
        falar("\(av.cor). \(moeda(oferta.valor)). \(moeda(oferta.rsKm)) por quilômetro.")
        avisar(
            titulo: "\(av.cor) \(moeda(oferta.valor))  \(moeda(oferta.rsKm))/km",
            corpo: "\(oferta.categoria) \(String(format: "%.1f", oferta.kmTotal)) km em \(oferta.minTotal) min, \(moeda(oferta.rsHora))/hora, lucro est. \(moeda(av.lucro))"
        )
    }

    private func avisar(titulo: String, corpo: String) {
        let conteudo = UNMutableNotificationContent()
        conteudo.title = titulo
        conteudo.body = corpo
        conteudo.sound = .defaultRingtone
        conteudo.interruptionLevel = .timeSensitive
        conteudo.relevanceScore = 1.0
        let pedido = UNNotificationRequest(identifier: UUID().uuidString, content: conteudo, trigger: nil)
        UNUserNotificationCenter.current().add(pedido)
    }
}

extension SampleHandler {
    func falar(_ texto: String) {
        let sessao = AVAudioSession.sharedInstance()
        try? sessao.setCategory(.playback, mode: .voicePrompt, options: [.duckOthers])
        try? sessao.setActive(true)
        let fala = AVSpeechUtterance(string: texto)
        fala.voice = AVSpeechSynthesisVoice(language: "pt-BR")
        fala.rate = 0.55
        voz.speak(fala)
    }
}
