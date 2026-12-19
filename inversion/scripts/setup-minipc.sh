#!/usr/bin/env bash
# =============================================================================
#  Prepara el mini PC (Ubuntu Server 24.04) para desarrollar con Claude Code.
#
#  Uso (como tu usuario normal, NO como root):
#     bash setup-minipc.sh
#
#  Se puede ejecutar varias veces: lo que ya está instalado se salta.
#  Instala: paquetes base, cortafuegos, GitHub CLI (gh), uv, task, pre-commit,
#  gitleaks y Claude Code. No toca tus datos ni crea servicios del bot.
# =============================================================================
set -euo pipefail

if [[ $EUID -eq 0 ]]; then
  echo "Ejecútalo con tu usuario normal (sin sudo). El script pide sudo cuando lo necesita." >&2
  exit 1
fi

paso() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
ok()   { printf '    \033[32m✔ %s\033[0m\n' "$*"; }
tiene() { command -v "$1" >/dev/null 2>&1; }

LOCAL_BIN="$HOME/.local/bin"
mkdir -p "$LOCAL_BIN"
export PATH="$LOCAL_BIN:$PATH"

# --------------------------------------------------------------------------
paso "1/9 Actualizando el sistema (puede tardar unos minutos)"
sudo apt-get update -y
sudo DEBIAN_FRONTEND=noninteractive apt-get full-upgrade -y
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y \
  git curl wget unzip jq tmux htop build-essential python3-venv \
  avahi-daemon ufw unattended-upgrades ca-certificates iw
ok "paquetes base instalados"

# --------------------------------------------------------------------------
paso "2/9 Zona horaria y actualizaciones de seguridad automáticas"
sudo timedatectl set-timezone Europe/Madrid
sudo dpkg-reconfigure -f noninteractive unattended-upgrades
ok "hora: $(timedatectl show -p Timezone --value) · actualizaciones de seguridad automáticas activas"

# --------------------------------------------------------------------------
paso "3/9 Usando todo el disco"
# El instalador de Ubuntu Server con LVM solo asigna ~100 GB del disco por defecto.
if sudo lvdisplay /dev/ubuntu-vg/ubuntu-lv >/dev/null 2>&1; then
  libre=$(sudo vgs --noheadings -o vg_free --units g ubuntu-vg | tr -dc '0-9.')
  libre=${libre:-0}
  if awk "BEGIN{exit !($libre > 1)}"; then
    sudo lvextend -r -l +100%FREE /dev/ubuntu-vg/ubuntu-lv
    ok "volumen ampliado con ${libre} GB libres"
  else
    ok "el volumen ya usa todo el disco"
  fi
else
  ok "no hay LVM con el nombre estándar; nada que ampliar"
fi
df -h / | tail -1 | awk '{print "    disco raíz: " $2 " en total, " $4 " libres"}'

# --------------------------------------------------------------------------
# WiFi estable 24/7: el ahorro de energía del WiFi provoca cortes en servidores.
wifi_if=$(iw dev 2>/dev/null | awk '$1=="Interface"{print $2; exit}')
if [[ -n "${wifi_if:-}" ]]; then
  sudo tee /etc/systemd/system/wifi-powersave-off.service >/dev/null <<UNIT
[Unit]
Description=Desactivar ahorro de energia del WiFi (${wifi_if})
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
ExecStart=/usr/sbin/iw dev ${wifi_if} set power_save off

[Install]
WantedBy=multi-user.target
UNIT
  sudo systemctl daemon-reload
  sudo systemctl enable --now wifi-powersave-off.service
  ok "WiFi ${wifi_if}: ahorro de energía desactivado ($(iw dev "$wifi_if" get power_save))"
fi

# --------------------------------------------------------------------------
paso "4/9 Cortafuegos (solo SSH abierto)"
sudo ufw allow OpenSSH >/dev/null
sudo ufw --force enable >/dev/null
ok "$(sudo ufw status | head -1)"

# --------------------------------------------------------------------------
paso "5/9 GitHub CLI (gh)"
if ! tiene gh; then
  sudo mkdir -p -m 755 /etc/apt/keyrings
  tmp=$(mktemp)
  wget -nv -O "$tmp" https://cli.github.com/packages/githubcli-archive-keyring.gpg
  sudo install -m 644 "$tmp" /etc/apt/keyrings/githubcli-archive-keyring.gpg
  rm -f "$tmp"
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
    | sudo tee /etc/apt/sources.list.d/github-cli.list >/dev/null
  sudo apt-get update -y && sudo apt-get install -y gh
fi
ok "$(gh --version | head -1)"

# --------------------------------------------------------------------------
paso "6/9 uv (Python) y pre-commit"
if ! tiene uv; then
  curl -LsSf https://astral.sh/uv/install.sh | env UV_NO_MODIFY_PATH=1 sh
fi
ok "$(uv --version)"
if ! tiene pre-commit; then
  uv tool install pre-commit
fi
ok "pre-commit $(pre-commit --version | awk '{print $2}')"

# --------------------------------------------------------------------------
paso "7/9 task (go-task)"
if ! tiene task; then
  sh -c "$(curl --location https://taskfile.dev/install.sh)" -- -d -b "$LOCAL_BIN"
fi
ok "task $(task --version 2>/dev/null | awk '{print $NF}')"

# --------------------------------------------------------------------------
paso "8/9 gitleaks (detector de secretos)"
if ! tiene gitleaks; then
  ver=$(curl -fsSL https://api.github.com/repos/gitleaks/gitleaks/releases/latest | jq -r .tag_name | sed 's/^v//')
  tmpd=$(mktemp -d)
  curl -fsSL "https://github.com/gitleaks/gitleaks/releases/download/v${ver}/gitleaks_${ver}_linux_x64.tar.gz" \
    | tar -xz -C "$tmpd" gitleaks
  install -m 755 "$tmpd/gitleaks" "$LOCAL_BIN/gitleaks"
  rm -rf "$tmpd"
fi
ok "gitleaks $(gitleaks version)"

# --------------------------------------------------------------------------
paso "9/9 Claude Code"
if ! tiene claude; then
  curl -fsSL https://claude.ai/install.sh | bash
fi
if tiene claude && claude --version >/dev/null 2>&1; then
  ok "Claude Code $(claude --version | head -1)"
else
  echo "    ⚠️  Claude Code no responde. Cierra la sesión SSH, vuelve a entrar y prueba 'claude --version'." >&2
fi

# --------------------------------------------------------------------------
# PATH permanente para lo instalado en ~/.local/bin
if ! grep -q 'HOME/.local/bin' "$HOME/.bashrc"; then
  # shellcheck disable=SC2016  # se escribe $HOME literal a propósito
  echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.bashrc"
fi
mkdir -p "$HOME/proyectos"

paso "Listo"
cat <<EOF
    Herramientas instaladas. Siguientes pasos (ver la guía, fase 6):
      1. source ~/.bashrc
      2. gh auth login          (conectar con GitHub; se confirma desde el móvil)
      3. gh auth setup-git
      4. claude                 (iniciar sesión con tu cuenta de Claude)
    Carpeta de proyectos creada en: $HOME/proyectos
EOF
