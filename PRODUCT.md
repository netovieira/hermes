# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

## Stack

- **Interface (casca Hermes)**: React + TypeScript + TailwindCSS + shadcn/ui (Radix), i18n com pt-BR, inglês e espanhol.
- **Motor**: fork do Sunshine (servidor macOS) e fork do Moonlight (clientes), consumidos como artefatos/pacotes atrás de um contrato de controle (plano de controle apenas; vídeo, decode, render e input ficam no motor nativo).
- **Idioma do código**: identificadores, arquivos e funções em inglês; comentários e anotações em pt-BR.

## Users

Pessoas que usam um app que só existe para macOS (inclusive jogos) e querem abri-lo como janela nativa em outro dispositivo — Ubuntu, Windows, Android, iPhone ou iPad — na rede local, com o Mac ligado e o app aberto. Perfil: usuário técnico ou criativo com mais de um dispositivo na mesma casa/escritório.

## Product Purpose

Levar a janela de um aplicativo que roda no Mac de verdade até outro dispositivo, mostrando o vídeo dentro de uma janela nativa local e devolvendo mouse, teclado, toque e comandos de janela. Sucesso = usar o app no cliente com latência aceitável, sem perceber que ele roda em outra máquina.

## Positioning

Não é emulador, não é VM e não traduz binários. O app roda no Mac; o Hermes transporta a **janela** como cidadã nativa do outro dispositivo — uma janela por vez, várias janelas simultâneas, estado sincronizado, clipboard two-way e Compartilhar com aceite no destino.

## Operating Context

- Rede local; Mac ligado, com o Hermes servidor aberto e o aplicativo alvo aberto.
- Permissões obrigatórias no macOS: gravação de tela e acessibilidade.
- Fluxo típico: abrir o cliente → descobrir o Mac → listar janelas → abrir uma ou mais janelas → usar → compartilhar arquivo ou colar texto.
- Cliente Ubuntu é a máquina Linux de desenvolvimento/testes; MacBook é o servidor e máquina de build macOS.

## Capabilities and Constraints

- Servidor sempre macOS (`.dmg`). Clientes: `.deb`, `.rpm`, `.exe`, Android, iOS.
- Base obrigatória: Sunshine e Moonlight (GPLv3). Captura, codec, transmissão e input não são reimplementados.
- Trabalho novo do Hermes: transmissão por janela, multi-janela, sincronização de estado da janela, clipboard two-way com proteção contra loop e opção de desligar, Compartilhar com escolha de dispositivo e aceite obrigatório no destino.
- Escala Retina × cliente exige conversão correta de coordenadas.
- Menus/popups/diálogos podem não entrar na captura isolada da janela (validado no Spike 0).
- Protocolo: extensão do protocolo Sunshine/Moonlight, com cada fluxo de vídeo carregando o id da janela; mensagens novas para janelas, clipboard e arquivos.
- Licença do projeto: GPLv3.
- Em aberto: ponte exata UI React ↔ core Moonlight (decidida com evidência na Fase 1/2); nomes finais dos forks no GitHub.

## Brand Commitments

- Faz parte do ecossistema **THEROVERSE** (theroverse.github.io): tema cosmos escuro, tipografia `Space Grotesk` + `Plus Jakarta Sans` + `JetBrains Mono`, ícones em grade 64×64 com traço 3–3,5 px e tile squircle.
- Cada ferramenta tem uma **zona espectral exclusiva**; o Hermes usa a zona ainda livre: carmim/rosa (`#F43F5E`).
- Padrão de apresentação dos produtos THEROVERSE: codinome, analogia e frase de efeito. Hermes = o mensageiro que atravessa mundos.
- Interfaces sem "cara de IA": sem gradiente roxo/azul genérico, sem glass decorativo, sem emojis no lugar de ícones.

## Evidence on Hand

- `plano-hermes.md` — plano detalhado de implementação (fonte primária).
- Identidade visual observada em `https://theroverse.github.io/`.
- Sem capturas, vídeos ou dados reais ainda: o Spike 0 vai gerá-los no Mac.

## Product Principles

1. O plano é o contrato: Spike 0 antes do fork; cada fase entrega código compilando + teste manual.
2. Não reinventar streaming: o motor é Sunshine/Moonlight; o Hermes é dono da janela, do protocolo estendido e da experiência.
3. Nada acontece sem consentimento: arquivos só chegam após aceite; clipboard pode ser desligado.
4. Honestidade técnica: API que não existe ou exige permissão é dita, não simulada.
5. Uma interface, três idiomas: pt-BR, inglês e espanhol desde o primeiro componente.

## Accessibility & Inclusion

- Contraste mínimo AA (texto ≥ 4,5:1), foco de teclado visível, navegação completa por teclado.
- `prefers-reduced-motion` respeitado em todas as animações.
- Layout resistente à expansão de texto (pt-BR/en/es).
