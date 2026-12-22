# Configurar o MacBook para o Hermes (build + acesso remoto)

Objetivo: o MacBook vira o **servidor Hermes** (e máquina de build macOS). Deste lado
(Linux) eu compilo o Spike 0, rodo os testes e, nas fases seguintes, compilo o fork do
Sunshine e abro o servidor pela rede.

Faça uma vez, na ordem. Marco com ☐ o que só você pode fazer no Mac (diálogos do sistema).

## 1. Diagnóstico rápido

No Terminal do Mac:

```bash
cd /caminho/para/hermes
bash scripts/mac/check-environment.sh
```

Me envie a saída. O esperado: macOS 13+ (ideal 14/15), Xcode completo instalado, ≥ 30 GB livres.

## 2. Xcode completo (obrigatório para ScreenCaptureKit)

☐ Instale o **Xcode** pela App Store (não basta Command Line Tools — o SDK do
ScreenCaptureKit vem com o Xcode). Abra o Xcode uma vez e aceite os componentes.

```bash
sudo xcodebuild -license accept
xcode-select -p          # deve apontar para /Applications/Xcode.app/Contents/Developer
xcodebuild -version
```

Se `xcode-select -p` apontar para `/Library/Developer/CommandLineTools`:

```bash
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
```

## 3. Acesso remoto (SSH)

☐ Ajustes do Sistema → Geral → Compartilhamento → **Login Remoto** → ativar, permitindo o seu usuário.
(Alternativa por linha de comando: `sudo systemsetup -setremotelogin on`.)

Descubra o IP na rede local:

```bash
ipconfig getifaddr en0    # Wi-Fi; use en1 se estiver no Ethernet/USB
```

Se o Mac e este Linux não estiverem na mesma rede (ou o roteador isolar clientes), instale o
[Tailscale](https://tailscale.com/download/mac) nos dois e use o IP `100.x.y.z` do Mac
(`tailscale ip -4`).

Autorize minha chave pública (eu te entrego ela pronta; cole no Mac):

```bash
mkdir -p ~/.ssh && chmod 700 ~/.ssh
echo 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINMpwrwXGZMZFNHTO3V1P2kxZv55hGI6tnCjuGrwgdAh hermes-agent@linux' >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
```

Teste deste lado (Linux): `ssh <seu-usuario>@<ip-do-mac> 'sw_vers'`.

## 4. Permissões do macOS (só você pode clicar)

☐ **Gravação de Tela**: Ajustes do Sistema → Privacidade e Segurança → Gravação de Tela →
habilitar o **Terminal** (ou iTerm) que executa os comandos do Spike 0.

☐ **Acessibilidade** (necessária a partir da Fase 1, para injetar mouse/teclado):
Ajustes do Sistema → Privacidade e Segurança → Acessibilidade → habilitar o Terminal e,
depois, o binário do Hermes servidor.

Observações honestas:

- O TCC do macOS **não** deixa eu aceitar esses diálogos por SSH; a primeira vez é sempre manual.
- Processos iniciados por SSH podem não aparecer com a permissão do Terminal. Se o Spike 0
  disser que não tem permissão mesmo com o Terminal habilitado, rode o comando no Terminal
  local do Mac (ou via `launchctl asuser $(id -u) ...`) e me diga qual funcionou.

## 5. O que me enviar depois

1. Saída de `scripts/mac/check-environment.sh`.
2. Usuário SSH e IP (LAN ou Tailscale) — e confirmação de que `ssh` responde deste lado.
3. Resultado de `spikes/spike0-window-capture` (Risco A e Risco B) ou o OK para eu rodar via SSH.
4. Se existir: link/credencial da organização no GitHub (`theroverse`?) para os forks.

## 6. Decisões ainda abertas

- Nome dos forks no GitHub: sugestão `theroverse/Sunshine`, `theroverse/moonlight-qt`
  (e `moonlight-android` / `moonlight-ios` na Fase 5), com o repo `theroverse/hermes`
  para documentação, Spike 0, casca React e scripts.
- Confirmar que esta máquina Linux (`anthero-pc`) é o cliente Ubuntu da Fase 1.
