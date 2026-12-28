"""Núcleo do Semáforo de Corridas: parser de oferta, custos e regras.

Protótipo de referência em Python, testado contra as amostras reais.
A mesma lógica será portada para Dart no app Flutter (Android e iOS).
"""
import re
from dataclasses import dataclass, field


def _num(s):
    return float(s.replace(".", "").replace(",", ".")) if "," in s else float(s)


@dataclass
class Oferta:
    valor: float
    km_embarque: float
    min_embarque: int
    km_viagem: float
    min_viagem: int
    categoria: str = ""
    nota: float | None = None
    endereco_embarque: str = ""
    endereco_destino: str = ""

    @property
    def km_total(self):
        return round(self.km_embarque + self.km_viagem, 2)

    @property
    def min_total(self):
        return self.min_embarque + self.min_viagem

    @property
    def rs_km(self):
        return self.valor / self.km_total

    @property
    def rs_hora(self):
        return self.valor / (self.min_total / 60)


def parse_oferta(texto):
    """Extrai a oferta dos textos lidos da tela (OCR no iOS, acessibilidade no Android)."""
    linhas = [l.strip() for l in texto.splitlines() if l.strip()]
    junto = "\n".join(linhas)

    # Valor principal: maior valor em R$ que não seja extra (+R$) nem estimativa (/km)
    candidatos = []
    for m in re.finditer(r"(?<!\+)R\$\s?(\d{1,3}(?:\.\d{3})*,\d{2})(?!/km)", junto):
        candidatos.append(_num(m.group(1)))
    if not candidatos:
        return None
    valor = max(candidatos)

    # Trechos "X min (Y km)" embarque e "X minutos (Y km)" viagem
    trechos = re.findall(r"(\d+)\s*min(?:utos)?\s*\((\d+(?:[.,]\d+)?)\s*km\)", junto)
    if len(trechos) < 2:
        return None
    (min_e, km_e), (min_v, km_v) = trechos[0], trechos[1]

    nota = None
    m = re.search(r"\b([0-5],\d{2})\s*\(\d+\)", junto)
    if m:
        nota = _num(m.group(1))

    categoria = ""
    for cat in ("Priority", "UberX", "Comfort", "Black", "Uber Moto", "Flash"):
        if cat in junto:
            categoria = cat
            break

    return Oferta(
        valor=valor,
        km_embarque=float(km_e.replace(",", ".")),
        min_embarque=int(min_e),
        km_viagem=float(km_v.replace(",", ".")),
        min_viagem=int(min_v),
        categoria=categoria,
        nota=nota,
    )


@dataclass
class Carro:
    nome: str
    combustivel: str  # gasolina, etanol, diesel, gnv, eletrico
    preco_combustivel: float  # R$ por litro/m3/kWh
    consumo_km_por_unidade: float
    custo_extra_por_km: float = 0.0  # manutenção, pneus, óleo, depreciação
    custo_fixo_mensal: float = 0.0  # seguro, parcela, celular
    km_mes_estimado: float = 3000.0

    @property
    def custo_combustivel_km(self):
        return self.preco_combustivel / self.consumo_km_por_unidade

    @property
    def custo_km(self):
        fixo = self.custo_fixo_mensal / self.km_mes_estimado if self.km_mes_estimado else 0
        return self.custo_combustivel_km + self.custo_extra_por_km + fixo


@dataclass
class Regras:
    verde_rs_km: float = 2.00
    amarelo_rs_km: float = 1.60  # abaixo disso é vermelho
    nota_minima: float | None = None
    km_embarque_max: float | None = None
    valor_minimo: float | None = None
    palavras_alerta: list = field(default_factory=list)


def avaliar(oferta, carro, regras):
    motivos = []
    cor = "verde" if oferta.rs_km >= regras.verde_rs_km else (
        "amarelo" if oferta.rs_km >= regras.amarelo_rs_km else "vermelho")
    motivos.append(f"R$ {oferta.rs_km:.2f}/km total")
    if regras.km_embarque_max is not None and oferta.km_embarque > regras.km_embarque_max:
        cor = "vermelho"
        motivos.append(f"passageiro a {oferta.km_embarque} km, acima do limite")
    if regras.nota_minima is not None and oferta.nota is not None and oferta.nota < regras.nota_minima:
        cor = "vermelho"
        motivos.append(f"nota {oferta.nota} abaixo do mínimo")
    if regras.valor_minimo is not None and oferta.valor < regras.valor_minimo:
        cor = "vermelho"
        motivos.append("valor abaixo do mínimo")
    custo = carro.custo_km * oferta.km_total
    lucro = oferta.valor - custo
    return {
        "cor": cor,
        "rs_km": round(oferta.rs_km, 2),
        "rs_hora": round(oferta.rs_hora, 2),
        "km_total": oferta.km_total,
        "min_total": oferta.min_total,
        "custo_estimado": round(custo, 2),
        "lucro_estimado": round(lucro, 2),
        "motivos": motivos,
    }
