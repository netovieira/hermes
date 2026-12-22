#!/bin/bash
# Diagnóstico do MacBook para o Hermes.
# Rode no Terminal do Mac: bash scripts/mac/check-environment.sh
# Não altera nada no sistema; apenas imprime o que precisamos saber.

set -u

echo "== Hermes — diagnóstico do Mac =="
echo
echo "macOS:        $(sw_vers -productVersion) (build $(sw_vers -buildVersion))"
echo "Chip:         $(uname -m)"
echo "Hostname:     $(hostname)"
echo "Usuário:      $(whoami)"

lan_ip="$(ipconfig getifaddr en0 2>/dev/null || true)"
if [ -z "$lan_ip" ]; then
  lan_ip="$(ipconfig getifaddr en1 2>/dev/null || true)"
fi
echo "IP LAN:       ${lan_ip:-não detectado}"

if command -v tailscale >/dev/null 2>&1; then
  echo "Tailscale IP: $(tailscale ip -4 2>/dev/null | head -1 || echo 'não conectado')"
else
  echo "Tailscale:    não instalado"
fi

if command -v xcodebuild >/dev/null 2>&1; then
  echo "Xcode:        $(xcodebuild -version 2>/dev/null | tr '\n' ' ')"
else
  echo "Xcode:        NÃO INSTALADO (instale o Xcode completo pela App Store)"
fi

dev_dir="$(xcode-select -p 2>/dev/null || true)"
echo "Developer dir: ${dev_dir:-não definido}"

if command -v swift >/dev/null 2>&1; then
  echo "Swift:        $(swift --version 2>/dev/null | head -1)"
else
  echo "Swift:        não encontrado"
fi

echo "Disco (/) :   $(df -h / | awk 'NR==2 {print $4 " livres de " $2}')"

echo
echo "Próximos passos manuais:"
echo "  1. Ajustes do Sistema → Geral → Compartilhamento → Login Remoto (ativar)"
echo "  2. Ajustes do Sistema → Privacidade e Segurança → Gravação de Tela (habilitar o Terminal)"
echo "  3. Ajustes do Sistema → Privacidade e Segurança → Acessibilidade (habilitar o Terminal)"
echo "  4. Enviar esta saída para o agente configurar o acesso e rodar o Spike 0."
