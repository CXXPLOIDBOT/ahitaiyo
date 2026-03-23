#!/bin/bash

# ==========================================
# REDROID MULTI-INSTANCE MASTER (RMM)
# Versi: 2.0 - Stable Edition
# ==========================================

# Konfigurasi Warna
CYAN='\033[0;36m'
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
PURPLE='\033[0;35m'
NC='\033[0m'

# Konfigurasi Target (Ganti link APK dengan link Direct Download)
IMAGE_NAME="redroid/redroid:11.0.0-latest"
URL_AUTOCLICKER="https://github.com/CXXPLOIDBOT/ahitaiyo/blob/main/Klik%20otomatis_2.6.2.apk"
URL_MINER="http://hirudev.co-id.id/mining.apk" # Ganti link asli di sini
BASE_PORT=5555

# Cek Kebutuhan Dasar
check_requirements() {
    if ! command -v docker &> /dev/null; then echo -e "${RED}[!] Docker belum terinstal.${NC}"; exit 1; fi
    if ! command -v adb &> /dev/null; then sudo apt install adb -y &> /dev/null; fi
}

# Fungsi Cari Port Kosong
find_free_port() {
    local port=$1
    while ss -tuln | grep -q ":$port "; do ((port++)); done
    echo $port
}

# Fungsi Instalasi & Auto-Start (Berjalan di Background)
auto_provision() {
    local port=$1
    local name=$2
    
    # Tunggu Booting (Max 2 menit)
    local timer=0
    until adb connect localhost:$port | grep -q "connected" || [ $timer -eq 60 ]; do
        sleep 2
        ((timer++))
    done

    # 1. Download & Install APK
    mkdir -p ./apks
    [ ! -f "./apks/autoclicker.apk" ] && curl -L $URL_AUTOCLICKER -o ./apks/autoclicker.apk
    
    echo -e "${CYAN}[$name] Menginstall Auto Clicker...${NC}"
    adb -s localhost:$port install ./apks/autoclicker.apk
    
    # 2. Fitur Auto-Launch (Membuka aplikasi otomatis)
    # Ganti 'com.example.package' dengan package name asli aplikasi tersebut
    # adb -s localhost:$port shell monkey -p com.example.package -c android.intent.category.LAUNCHER 1
    
    echo -e "${GREEN}[$name] Android Siap Digunakan di Port $port!${NC}"
}

header() {
    clear
    echo -e "${PURPLE}==============================================${NC}"
    echo -e "${CYAN}      REDROID VIRTUAL MANAGER PRO             ${NC}"
    echo -e "${PURPLE}==============================================${NC}"
}

main_menu() {
    header
    echo -e "1) 🛠️  ${YELLOW}Setup System & GApps (Lakukan sekali)${NC}"
    echo -e "2) 🚀 ${GREEN}Deploy Virtual Android (Multi-instance)${NC}"
    echo -e "3) 📱 ${CYAN}Monitor Instance (Cek Port & Status)${NC}"
    echo -e "4) 🗑️  ${RED}Stop & Hapus Semua Instance${NC}"
    echo -e "5) 🚪 Keluar"
    echo -ne "\nPilih menu: "
    read opt
}

while true; do
    main_menu
    case $opt in
        1)
            echo -e "${YELLOW}[*] Menyiapkan Kernel Modules...${NC}"
            sudo apt install linux-modules-extra-`uname -r` -y
            sudo modprobe binder_linux devices="binder,hwbinder,vndbinder"
            sudo modprobe ashmem_linux
            git clone https://github.com/ayasa520/redroid-script.git
            echo -e "${GREEN}[+] Done! Jalankan 'python3 redroid-script/redroid.py -a 11.0.0 -gmnw' untuk build image.${NC}"
            sleep 3
            ;;
        2)
            echo -ne "\nBerapa banyak instance baru? "
            read count
            check_requirements
            for ((i=1; i<=count; i++)); do
                FREE_PORT=$(find_free_port $BASE_PORT)
                INSTANCE_NAME="TAP_VIRTUAL_${FREE_PORT}"
                
                docker run -itd --privileged \
                    --name "$INSTANCE_NAME" \
                    --memory-swappiness=0 \
                    -v "/data/$INSTANCE_NAME:/data" \
                    -p "$FREE_PORT:5555" \
                    -e "ro.product.model=Pixel 6" \
                    -e "ro.product.brand=Google" \
                    "$IMAGE_NAME" \
                    androidboot.redroid_width=720 androidboot.redroid_height=1280
                
                auto_provision $FREE_PORT $INSTANCE_NAME &
                BASE_PORT=$((FREE_PORT + 1))
            done
            echo -e "${GREEN}[+] $count Instance sedang diproses di background...${NC}"
            sleep 2
            ;;
        3)
            header
            docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" | grep "TAP_VIRTUAL"
            echo -ne "\nTekan Enter untuk kembali..."; read
            ;;
        4)
            docker stop $(docker ps -a -q --filter name=TAP_VIRTUAL) && docker rm $(docker ps -a -q --filter name=TAP_VIRTUAL)
            echo -e "${RED}[!] Semua instance dihapus.${NC}"
            sleep 2
            ;;
        5) exit 0 ;;
    esac
done
