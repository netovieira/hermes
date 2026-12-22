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

## 5. Usar com a tampa fechada na energia

Objetivo: com o MacBook **ligado à energia**, fechar a tampa e ele continuar ligado
servindo o Hermes. Na bateria, volta a dormir normalmente ao fechar a tampa.

Como funciona (e por que não é só `caffeinate`): `caffeinate -s` impede o sono ocioso,
mas o fechamento da tampa só é bloqueado por `pmset disablesleep 1`. Esse ajuste é
system-wide e ignora `-c`/`-b`; por isso um LaunchDaemon
(`com.theroverse.hermes.keepawake`) roda `keep-awake-on-ac.sh` a cada 30 s, lê a fonte de
energia (`pmset -g batt`) e alterna `pmset -a disablesleep` entre `1` (na energia) e `0`
(na bateria). Só chama `pmset` quando o estado muda.

Arquivos (já copiados para `~/hermes/scripts/mac/` no Mac):

- `keep-awake-on-ac.sh` — lógica idempotente (também roda à mão com `sudo`; aceita
  `HERMES_KEEP_AWAKE_DRY_RUN=1` para simular sem alterar nada).
- `com.theroverse.hermes.keepawake.plist` — LaunchDaemon (`RunAtLoad`, `StartInterval` 30 s).
- `install-keep-awake.sh` / `uninstall-keep-awake.sh` — instala/remove em
  `/usr/local/libexec/hermes/` e `/Library/LaunchDaemons/`.

☐ No Terminal local do Mac, uma vez (pede a senha do administrador):

```bash
sudo bash ~/hermes/scripts/mac/install-keep-awake.sh
```

Conferir:

```bash
pmset -g | grep -i SleepDisabled        # mostra "SleepDisabled 1" quando ativo (ausente = 0)
launchctl print system/com.theroverse.hermes.keepawake | head -n 12
tail -n 20 /Library/Logs/hermes-keepawake.log
```

Observações honestas:

- A linha `SleepDisabled` só aparece em `pmset -g` quando o valor é `1`; ausência = sono normal.
- O ajuste vale para todos os usuários do Mac enquanto estiver na energia (é global do
  sistema). Ao desconectar da energia, o daemon o desfaz em até 30 s.
- Com a tampa fechada a tela interna apaga; o Mac continua ligado e acessível por SSH/rede.
- Ao instalar, o script já aplica o estado atual (na energia, `SleepDisabled 1` na hora).
- Reversão: `sudo bash ~/hermes/scripts/mac/uninstall-keep-awake.sh` (remove o daemon e
  restaura `pmset -a disablesleep 0`).

## 6. Catálogo de apps instalados (fonte do modo demo e do motor)

`scripts/mac/list-installed-apps.py` roda no Mac (só biblioteca padrão do Python) e
lista os apps de `/Applications`, `~/Applications`, `/System/Applications`, ferramentas
embutidas no Xcode (ex.: Device Hub) e Finder, mais a Lixeira (`~/.Trash`). Lê nomes
localizados em pt-BR (`InfoPlist.loctable`/`InfoPlist.strings`), categoria, glifo neutro
e se o app está em execução (`pgrep -x` do executável; Finder sempre ativo na sessão gráfica).

```bash
python3 ~/hermes/scripts/mac/list-installed-apps.py > ~/hermes/apps.json
```

O snapshot gerado em 2026-12-22 tem 89 itens (16 em Aplicativos, 70 em Sistema, 2
Especiais — Finder e Lixeira — e 1 em Emulador/dispositivos: Device Hub do Xcode).
Neste Mac não há Android Studio/emulador Android nem `Simulator.app`; o Device Hub é o
app da Apple para gerenciar dispositivos e simuladores e fica na fatia "Emulador".

## 7. O que me enviar depois

1. Saída de `scripts/mac/check-environment.sh`.
2. Usuário SSH e IP (LAN ou Tailscale) — e confirmação de que `ssh` responde deste lado.
3. Resultado de `spikes/spike0-window-capture` (Risco A e Risco B) ou o OK para eu rodar via SSH.
4. Se existir: link/credencial da organização no GitHub (`theroverse`?) para os forks.

## 8. Decisões ainda abertas

- Nome dos forks no GitHub: sugestão `theroverse/Sunshine`, `theroverse/moonlight-qt`
  (e `moonlight-android` / `moonlight-ios` na Fase 5), com o repo `theroverse/hermes`
  para documentação, Spike 0, casca React e scripts.
- Confirmar que esta máquina Linux (`anthero-pc`) é o cliente Ubuntu da Fase 1.
