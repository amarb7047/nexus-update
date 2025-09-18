#!/bin/bash

INSTALL_DIR="$HOME/.nexus/bin"
NEXUS_CLI="$INSTALL_DIR/nexus-network"
LAUNCHER="$HOME/start_nexus_node.sh"
SERVICE_PATH="$HOME/.config/systemd/user"
SERVICE_FILE="$SERVICE_PATH/crypto_kotha_nexus.service"
NODE_ID_FILE="$HOME/.nexus_node_id"
WALLET_FILE="$HOME/wallet.txt"

function header() {
  clear
  echo ""
  echo "██████╗░██████╗░██╗░█████╗░████████╗░█████╗░  ██╗░░██╗░█████╗░████████╗██╗░░██╗██╗░░░██╗"
  echo "██╔══██╗██╔══██╗██║██╔══██╗╚══██╔══╝██╔══██╗  ██║░░██║██╔══██╗╚══██╔══╝██║░░██║╚██╗░██╔╝"
  echo "██████╔╝██████╔╝██║███████║░░░██║░░░███████║  ███████║███████║░░░██║░░░███████║░╚████╔╝░"
  echo "██╔═══╝░██╔══██╗██║██╔══██║░░░██║░░░██╔══██║  ██╔══██║██╔══██║░░░██║░░░██╔══██║░░╚██╔╝░░"
  echo "██║░░░░░██║░░██║██║██║░░██║░░░██║░░░██║░░██║  ██║░░██║██║░░██║░░░██║░░░██║░░██║░░░██║░░░"
  echo "╚═╝░░░░░╚═╝░░╚═╝╚═╝╚═╝░░╚═╝░░░╚═╝░░░╚═╝░░╚═╝  ╚═╝░░╚═╝╚═╝░░╚═╝░░░╚═╝░░░╚═╝░░╚═╝░░░╚═╝░░░"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "        🚀 Crypto Kotha Nexus Setup Tool"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "         🔧 Created by: Crypto Kotha"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo " 💬 Telegram Group: https://t.me/CryptoKotha7047"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
}

function pause() {
  read -rp "👉 Press Enter to return to main menu..."
}

function install_cli() {
  header
  echo "📥 Installing Nexus CLI..."
  mkdir -p "$INSTALL_DIR"
  if [ -f "$NEXUS_CLI" ]; then
    echo "✅ Nexus CLI already installed."
  else
    curl https://cli.nexus.xyz/ | sh || {
      echo "❌ Installation failed!"
      pause
      return
    }
  fi
  echo '✅ Installation complete! Please restart terminal if first time.'
  pause
}

function give_permission() {
  header
  echo "🔐 Giving executable permission..."
  chmod +x "$NEXUS_CLI"
  export PATH="$INSTALL_DIR:$PATH"
  echo "✅ Permission granted."
  pause
}

function register_wallet() {
  header
  if [ -f "$WALLET_FILE" ]; then
    echo "👜 Existing Wallet: $(cat $WALLET_FILE)"
    read -rp "♻️ Do you want to change it? (y/N): " CHANGE
    if [[ "$CHANGE" != "y" ]]; then pause; return; fi
  fi
  read -rp "👜 Enter your wallet address: " WALLET
  echo "$WALLET" > "$WALLET_FILE"
  $NEXUS_CLI register-user --wallet-address "$WALLET"
  echo "✅ Wallet registered."
  pause
}

function add_node_id() {
  header
  get_saved_node_id

  read -rp "🆔 Enter your Node ID: " NEW_NODE_ID
  echo "$NEW_NODE_ID" > "$NODE_ID_FILE"
  $NEXUS_CLI register-node --node-id "$NEW_NODE_ID"

  echo "📦 Creating node launcher..."
  cat <<EOF > "$LAUNCHER"
#!/bin/bash
$NEXUS_CLI start --node-id $NEW_NODE_ID
EOF
  chmod +x "$LAUNCHER"

  echo "🛑 Checking for existing node screen..."
  screen -S nexus_node -X quit >/dev/null 2>&1

  echo "🖥️ Starting node in screen session..."
  screen -dmS nexus_node bash "$LAUNCHER"
  echo "✅ Node started."
  pause
}

function get_saved_node_id() {
  if [ -f "$NODE_ID_FILE" ]; then
    echo "🆔 Existing Node ID: $(cat $NODE_ID_FILE)"
  else
    echo "❌ No Node ID saved."
  fi
}

function setup_autorun() {
  header
  echo "⚙️ Setting up auto-start via systemd..."
  mkdir -p "$SERVICE_PATH"
  cat <<EOF > "$SERVICE_FILE"
[Unit]
Description=Crypto Kotha Nexus Auto Start Node
After=network.target

[Service]
ExecStart=$LAUNCHER
Restart=always

[Install]
WantedBy=default.target
EOF

  systemctl --user daemon-reexec
  systemctl --user daemon-reload
  systemctl --user enable crypto_kotha_nexus.service
  systemctl --user start crypto_kotha_nexus.service
  loginctl enable-linger "$USER"
  echo "✅ Auto-start enabled."
  pause
}

function uninstall_all() {
  header
  echo "🧹 Uninstalling everything..."
  echo "⛔ Stopping services and node..."
  systemctl --user stop crypto_kotha_nexus.service 2>/dev/null
  systemctl --user disable crypto_kotha_nexus.service 2>/dev/null
  screen -ls | grep -o "nexus_node_[0-9]*" | while read -r s; do screen -S "$s" -X quit; done
  screen -S nexus_node -X quit >/dev/null 2>&1

  echo "🗑️ Removing files..."
  rm -f "$SERVICE_FILE"
  rm -f "$LAUNCHER"
  rm -rf "$INSTALL_DIR"
  rm -f "$NODE_ID_FILE" "$WALLET_FILE"
  rm -rf "$HOME/.nexus"
  rm -f "$HOME"/start_nexus_node_*.sh

  echo "🔄 Reloading systemd..."
  systemctl --user daemon-reexec
  systemctl --user daemon-reload

  echo "✅ Uninstall complete."
  pause
}

function screen_status() {
  header
  echo "🧠 Active screen sessions:"
  screen -ls || echo "❌ No active screens."
  pause
}

function stop_node() {
  header
  echo "🛑 Stopping all running Nexus node screen sessions..."
  SESSIONS=$(screen -ls | grep -o "nexus_node[^[:space:]]*")
  if [ -z "$SESSIONS" ]; then
    echo "⚠️ No running Nexus node screen sessions found."
  else
    for s in $SESSIONS; do
      screen -S "$s" -X quit
      echo "✅ Stopped session: $s"
    done
  fi
  pause
}

function run_multiple_nodes() {
  header
  read -rp "🔢 How many nodes do you want to run? (1-100): " NODE_COUNT
  if ! [[ "$NODE_COUNT" =~ ^[0-9]+$ ]] || [ "$NODE_COUNT" -lt 1 ] || [ "$NODE_COUNT" -gt 100 ]; then
    echo "❌ Invalid number. Please enter between 1 and 100."
    pause
    return
  fi
  for ((i=1; i<=NODE_COUNT; i++)); do
    echo "🔧 Node $i:"
    read -rp "🆔 Enter Node ID for node $i: " NODE_ID
    LAUNCHER_MULTI="$HOME/start_nexus_node_$i.sh"
    cat <<EOF > "$LAUNCHER_MULTI"
#!/bin/bash
$NEXUS_CLI start --node-id $NODE_ID
EOF
    chmod +x "$LAUNCHER_MULTI"
    echo "🖥️ Starting node $i in screen session 'nexus_node_$i'..."
    screen -dmS "nexus_node_$i" bash "$LAUNCHER_MULTI"
  done
  echo "✅ All $NODE_COUNT nodes started in separate screen sessions."
  pause
}

function main_menu() {
  while true; do
    header
    echo "🔘 Select an option:"
    echo "1️⃣ Install Nexus CLI"
    echo "2️⃣ Give CLI Permission"
    echo "3️⃣ Register Wallet"
    echo "4️⃣ Add Node ID & Start"
    echo "5️⃣ Setup Auto-Start on Reboot"
    echo "6️⃣ Show Screen Sessions"
    echo "7️⃣ Uninstall Everything"
    echo "8️⃣ Stop Nexus Node"
    echo "9️⃣ Run Multiple Nexus Nodes"
    echo "0️⃣ Exit"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    read -rp "👉 Enter your choice: " CHOICE
    case "$CHOICE" in
      1) install_cli ;;
      2) give_permission ;;
      3) register_wallet ;;
      4) add_node_id ;;
      5) setup_autorun ;;
      6) screen_status ;;
      7) uninstall_all ;;
      8) stop_node ;;
      9) run_multiple_nodes ;;
      0) echo "👋 Bye!"; exit 0 ;;
      *) echo "❌ Invalid choice!"; sleep 1 ;;
    esac
  done
}

main_menu

