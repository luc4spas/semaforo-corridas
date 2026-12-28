# Plano — App Semáforo de Corridas (Android e iOS)

Data: 28/12/2026, atualizado no mesmo dia com as decisões do Lucas:
- As regras são inseridas pelo motorista, com flexibilidade total. Nada de faixa fixa no código.
- O app pergunta com qual carro está rodando, qual combustível, preço do combustível e consumo, para montar a base de custos e sugerir as regras.
- O app nasce para os dois sistemas, Android e iOS.

Objetivo inicial: uso pessoal do Lucas rodando Uber, decidindo em segundos se a corrida vale a pena, sem fazer conta e sem pagar assinatura de app de terceiros. Depois, se funcionar bem, abrir para outros motoristas.

## Cadastro inicial que o app pergunta

Na primeira abertura, um passo a passo curto:

1. Carro: nome/apelido (ex.: Uno Way 1.4), ano opcional. Pode cadastrar mais de um carro e trocar com um toque antes de rodar.
2. Combustível: gasolina, etanol, diesel, GNV ou elétrico, com preço atual por litro/m³/kWh. O preço pode ser atualizado a qualquer momento, e o app pode perguntar de novo quando o motorista registrar um abastecimento.
3. Consumo médio real: km/l na cidade e na estrada, ou o app calcula a partir de abastecimentos registrados (litros e odômetro).
4. Custos além do combustível, opcionais e editáveis: manutenção por km, pneus, óleo, seguro, parcela/aluguel do carro, plano de celular. O app soma tudo e mostra o custo real por km.
5. Meta do motorista: quanto quer ganhar líquido por hora e/ou por dia. Com custo por km e meta, o app sugere as faixas do semáforo, e o motorista ajusta do jeito dele.

Com isso o app mostra, antes de rodar: custo por km, tarifa mínima para não ter prejuízo e R$/km necessário para bater a meta.

## Regras flexíveis, inseridas pelo motorista

- Faixas do semáforo editáveis: limites de R$/km total, R$/hora e nota mínima do passageiro para verde, amarelo e vermelho.
- Regras adicionais ligáveis/desligáveis, cada uma com valor editável:
  - Distância máxima até o passageiro.
  - Valor mínimo da corrida.
  - Tempo máximo até o embarque.
  - Palavras de alerta em endereço de embarque/destino (áreas que o motorista quer evitar).
  - Horário/perfil: perfis diferentes por situação (ex.: dia, noite, chuva, cidade vizinha), trocáveis com um toque.
- As regras valem por carro: trocar de carro troca custo e faixas junto.
- O app sempre mostra o porquê da cor: quais regras a oferta passou ou falhou.

Exemplo de partida para o Lucas, só como sugestão inicial editável: verde a partir de R$ 2,00/km total, amarelo de R$ 1,80 a R$ 1,99, vermelho abaixo de R$ 1,60, passageiro a mais de 3 km só se pagar muito bem.

## Como funciona em cada sistema

### Android
1. O motorista ativa o serviço de acessibilidade do app e a permissão de sobreposição.
2. Quando a oferta aparece na Uber/99/inDrive, o app lê os textos da tela pelo serviço de acessibilidade.
3. Calcula com o carro, combustível e regras ativos e mostra um cartão colorido flutuando sobre o app de corrida.
4. O motorista aceita ou recusa. O app nunca clica por ele.

### iOS
1. O motorista liga o monitoramento de tela (transmissão de tela da Apple, ReplayKit) antes de ficar online.
2. O app recebe os quadros da tela no próprio iPhone, lê os números com OCR no aparelho e calcula igual ao Android.
3. Avisa por notificação com a cor do semáforo; puxando a notificação, aparece o cartão completo. No iPhone não existe cartão flutuante sobre outro app.
4. Nada é gravado e nada é enviado para servidor, nos dois sistemas.

## Primeira versão (MVP)

Entra:
- Cadastro de carro(s), combustível, preço, consumo e custos, com custo real por km calculado.
- Regras editáveis e perfis, com sugestão inicial a partir dos custos e da meta.
- Leitura da oferta da Uber nos dois sistemas: acessibilidade no Android, transmissão de tela + OCR no iOS.
- Cálculo de R$/km total, R$/hora, custo da corrida e lucro estimado.
- Cartão flutuante no Android, notificação expansível no iOS, som/vibração por cor configuráveis.
- Histórico simples das ofertas avaliadas no dia.
- Troca rápida de carro e de perfil antes de rodar.

Não entra na primeira versão:
- 99 e inDrive (depois que a Uber estiver redonda nos dois sistemas).
- Finanças completas e contas fixas automáticas além do custo por km.
- Aceite automático ou qualquer clique no app de corrida. Nunca.
- Conta de usuário, nuvem e assinatura.

## Arquitetura para os dois sistemas

Base compartilhada, leitura nativa em cada sistema:

- Interface e regras em Flutter, um código só para Android e iOS: cadastro de carro/combustível/custos, editor de regras e perfis, histórico e configurações.
- Motor de cálculo e regras em Dart, compartilhado e testável fora do celular, com testes usando ofertas reais.
- Módulo nativo Android em Kotlin: serviço de acessibilidade lendo a tela da oferta, janela flutuante com o cartão, ponte com o Flutter.
- Módulo nativo iOS em Swift: extensão de transmissão de tela (ReplayKit), OCR com Vision no aparelho, notificação local expansível, ponte com o Flutter e App Group para compartilhar estado entre app e extensão.
- Parser de oferta compartilhado na lógica: os dois sistemas entregam os textos/números lidos, e o mesmo código interpreta valor, distâncias, tempo e nota, tolerando variações de layout.
- Persistência local nos dois sistemas. Sem servidor na primeira versão.

Pontos críticos de engenharia:
- Latência: a oferta dura poucos segundos. Meta: cartão/notificação em até 1 segundo após a oferta aparecer.
- No iOS, analisar quadros em baixa resolução, recortar a região da oferta e evitar OCR na tela inteira a todo quadro, para economizar bateria e calor.
- Falsos positivos: só disparar quando o padrão de oferta for reconhecido com confiança e não repetir a mesma oferta.
- Mudanças de layout da Uber: parser versionado e fácil de ajustar nos dois sistemas de uma vez.
- Permissões sensíveis: acessibilidade e sobreposição no Android, transmissão de tela no iOS. O app precisa explicar em linguagem simples por que pede cada uma e guiar a ativação.

## Contas e instalação

- Android: para uso pessoal, instala direto pelo arquivo do app, sem loja. Publicar na Play Store depois exige cuidado redobrado, porque a Google restringe uso de acessibilidade para ler outros apps.
- iOS: conta Apple Developer (US$ 99/ano) para instalar de forma durável e usar TestFlight. Decisão pendente do Lucas: pessoa física ou empresa. Isso também resolve a pendência do produto de fidelidade com Wallet.
- Lojas são decisão posterior, separada do MVP.

## Riscos e cuidados

- Termos das plataformas de corrida: o app só lê a tela que o motorista já vê e avisa. Não automatiza aceite, não acessa conta, não coleta dados de passageiros. Ainda assim existe risco; uso pessoal primeiro reduz exposição.
- Privacidade: nenhuma tela sai do aparelho, nada é gravado. Claro na interface, nos dois sistemas.
- Segurança ao dirigir: cor e um número grande, leitura num relance, nenhuma interação exigida.
- Manutenção do parser a cada mudança de layout faz parte do produto.

## Passo a passo de construção

1. Validar a leitura: prints reais de ofertas da Uber (Lucas manda) e parser extraindo valor, distâncias e tempo de forma confiável.
2. Núcleo compartilhado: cadastro de carro/combustível/custos, cálculo de custo por km, motor de regras editáveis e testes com as ofertas reais.
3. App Flutter mínimo: cadastro inicial, editor de regras, troca de carro/perfil, histórico.
4. Android: serviço de acessibilidade + cartão flutuante, teste em aparelho real.
5. iOS: transmissão de tela + OCR + notificação, medindo latência e bateria.
6. Teste rodando de verdade nos dois sistemas, conferindo se a cor bate com a conta do Lucas.
7. Ajustes. Depois decidir 99/inDrive, TestFlight para outros motoristas e lojas.

## O que o Lucas precisa fazer

- Mandar prints de ofertas reais da Uber sempre que aparecerem.
- Confirmar dados do Uno: combustível que usa, preço que paga, consumo real na cidade.
- Decidir a conta Apple Developer quando formos instalar no iPhone.
- Dizer se tem um Android disponível para teste ou se testamos primeiro no iPhone.

## Nome provisório

Semáforo de Corridas (provisório, só para o projeto interno).

## Aparelho de teste Android

- Moto E20: Android 11 Go Edition, 2 GB de RAM, 32 GB, Unisoc T606.
- O Rota Pro declara Android Go incompatível. O nosso app precisa ser leve o bastante para rodar nele junto com o Uber Driver: módulo Android nativo enxuto, sem peso desnecessário, e teste de desempenho real no aparelho antes de assumir que serve para rodar o dia todo.
- Se o Uber Driver ficar pesado demais no E20, ele serve para validar leitura e cartão, e o uso diário fica no iPhone.
