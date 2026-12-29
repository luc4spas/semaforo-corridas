import Foundation

struct Oferta {
    var valor: Double
    var kmEmbarque: Double
    var minEmbarque: Int
    var kmViagem: Double
    var minViagem: Int
    var categoria: String = ""
    var nota: Double? = nil

    var kmTotal: Double { kmEmbarque + kmViagem }
    var minTotal: Int { minEmbarque + minViagem }
    var rsKm: Double { valor / kmTotal }
    var rsHora: Double { valor / (Double(minTotal) / 60.0) }
}

struct Configuracao: Codable {
    var nomeCarro: String = "Uno Way 1.4"
    var combustivel: String = "Gasolina"
    var precoCombustivel: Double = 6.89
    var consumoKmPorLitro: Double = 9.5
    var custoExtraPorKm: Double = 0.25
    var verdeRsKm: Double = 2.00
    var amareloRsKm: Double = 1.60
    var kmEmbarqueMax: Double = 3.0

    var custoKm: Double { precoCombustivel / consumoKmPorLitro + custoExtraPorKm }

    static let grupo = "group.com.lclab.semaforo"

    static func carregar() -> Configuracao {
        guard let dados = UserDefaults(suiteName: grupo)?.data(forKey: "config"),
              let cfg = try? JSONDecoder().decode(Configuracao.self, from: dados)
        else { return Configuracao() }
        return cfg
    }

    func salvar() {
        if let dados = try? JSONEncoder().encode(self) {
            UserDefaults(suiteName: Self.grupo)?.set(dados, forKey: "config")
        }
    }
}

enum ParserOferta {
    static func extrair(de texto: String) -> Oferta? {
        // Valor principal: maior R$ que não seja extra (+R$) nem estimativa (/km)
        var valores: [Double] = []
        let padraoValor = try! NSRegularExpression(pattern: #"(?<!\+)R\s?\$\s?(\d{1,3}(?:\.\d{3})*[.,]\d{2})(?!/km)"#)
        for m in padraoValor.matches(in: texto, range: NSRange(texto.startIndex..., in: texto)) {
            if let r = Range(m.range(at: 1), in: texto) {
                valores.append(numero(String(texto[r])))
            }
        }
        guard let valor = valores.max() else { return nil }

        // Trechos "X min (Y km)" embarque e "X minutos (Y km)" viagem
        let padraoTrecho = try! NSRegularExpression(pattern: #"(\d+)\s*min(?:utos)?\s*\((\d+(?:[.,]\d+)?)\s*km\)"#)
        let trechos = padraoTrecho.matches(in: texto, range: NSRange(texto.startIndex..., in: texto))
        guard trechos.count >= 2 else { return nil }
        func trecho(_ i: Int) -> (Int, Double) {
            let m = trechos[i]
            let min = Int(texto[Range(m.range(at: 1), in: texto)!]) ?? 0
            let km = Double(texto[Range(m.range(at: 2), in: texto)!].replacingOccurrences(of: ",", with: ".")) ?? 0
            return (min, km)
        }
        let (minE, kmE) = trecho(0)
        let (minV, kmV) = trecho(1)

        var nota: Double? = nil
        let padraoNota = try! NSRegularExpression(pattern: #"\b([0-5][.,]\d{2})\s*\(\d+\)"#)
        if let m = padraoNota.firstMatch(in: texto, range: NSRange(texto.startIndex..., in: texto)),
           let r = Range(m.range(at: 1), in: texto) {
            nota = numero(String(texto[r]))
        }

        var categoria = ""
        for cat in ["Priority", "UberX", "Comfort", "Black", "Uber Moto", "Flash"] where texto.contains(cat) {
            categoria = cat
            break
        }

        return Oferta(valor: valor, kmEmbarque: kmE, minEmbarque: minE,
                      kmViagem: kmV, minViagem: minV, categoria: categoria, nota: nota)
    }

    private static func numero(_ s: String) -> Double {
        Double(s.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".")) ?? 0
    }
}

struct Avaliacao {
    var cor: String
    var lucro: Double
    var custo: Double
}

func avaliar(_ oferta: Oferta, _ cfg: Configuracao) -> Avaliacao {
    var cor = oferta.rsKm >= cfg.verdeRsKm ? "VERDE" : (oferta.rsKm >= cfg.amareloRsKm ? "AMARELO" : "VERMELHO")
    if oferta.kmEmbarque > cfg.kmEmbarqueMax && oferta.rsKm < cfg.verdeRsKm { cor = "VERMELHO" }
    let custo = cfg.custoKm * oferta.kmTotal
    return Avaliacao(cor: cor, lucro: oferta.valor - custo, custo: custo)
}

func moeda(_ v: Double) -> String {
    String(format: "R$ %.2f", v).replacingOccurrences(of: ".", with: ",")
}
