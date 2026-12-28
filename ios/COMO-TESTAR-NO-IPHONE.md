# Como validar no iPhone sem conta paga de desenvolvedor

Caminho escolhido em 28/12/2026: validar no iPhone do Lucas, sem conta Apple Developer paga e sem Mac.

## Como o app é compilado

- O código iOS fica em `ios/`, com o app, a extensão de transmissão de tela e o núcleo compartilhado.
- A compilação roda na nuvem, no GitHub Actions com máquina macOS, pelo workflow `.github/workflows/build-ios.yml`.
- O resultado é um arquivo `Semaforo.ipa` sem assinatura, para instalar com AltStore.

## Como instalar no iPhone pelo Windows

1. Instalar o AltServer no Windows e o AltStore no iPhone, seguindo o site oficial altstore.io. O AltStore usa o Apple ID do Lucas para assinar o app só para o aparelho dele.
2. Baixar o `Semaforo.ipa` gerado no GitHub Actions.
3. No AltStore do iPhone, instalar o IPA pelo botão de adicionar.
4. Abrir o Semáforo, permitir notificações, conferir carro, combustível, consumo e regras, tocar em Salvar.
5. Tocar no botão de transmissão, escolher Semáforo Leitura e iniciar. Depois abrir o Uber Driver e ficar online.
6. Quando uma oferta aparecer, a notificação chega com a cor, valor, R$/km, R$/hora e lucro estimado.

## Limites desse caminho

- App assinado com Apple ID gratuito vale 7 dias. O AltServer no Windows renova quando o iPhone está na mesma rede e o PC ligado; se expirar, o app para de abrir até renovar.
- Máximo de 3 apps instalados assim por aparelho.
- Sem TestFlight e sem loja. Para uso diário sem renovação semanal, a conta Apple Developer paga continua sendo o caminho.
- A senha do Apple ID nunca deve ser passada para ninguém nem colada em chat. Ela é digitada só no AltServer/AltStore oficiais.

## O que validar no primeiro teste

- A notificação chega em até cerca de 1 segundo depois da oferta aparecer.
- Os números batem com a tela da oferta: valor, km total, R$/km.
- A cor bate com as regras salvas.
- Bateria e aquecimento num turno curto.
- Não repetir notificação da mesma oferta.
