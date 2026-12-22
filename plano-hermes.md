# Hermes — plano detalhado de implementação

## 1. O que é o Hermes

Hermes é um projeto open source do ecossistema THEROVERSE (theroverse.github.io), criado por Anthero Vieira Neto.

Hermes permite abrir aplicativos que rodam num Mac como janelas nativas em outro dispositivo: Ubuntu, Windows, Android, iPhone ou iPad.

O aplicativo **não** roda no dispositivo cliente. O aplicativo roda no Mac de verdade. O Mac captura a janela do aplicativo, transmite o vídeo dessa janela pela rede local, e o cliente mostra esse vídeo dentro de uma janela própria e envia de volta mouse, teclado, toque e comandos de janela.

Analogia: Hermes é o mensageiro da mitologia grega que atravessa mundos. Ele leva a janela do Mac para o outro dispositivo e traz a entrada do usuário de volta.

## 2. O que o Hermes NÃO é

Para não alucinar na implementação, deixar claro:

- Hermes **não** é emulador de macOS.
- Hermes **não** é máquina virtual.
- Hermes **não** traduz binários de macOS para Linux, como o Darling faz.
- Hermes **não** roda app de Mac sem um Mac ligado. O Mac precisa estar ligado, com o Hermes servidor aberto e com o aplicativo aberto.
- Hermes **não** transmite iPhone ou iPad como servidor. iPhone/iPad são somente clientes.
- O servidor é **sempre** o Mac. Não existe servidor Hermes para Ubuntu, Windows, Android ou iOS nesta versão.

## 3. Plataformas e pacotes

- Servidor: macOS, distribuído em `.dmg`.
- Cliente Ubuntu/Debian: `.deb`.
- Cliente Fedora/openSUSE: `.rpm`.
- Cliente Windows: `.exe`.
- Cliente Android: app Android (APK/loja no futuro, incialmente disponivel apenas nas releases do github).
- Cliente iPhone/iPad: app iOS/iPadOS.

Não é necessário identificar "client" e "server" no nome do produto. O pacote já indica: `.dmg` é servidor no Mac; `.deb`, `.rpm`, `.exe`, Android e iOS são clientes.

## 4. Base open source obrigatória

Hermes deve ser construído sobre dois projetos open source existentes. Não reinventar streaming.

- **Sunshine**: servidor de streaming de tela com baixa latência. Licença GPLv3. É a base do servidor Hermes no Mac.
- **Moonlight**: cliente de streaming com baixa latência. Licença GPLv3. É a base dos clientes Hermes.

O que já vem pronto dessa base e **não** deve ser reimplementado do zero:

- Captura de tela com baixa latência.
- Codificação de vídeo em hardware.
- Transmissão de vídeo e áudio pela rede.
- Decodificação de vídeo em hardware no cliente.
- Envio de mouse, teclado e controle do cliente para o servidor.
- Pareamento e reconexão.

O trabalho novo do Hermes é mudar **o que** é transmitido e adicionar recursos ao redor:

1. Transmitir **uma janela por vez**, em vez do monitor inteiro.
2. Permitir **várias janelas**, cada uma como janela nativa no cliente.
3. Sincronizar estado de janela: abrir, fechar, minimizar, foco, título, tamanho.
4. Clipboard bidirecional (two-way).
5. Compartilhar arquivos pelo menu Compartilhar do sistema, com escolha de dispositivo e aceite no destino.

Como a base é GPLv3, o Hermes deve permanecer open source sob GPLv3.

## 5. Arquitetura

### 5.1 Servidor Hermes no Mac (fork do Sunshine)

Responsabilidades:

1. Enumerar as janelas abertas no Mac usando APIs oficiais do macOS: ScreenCaptureKit e CGWindowList.
2. Para cada janela escolhida, capturar somente aquela janela, com resolução e taxa de quadros próprias.
3. Codificar o vídeo de cada janela reaproveitando o pipeline do Sunshine.
4. Enviar o vídeo de cada janela ao cliente conectado.
5. Receber eventos de entrada do cliente: mouse, teclado, toque, rolagem.
6. Injetar esses eventos na janela correta no Mac, usando CGEvent e APIs de acessibilidade.
7. Avisar o cliente quando uma janela abrir, fechar, minimizar, restaurar, mudar de título ou mudar de tamanho.
8. Observar a área de transferência do Mac e enviar cópias ao cliente.
9. Receber cópias do cliente e colocá-las na área de transferência do Mac.
10. Aparecer no menu Compartilhar do macOS como "Hermes", para enviar arquivos.
11. Pedir e explicar as permissões do macOS: gravação de tela e acessibilidade. Sem essas permissões, o servidor não funciona.

### 5.2 Cliente Hermes (fork do Moonlight)

Responsabilidades:

1. Descobrir o Mac com Hermes na rede local e conectar.
2. Listar as janelas disponíveis no Mac.
3. Abrir uma janela nativa local para cada janela remota escolhida.
4. Decodificar e desenhar o vídeo de cada janela remota dentro da janela local correspondente.
5. Capturar mouse, teclado, toque, rolagem, foco, redimensionamento, minimizar e fechar na janela local.
6. Enviar esses eventos ao servidor, identificando a qual janela remota eles pertencem.
7. Sincronizar título e estado da janela local com a janela remota.
8. Observar a área de transferência local e enviar cópias ao Mac.
9. Receber cópias do Mac e colocá-las na área de transferência local.
10. Aparecer no Compartilhar do sistema local como "Hermes", para enviar arquivos ao Mac ou a outro dispositivo conectado.

### 5.3 Protocolo

- Reaproveitar o protocolo Sunshine/Moonlight onde for possível.
- O protocolo original foi feito para **uma sessão de um display**. Hermes precisa de **várias janelas**. Portanto, será necessário estender o protocolo.
- Mensagens novas necessárias:
    - Lista de janelas disponíveis (id, título, app, tamanho).
    - Janela aberta.
    - Janela fechada.
    - Janela minimizada/restaurada.
    - Título alterado.
    - Tamanho alterado.
    - Foco alterado.
    - Pedido para abrir/fechar/minimizar uma janela.
    - Clipboard: texto copiado, imagem copiada.
    - Arquivo: oferta de envio, aceite, recusa, progresso, conclusão.
- Cada fluxo de vídeo deve carregar o id da janela à qual pertence.

## 6. Spike 0 — validar antes de forkar tudo

Antes de investir em fork completo dos dois projetos, fazer um teste curto com código para validar os dois maiores riscos. Não pular esta etapa.

### Risco A: menus, popups e diálogos

Capturar uma janela isolada com ScreenCaptureKit captura a janela principal. Menus suspensos, popups, tooltips e diálogos do aplicativo podem **não** aparecer nesse vídeo, porque no macOS eles podem ser janelas separadas.

Teste: capturar uma janela de um app real, abrir um menu suspenso e um diálogo, e verificar o que aparece no vídeo capturado.

Se menus e popups não aparecerem, as saídas possíveis são:

- Capturar também as janelas filhas/popups do mesmo app e compor.
- Capturar a região da tela onde a janela está, em vez da janela isolada.
- Aceitar a limitação na primeira versão e documentar.

### Risco B: sessão única de display

O protocolo Sunshine/Moonlight foi desenhado para uma sessão transmitindo um display. Hermes precisa de várias janelas ao mesmo tempo.

Teste: verificar se é possível abrir duas sessões simultâneas, uma por janela, ou se é necessário multiplexar vários fluxos de vídeo numa conexão só.

Decisão a tomar com base no teste:

- Uma sessão por janela: mais simples, mais overhead.
- Uma conexão com vários fluxos: mais eficiente, mais trabalho de protocolo.

### Critério para sair do Spike 0

Só avançar para o fork completo depois de responder, com código rodando:

1. Menu e popup aparecem ou não aparecem na captura da janela isolada?
2. Duas janelas simultâneas funcionam por sessões separadas ou exigem multiplexação?

## 7. Fases de implementação

### Fase 1 — Prova de conceito: uma janela

- Fork do Sunshine compilando no Mac.
- Servidor captura **uma** janela escolhida, em vez do monitor inteiro.
- Cliente Moonlight no Ubuntu recebe essa janela.
- Mouse e teclado funcionam nessa janela.
- Critério de sucesso: abrir um app no Mac e usar ele no Ubuntu, na rede local, com latência aceitável.

### Fase 2 — Várias janelas

- Servidor lista janelas disponíveis.
- Cliente escolhe quais janelas abrir.
- Cada janela remota vira uma janela nativa no cliente.
- Abrir, fechar, minimizar e foco sincronizados dos dois lados.
- Título da janela local igual ao título da janela remota.

### Fase 3 — Clipboard two-way

- Copiar texto no Mac e colar no cliente.
- Copiar texto no cliente e colar no Mac.
- Depois texto, adicionar imagem.
- Proteção contra loop: quando um lado recebe uma cópia do outro, ele não deve reenviar essa mesma cópia de volta.
- Opção nas configurações para desligar o clipboard compartilhado, porque área de transferência pode conter senha e dado sensível.
- Arquivo copiado e colado é etapa posterior, porque cada sistema trata arquivo na área de transferência de um jeito diferente.

### Fase 4 — Compartilhar com Hermes

- Hermes aparece no menu **Compartilhar** do sistema, nos dois lados: servidor Mac e clientes.
- Fluxo obrigatório:
    1. Usuário compartilha um arquivo, foto ou texto de dentro de qualquer app.
    2. Usuário escolhe "Hermes".
    3. Hermes mostra a lista de dispositivos conectados.
    4. Usuário seleciona o dispositivo que vai receber.
    5. O dispositivo de destino mostra um pedido de aceite.
    6. Se o destino aceitar, o download começa, com progresso visível.
    7. Se recusar, nada é transferido.
- Ninguém recebe arquivo sem aceitar. Isso evita arquivo surpresa e envio para dispositivo errado.
- No Mac, usar a extensão oficial de compartilhamento/Ação Rápida do Finder.
- No Android e iOS, usar a folha de compartilhamento nativa do sistema.
- No Ubuntu e Windows, usar menu de contexto/compartilhar do gerenciador de arquivos quando disponível.

### Fase 5 — Clientes móveis

- Cliente Android baseado no Moonlight Android.
- Cliente iPhone/iPad baseado no Moonlight iOS.
- Toque funciona como mouse; teclado físico e controle devem funcionar quando conectados.
- Caso de uso principal: usar no celular/tablet um app que só existe para Mac, inclusive jogo, com todo o processamento acontecendo no Mac.
- Limitação conhecida: iOS tem regras próprias de loja e de entrada; seguir as regras da Apple.

### Fase 6 — Experiência e empacotamento

- Redimensionamento de janela dos dois lados.
- Ícone real do app na janela local.
- Descoberta automática do Mac na rede local.
- Reconexão automática.
- Instaladores: `.dmg` no Mac, `.deb` e `.rpm` no Linux, `.exe` no Windows.
- Tela inicial explicando permissões do Mac: gravação de tela e acessibilidade.

### Fase 7 — Comunidade

- Repositório público no GitHub, licença GPLv3.
- README com: o que é, o que não é, instalação, permissões, limitações conhecidas.
- Página do projeto em GitHub Pages, no próprio repositório.
- Entrada do Hermes no site do THEROVERSE (theroverse.github.io), seguindo o padrão dos outros produtos: codinome, analogia, frase de efeito.
- Issues abertas para teste em outros Macs e distribuições.

## 8. Limitações e pontos de atenção

- O Mac precisa estar ligado e com o app aberto. Hermes não substitui o Mac.
- Rede local boa é requisito para baixa latência. Fora da rede local, a experiência piora.
- Permissões do macOS são obrigatórias: gravação de tela e acessibilidade.
- Escala Retina no Mac contra escala do cliente pode desencontrar o mouse se as coordenadas não forem convertidas corretamente.
- Menus, popups e diálogos podem não entrar na captura da janela isolada. Ver Spike 0.
- Janelas de sistema e diálogos de permissão do macOS podem não ser capturáveis.
- Clipboard pode conter dado sensível. Deve existir opção de desligar.
- Licença GPLv3 herdada de Sunshine/Moonlight: o projeto deve continuar open source.

## 9. Alternativas já avaliadas e descartadas

- **Darling**: traduz apps de macOS para Linux. Só funciona bem para linha de comando e apps gráficos simples. Interface do Xcode e apps complexos não rodam. Não serve para este objetivo.
- **FlowOS**: Linux que empacota Wine, Proton, Waydroid e Darling. Não é tecnologia nova e herda as limitações do Darling para apps de Mac.
- **Área de trabalho remota comum (VNC, RDP, Remmina)**: funciona, mas transmite a tela inteira e com latência e fluidez piores que Sunshine/Moonlight.
- **Sunshine/Moonlight sem modificação**: transmite o monitor inteiro. Bom para uso imediato, mas não entrega janela nativa por app, clipboard two-way nem Compartilhar com Hermes.

## 10. Prompt pronto para o agente implementador

Copiar e colar para o agente que vai implementar:

> Você vai implementar o Hermes, projeto open source do THEROVERSE. Leia este plano inteiro antes de escrever código.

> Hermes transmite janelas de aplicativos que rodam num Mac para janelas nativas em Ubuntu, Windows, Android e iPhone/iPad. O app roda no Mac; o cliente só mostra o vídeo da janela e envia mouse, teclado e toque de volta. Não é emulador, não é máquina virtual e não traduz binário.

> Base obrigatória: Sunshine no servidor Mac e Moonlight nos clientes, ambos GPLv3. Não reimplemente captura, codec, transmissão ou entrada do zero.

> Comece pelo Spike 0 e não pule: valide com código se menus/popups aparecem na captura de janela isolada com ScreenCaptureKit e se duas janelas simultâneas funcionam com sessões separadas ou exigem multiplexação de fluxos. Só depois avance para a Fase 1.

> Servidor sempre no Mac, pacote `.dmg`. Clientes em `.deb`, `.rpm`, `.exe`, Android e iOS. Clipboard two-way e Compartilhar com Hermes, com escolha de dispositivo e aceite no destino, fazem parte do escopo nas fases indicadas.

> A cada fase, entregue código compilando e um teste manual descrito: o que abrir, onde clicar e o que deve acontecer. Não invente API do macOS; se uma API não existir ou exigir permissão, diga isso explicitamente em vez de simular.
