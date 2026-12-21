# Montaje del mini PC (GMKtec M6 Ultra) paso a paso

Objetivo: dejar el mini PC con **Ubuntu Server 26.04**, encendido 24/7, conectado a GitHub y a Claude, y manejable **desde el móvil** con Claude Code (Remote Control).

**Tiempo total:** ~1 hora. La pantalla y el teclado solo hacen falta en las fases 2 y 3.

| Fase | Qué se hace | Dónde |
|---|---|---|
| 0 | Reunir el material | — |
| 1 | Crear el pendrive de instalación | Tu PC con Windows |
| 2 | Ajustar la BIOS | Mini PC (pantalla + teclado) |
| 3 | Instalar Ubuntu Server | Mini PC (pantalla + teclado) |
| 4 | Conectarte desde el PC por SSH | Tu PC |
| 5 | Ejecutar el script de instalación | Por SSH |
| 6 | Conectar GitHub y Claude | Por SSH + móvil |
| 7 | Clonar los repos e instalar el pipeline personal | Por SSH |
| 8 | Trabajar desde el móvil | Móvil |

> ⚠️ **Se borra Windows.** El mini PC viene con Windows 11; al instalar Ubuntu se elimina. Como es nuevo, no hay nada que perder.

---

## Fase 0 · Material

- [ ] Mini PC con su fuente de alimentación.
- [ ] **Nombre y contraseña de tu WiFi.** Mejor la red de **5 GHz** si el router tiene las dos, y el mini PC cerca del router.
- [ ] Por si acaso: un **móvil Android y su cable USB** (sección "Si el WiFi no aparece"). Con iPhone también suele funcionar, pero es menos fiable en Linux.
- [ ] **Pendrive** de 8 GB o más. Se borrará entero.
- [ ] **Pantalla con HDMI y teclado USB**, solo para las fases 2 y 3.
- [ ] Tu PC con Windows y el móvil.

## Fase 1 · Crear el pendrive (en tu PC con Windows)

1. Descarga **Ubuntu Server 26.04 LTS** desde <https://ubuntu.com/download/server> → "Download Ubuntu Server 26.04.x LTS". Es un archivo `.iso` de unos 3 GB.
2. Descarga **Rufus** desde <https://rufus.ie> (la versión "portable" vale, no hay que instalarla).
3. Mete el pendrive y abre Rufus:
   - **Dispositivo:** tu pendrive.
   - **Elección de arranque:** "SELECCIONAR" → el `.iso` de Ubuntu.
   - **Esquema de partición:** GPT. **Sistema de destino:** UEFI.
   - Pulsa **EMPEZAR**. Si pregunta por el modo, elige **"Escribir en modo Imagen ISO"** y acepta que se borre el pendrive.
4. Cuando ponga "PREPARADO", sácalo.

## Fase 2 · BIOS (ajuste importante)

1. Conecta al mini PC la pantalla, el teclado y el pendrive.
2. Enciéndelo pulsando **Supr (Del)** varias veces seguidas. Si no entra en la BIOS, prueba con **Esc** o **F2**.
3. Busca la opción para que **se encienda solo cuando vuelva la luz** tras un apagón. Según la BIOS se llama:
   - "Restore on AC Power Loss",
   - "State After G3",
   - o "Power On After Power Failure".

   Suele estar en **Advanced** o **Chipset**. Ponla en **Power On** (o **S0**).
   - Si no la encuentras, sigue adelante y mándame una foto de los menús.
4. No toques nada más. Secure Boot puede quedarse como esté: Ubuntu funciona con él activado.
5. **F10** → guardar y salir.
6. Al reiniciar, pulsa **F7** varias veces para abrir el **menú de arranque** y elige el pendrive (suele aparecer como "UEFI: <marca del pendrive>"). Si F7 no funciona, entra otra vez en la BIOS y, en **Boot**, pon el pendrive el primero.

## Fase 3 · Instalar Ubuntu Server

Aparece un menú negro: elige **"Try or Install Ubuntu Server"**. Después, pantalla a pantalla (se navega con las flechas, Tab y Enter):

| Pantalla | Qué elegir |
|---|---|
| Language | **English** (recomendado: los mensajes de error se buscan mejor) o Español |
| Keyboard | Layout **Spanish**, Variant **Spanish** |
| Type of install | **Ubuntu Server** (no la "minimized") |
| Network | Sale una interfaz que empieza por **`wl`** (p. ej. `wlp2s0`): es el WiFi. Selecciónala → **Edit Wi-Fi** → elige tu red (o escribe el nombre) y pon la contraseña → Save. Tras unos segundos debe mostrar una IP (p. ej. `192.168.1.45`). **Apúntala.** Done. *Si no aparece ninguna `wl…` o no consigue IP, mira "Si el WiFi no aparece" al final.* |
| Proxy | Vacío. Done |
| Mirror | El que sale. Done |
| Storage | **Use an entire disk**, el disco NVMe de 512 GB, con **"Set up this disk as an LVM group"** marcado. Done → Continue (confirma que borra el disco) |
| Profile | Your name: `Cesar` · Server name: **`minipc`** · Username: **`cesar`** (en minúsculas) · Contraseña segura (apúntala) |
| Ubuntu Pro | **Skip for now** |
| SSH | ✅ **Install OpenSSH server**. "Import SSH key": no |
| Featured snaps | **No marques ninguno** (Docker tampoco) |

Espera a que termine (5–10 minutos) → **Reboot Now**. Cuando lo pida, **saca el pendrive** y pulsa Enter.

Al arrancar verás `minipc login:`. Entra con tu usuario y contraseña. Escribe:
```bash
ip -4 addr show | grep inet
```
La IP que no es `127.0.0.1` es la del mini PC (p. ej. `192.168.1.45`). **Desde aquí ya puedes desconectar la pantalla y el teclado.**

## Fase 4 · Conectarte desde el PC por SSH

SSH es una forma de abrir una terminal del mini PC desde otro ordenador. En tu PC, abre **PowerShell** y escribe (cambia la IP por la tuya):
```powershell
ssh cesar@192.168.1.45
```
- La primera vez pregunta "Are you sure you want to continue connecting?" → escribe `yes`.
- Pon tu contraseña. Al escribirla no se ve nada; es normal.

Ya estás dentro del mini PC: el texto empieza por `cesar@minipc:~$`.

> Después de la fase 5 también podrás conectarte con `ssh cesar@minipc.local`, sin acordarte de la IP.

## Fase 5 · Script de instalación (≈10 minutos)

Dentro del SSH, pega:
```bash
curl -fsSL https://raw.githubusercontent.com/cesucede17/cesucede17/claude/elegant-noether-8104mp/inversion/scripts/setup-minipc.sh -o setup-minipc.sh
less setup-minipc.sh        # opcional: leerlo antes (sal con la tecla q)
bash setup-minipc.sh
```
Te pedirá tu contraseña (para `sudo`). Hace esto:
- actualiza el sistema;
- pone la hora de Madrid y las actualizaciones de seguridad automáticas;
- **usa todo el disco** (Ubuntu solo asigna ~100 GB por defecto);
- activa el cortafuegos, dejando solo SSH abierto;
- instala `gh` (GitHub), `uv` (Python), `pre-commit`, `task`, `gitleaks` y **Claude Code**.

Al terminar debe salir "Listo" con una ✔ por cada paso. Si algo falla, cópiame el mensaje.

> El script no se ha podido probar en un Ubuntu real antes de dártelo: está revisado y analizado con shellcheck, pero esta es su primera ejecución. Se puede repetir sin problema: lo que ya esté instalado se salta.

## Fase 6 · Conectar GitHub y Claude

```bash
source ~/.bashrc
```

**GitHub:**
```bash
gh auth login
```
Responde:
- GitHub.com → HTTPS → Yes (autenticar git) → **Login with a web browser**.
- Te muestra un código de 8 caracteres y una dirección (`https://github.com/login/device`). Ábrela **en el móvil o en el PC**, pon el código y autoriza.

Después:
```bash
gh auth setup-git
git config --global user.name "Cesar"
git config --global user.email "TU-EMAIL-DE-GITHUB"
git config --global init.defaultBranch main
```

**Claude:**
```bash
claude
```
- Elige tema → **"Claude account with subscription"**.
- Te da un enlace: ábrelo en el móvil o en el PC, inicia sesión y **copia el código** que te muestra.
- Pega el código en la terminal (en PowerShell: clic derecho).
- Cuando veas el chat de Claude Code, escribe `/exit`.

Comprueba que todo responde:
```bash
claude --version && gh auth status && uv --version && task --version
```

## Fase 7 · Repos y pipeline personal

```bash
cd ~/proyectos
git clone -b claude/elegant-noether-8104mp https://github.com/cesucede17/platform-engineering-playbook
git clone https://github.com/cesucede17/finanzas-personales
claude
```
Dentro de Claude Code, pega:
```
Read platform-engineering-playbook/general-pipeline/INSTALL_PROMPT.md and follow it
```
Respuestas recomendadas, las mismas que en el PC:
- carpeta de proyectos: `/home/cesar/proyectos`;
- **sin servidor compartido**;
- todas las protecciones activas;
- **acepta los dos hooks**.

Al terminar, `/exit`.

## Fase 8 · Trabajar desde el móvil (Remote Control)

`tmux` mantiene la sesión abierta aunque cierres el SSH o apagues el PC:
```bash
tmux new -s claude
cd ~/proyectos/finanzas-personales
claude remote-control
```
- Sal de tmux **sin cerrarlo**: pulsa **Ctrl+B**, suelta, y pulsa **D**.
- Abre la **app de Claude** en el móvil → Claude Code. La sesión del mini PC aparece ahí y ya puedes trabajar desde cualquier sitio.
- Para volver a verla desde el SSH: `tmux attach -t claude`.

> Si el mini PC se reinicia (por un corte de luz o una actualización), repite esta fase. Más adelante lo dejamos como servicio que arranca solo.

**Consejo:** en la configuración del router, reserva una IP fija para el mini PC (suele llamarse "reserva DHCP" o "IP estática"). Así siempre tendrá la misma dirección.

**Siguiente paso:** escribe "listo" en la sesión de Claude Code en la nube donde hiciste esta guía. Pediré acceso a la carpeta `finanzas-personales` del mini PC y montaremos la estructura del proyecto con el playbook.

---

## Opcional: acceso por SSH desde fuera de casa (Tailscale)

Remote Control ya funciona fuera de casa sin hacer nada más. Esto solo hace falta si además quieres una **terminal** del mini PC desde el móvil:
```bash
curl -fsSL https://tailscale.com/install.sh | sh
sudo tailscale up
```
Abre el enlace que te muestra, inicia sesión e instala la app **Tailscale** en el móvil con la misma cuenta. Después, una app de SSH (p. ej. Termius) conecta con `cesar@minipc`. No se abre ningún puerto en el router.

## Problemas frecuentes

| Problema | Solución |
|---|---|
| El WiFi se corta de vez en cuando | El script ya desactiva el ahorro de energía del WiFi. Acerca el mini PC al router y usa la red de 5 GHz. Si sigue, avísame |
| No arranca desde el pendrive | Rehaz el pendrive con Rufus (GPT + UEFI). En la BIOS, en Boot, pon el pendrive el primero |
| `ssh` dice "Connection refused" | En la instalación no se marcó OpenSSH: en el mini PC, `sudo apt install openssh-server` |
| `minipc.local` no responde | Usa la IP. Si cambia a menudo, reserva una IP fija para el mini PC en el router |
| `claude: command not found` | `source ~/.bashrc`. Si sigue igual, vuelve a ejecutar `bash setup-minipc.sh` |
| El login de Claude no acepta el código | Copia el código completo, sin espacios. Si falla, cancela con Ctrl+C y repite con `claude` |

## Si el WiFi no aparece durante la instalación

Puede pasar si el instalador no reconoce la tarjeta WiFi. Hay dos salidas:

**Opción A: internet del móvil por USB (la más fácil).**
1. Conecta un **Android** al mini PC con el cable USB.
2. En el móvil: Ajustes → Conexiones → Zona Wi-Fi/Compartir conexión → activa **"Compartir conexión por USB"**.
3. En la pantalla Network del instalador aparece una interfaz nueva (`usb0` o `enx…`) con IP. Sigue la instalación con ella.
4. Al terminar, configura el WiFi con la opción B (paso 2 en adelante) y desconecta el móvil.

**Opción B: instalar sin red y configurar el WiFi después.**
1. En Network elige **"Continue without network"** y termina la instalación.
2. Ya en el sistema, mira el nombre de la interfaz WiFi: `ip link`. Es la que empieza por `wl`, por ejemplo `wlp2s0`.
3. Crea el archivo de configuración (cambia `wlp2s0`, `TU_WIFI` y `TU_CONTRASEÑA`):
   ```bash
   sudo nano /etc/netplan/60-wifi.yaml
   ```
   con este contenido. Respeta los espacios: son importantes.
   ```yaml
   network:
     version: 2
     wifis:
       wlp2s0:
         dhcp4: true
         access-points:
           "TU_WIFI":
             password: "TU_CONTRASEÑA"
   ```
   Guarda con Ctrl+O y Enter, y sal con Ctrl+X.
4. Aplica la configuración:
   ```bash
   sudo chmod 600 /etc/netplan/60-wifi.yaml
   sudo netplan apply
   ip -4 addr show | grep inet
   ```
   Debe aparecer tu IP en la interfaz `wl…`.
5. Si `netplan apply` da un error con "wpa_supplicant", falta el programa del WiFi y hay que instalarlo con internet: usa la opción A una vez, ejecuta `sudo apt install wpasupplicant` y repite el paso 4.

Si ninguna de las dos funciona, mándame una foto de lo que sale con `ip link` y `lspci | grep -i net`.
