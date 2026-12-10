#!/usr/bin/env bash
# Paket dizileri adlarıyla (PAC_<kategori>) okunur.
# shellcheck disable=SC2034
# Arch Linux için günlük kullanım programları: arşivler, Windows (.exe)
# programları, oyun başlatıcıları, internet, medya, ofis, sistem araçları,
# yazı tipleri ve geliştirme araçları. Her kategori ayrı sorulur.
#
#   ./arch-uygulamalar.sh            kategorileri tek tek sor
#   ./arch-uygulamalar.sh --hepsi    hepsini sormadan kur
#   ./arch-uygulamalar.sh --kuru     hiçbir şey kurmadan ne yapacağını göster
#   ./arch-uygulamalar.sh --liste    sadece listeyi göster
#
# Normal kullanıcı olarak çalıştırın (sudo şifresini kendisi sorar).
# Tekrar çalıştırmak güvenlidir: kurulu olanlar atlanır. Depoda bulunmayan
# bir paket kurulumu durdurmaz; sonda "kurulamayanlar" olarak listelenir.

set -u

HEPSI=0 KURU=0 LISTE=0
KULLANICI=${USER:-$(id -un)}
for a in "$@"; do
    case $a in
        --hepsi | -y) HEPSI=1 ;;
        --kuru | --dry-run) KURU=1 ;;
        --liste) LISTE=1 ;;
        -h | --help) sed -n '2,13p' "$0"; exit 0 ;;
        *) echo "Bilinmeyen seçenek: $a" >&2; exit 1 ;;
    esac
done

say() { printf '\n\033[1;35m==>\033[0m \033[1m%s\033[0m\n' "$*"; }
bilgi() { printf '   %s\n' "$*"; }
uyar() { printf '\033[1;33m!!\033[0m %s\n' "$*" >&2; }
calis() {
    if [ "$KURU" = 1 ]; then printf '   [kuru] %s\n' "$*"; else "$@"; fi
}
sor() {
    [ "$HEPSI" = 1 ] && return 0
    local c
    read -r -p "$1 [E/h] " c </dev/tty || return 1
    case ${c,,} in "" | e | evet | y | yes) return 0 ;; *) return 1 ;; esac
}

EKSIK=()   # depoda/AUR'da bulunamayanlar
HATA=()    # kurulurken hata verenler

# --- Kategoriler -----------------------------------------------------------
# Her kategori: depo paketleri, AUR paketleri, Flatpak uygulamaları.
# Satır sonundaki açıklamalar listede gösterilir.

declare -A ACIKLAMA BASLIK
KATEGORILER=(temel arsiv windows oyun internet medya ofis sistem yazitipi gelistirme yazici)

BASLIK[temel]="Temel sistem"
ACIKLAMA[temel]="Paket yardımcısı (paru), Flatpak + Flathub, güvenlik duvarı, ayna listesi ve önbellek temizliği, firmware güncellemeleri, şifre kasası (uygulamaların giriş bilgileri için), sıkıştırılmış RAM (zram)"
PAC_temel=(base-devel git flatpak reflector pacman-contrib fwupd man-db man-pages tealdeer bash-completion
    ufw gnome-keyring seahorse libsecret xdg-user-dirs xdg-utils xdg-desktop-portal-gtk xdg-desktop-portal-hyprland
    zram-generator usbutils pciutils wget curl rsync)
AUR_temel=()
FLAT_temel=(com.github.tchx84.Flatseal)

BASLIK[arsiv]="Arşiv dosyaları"
ACIKLAMA[arsiv]="zip, rar, 7z, tar.*, iso, cab ve Inno Setup .exe açma: File Roller (çift tık / sağ tık → Buraya çıkar), Thunar'da sağ tık menüsü, komut satırında 7z / unar"
PAC_arsiv=(file-roller thunar-archive-plugin 7zip unrar unzip zip unarchiver xz zstd lz4 lrzip cabextract innoextract)
AUR_arsiv=()
FLAT_arsiv=()

BASLIK[windows]="Windows programları (.exe)"
ACIKLAMA[windows]="Bottles (her program için ayrı, kolay Windows ortamı — önerilen), Wine + winetricks (çift tıkla .exe açma), Protontricks (Steam oyunlarına Windows bileşenleri)"
PAC_windows=(wine-staging wine-mono wine-gecko winetricks lib32-gnutls lib32-libpulse lib32-alsa-plugins lib32-openal lib32-sdl2 lib32-libxcomposite)
AUR_windows=()
FLAT_windows=(com.usebottles.bottles com.github.Matoking.protontricks)

BASLIK[oyun]="Oyun"
ACIKLAMA[oyun]="Steam, Heroic (Epic, GOG, Amazon), Lutris (Battle.net, EA, Ubisoft ve diğerleri), Prism Launcher (Minecraft), ProtonPlus (Proton-GE sürümleri), GameMode (oyunda performans), MangoHud (FPS göstergesi), Gamescope, oyun kolu kuralları, ekran kartına göre Vulkan sürücüleri"
PAC_oyun=(steam lutris gamemode lib32-gamemode mangohud lib32-mangohud gamescope prismlauncher
    vulkan-icd-loader lib32-vulkan-icd-loader lib32-mesa vulkan-tools)
AUR_oyun=(game-devices-udev)
FLAT_oyun=(com.heroicgameslauncher.hgl com.vysp3r.ProtonPlus)

BASLIK[internet]="İnternet ve iletişim"
ACIKLAMA[internet]="Vesktop (Wayland'de ekran paylaşımı çalışan Discord), Telegram, qBittorrent, LocalSend (telefona/bilgisayara kablosuz dosya), Thunderbird (e-posta)"
PAC_internet=(telegram-desktop qbittorrent thunderbird thunderbird-i18n-tr)
AUR_internet=(vesktop-bin localsend-bin)
FLAT_internet=()

BASLIK[medya]="Müzik, video, resim"
ACIKLAMA[medya]="mpv ve VLC (her video), Loupe (resim görüntüleyici), Spotify, OBS (kayıt/yayın), Kdenlive (video düzenleme), GIMP ve Krita (resim), Audacity (ses), EasyEffects (ses efektleri/ekolayzer), yt-dlp, codec'ler"
PAC_medya=(mpv vlc vlc-plugins-all loupe spotify-launcher obs-studio kdenlive gimp krita audacity easyeffects
    pavucontrol yt-dlp ffmpeg gst-plugins-good gst-plugins-bad gst-plugins-ugly gst-libav ffmpegthumbnailer tumbler)
AUR_medya=()
FLAT_medya=()

BASLIK[ofis]="Ofis ve belgeler"
ACIKLAMA[ofis]="LibreOffice (Türkçe), PDF görüntüleyici, Obsidian (not), hesap makinesi, metin düzenleyici, Türkçe yazım denetimi"
PAC_ofis=(libreoffice-fresh libreoffice-fresh-tr hunspell hunspell-en_us evince obsidian gnome-calculator mousepad)
AUR_ofis=(hunspell-tr)
FLAT_ofis=()

BASLIK[sistem]="Sistem araçları"
ACIKLAMA[sistem]="Mission Center (görev yöneticisi), btop, fastfetch, Diskler ve GParted (disk/biçimlendirme), Baobab (disk kullanımı), Timeshift (sistem yedeği/geri alma), nwg-look (GTK görünümü)"
PAC_sistem=(btop fastfetch gnome-disk-utility gparted baobab timeshift nwg-look dosfstools mtools)
AUR_sistem=()
FLAT_sistem=(io.missioncenter.MissionCenter)

BASLIK[yazitipi]="Yazı tipleri"
ACIKLAMA[yazitipi]="Noto (her dil ve emoji), Microsoft Office belgeleriyle uyumlu yazı tipleri (Liberation, Carlito, Caladea), Nerd Font"
PAC_yazitipi=(noto-fonts noto-fonts-cjk noto-fonts-emoji noto-fonts-extra ttf-liberation ttf-dejavu ttf-carlito ttf-caladea ttf-jetbrains-mono-nerd)
AUR_yazitipi=()
FLAT_yazitipi=()

BASLIK[gelistirme]="Geliştirme"
ACIKLAMA[gelistirme]="VS Code, GitHub CLI, lazygit, Node.js, Python araçları, Docker"
PAC_gelistirme=(github-cli lazygit nodejs npm python-pip python-pipx docker docker-compose docker-buildx)
AUR_gelistirme=(visual-studio-code-bin)
FLAT_gelistirme=()

BASLIK[yazici]="Yazıcı ve tarayıcı"
ACIKLAMA[yazici]="CUPS (yazdırma), yazıcı ayarları, ağdaki yazıcıları bulma, Belge Tarayıcı"
PAC_yazici=(cups cups-pdf system-config-printer avahi nss-mdns simple-scan sane-airscan)
AUR_yazici=()
FLAT_yazici=()

# --- Liste -----------------------------------------------------------------
listele() {
    local k a p f
    for k in "${KATEGORILER[@]}"; do
        printf '\n\033[1m%s\033[0m\n' "${BASLIK[$k]}"
        printf '%s\n' "${ACIKLAMA[$k]}" | fold -s -w 76 | sed 's/^/   /'
        local -n _p="PAC_$k" _a="AUR_$k" _f="FLAT_$k"
        p="${_p[*]:-}"; a="${_a[*]:-}"; f="${_f[*]:-}"
        [ -n "$p" ] && printf 'depo:    %s\n' "$p" | fold -s -w 70 | sed '1s/^/   /; 2,$s/^/            /'
        [ -n "$a" ] && printf '   AUR:     %s\n' "$a"
        [ -n "$f" ] && printf '   Flatpak: %s\n' "$f"
    done
}

if [ "$LISTE" = 1 ]; then
    listele
    exit 0
fi

# --- Hazırlık --------------------------------------------------------------
[ "$(id -u)" = 0 ] && { echo "Root olarak değil, normal kullanıcı olarak çalıştırın." >&2; exit 1; }
command -v pacman >/dev/null 2>&1 || { echo "Bu betik Arch Linux (pacman) içindir." >&2; exit 1; }

hazirla() {
    say "Hazırlık"
    # 32 bit kütüphaneler (Steam, Wine) multilib deposundan gelir.
    if ! grep -q '^\[multilib\]' /etc/pacman.conf; then
        bilgi "multilib deposu açılıyor (/etc/pacman.conf, yedeği: pacman.conf.yedek)"
        calis sudo cp /etc/pacman.conf /etc/pacman.conf.yedek
        calis sudo sed -i '/^#\[multilib\]/,/^#Include/ s/^#//' /etc/pacman.conf
    fi
    # Paralel indirme ve renkli çıktı.
    if grep -q '^#ParallelDownloads' /etc/pacman.conf; then
        calis sudo sed -i 's/^#ParallelDownloads.*/ParallelDownloads = 5/' /etc/pacman.conf
    fi
    grep -q '^#Color' /etc/pacman.conf && calis sudo sed -i 's/^#Color/Color/' /etc/pacman.conf

    bilgi "Sistem güncelleniyor"
    calis sudo pacman -Syu --noconfirm --needed base-devel git || HATA+=("sistem güncellemesi")

    AUR=""
    for h in paru yay; do command -v "$h" >/dev/null 2>&1 && { AUR=$h; break; }; done
    if [ -z "$AUR" ]; then
        bilgi "AUR yardımcısı yok: paru kuruluyor"
        if [ "$KURU" = 1 ]; then
            printf '   [kuru] git clone https://aur.archlinux.org/paru-bin.git && makepkg -si\n'
        else
            local t
            t=$(mktemp -d)
            git clone --depth 1 https://aur.archlinux.org/paru-bin.git "$t/paru-bin" && (cd "$t/paru-bin" && makepkg -si --noconfirm) || HATA+=("paru")
            rm -rf "$t"
        fi
        AUR=paru
    fi
}

# Depoda olanları kurar, olmayanları EKSIK'e yazar.
depo_kur() {
    local var="$1[@]" p var_ok=()
    for p in "${!var}"; do
        if pacman -Si "$p" >/dev/null 2>&1 || pacman -Qi "$p" >/dev/null 2>&1; then var_ok+=("$p"); else EKSIK+=("$p (depo)"); fi
    done
    [ "${#var_ok[@]}" -eq 0 ] && return
    calis sudo pacman -S --needed --noconfirm "${var_ok[@]}" || {
        # Toplu kurulum bir çakışmada durursa tek tek dene.
        for p in "${var_ok[@]}"; do calis sudo pacman -S --needed --noconfirm "$p" || HATA+=("$p"); done
    }
}

aur_kur() {
    local var="$1[@]" p
    for p in "${!var}"; do
        pacman -Qi "$p" >/dev/null 2>&1 && continue
        if [ "$KURU" = 0 ] && ! "$AUR" -Si "$p" >/dev/null 2>&1; then EKSIK+=("$p (AUR)"); continue; fi
        calis "$AUR" -S --needed --noconfirm "$p" || HATA+=("$p")
    done
}

FLATHUB_HAZIR=0
flat_kur() {
    local var="$1[@]" p
    for p in "${!var}"; do
        if [ "$FLATHUB_HAZIR" = 0 ]; then
            calis flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
            FLATHUB_HAZIR=1
        fi
        if [ "$KURU" = 0 ] && flatpak info "$p" >/dev/null 2>&1; then continue; fi
        calis flatpak install -y --noninteractive flathub "$p" || HATA+=("$p (Flatpak)")
    done
}

# Ekran kartına göre 32/64 bit Vulkan sürücüleri (oyunlar ve Wine için).
vulkan_suruculeri() {
    local gpu ek=()
    gpu=$(lspci 2>/dev/null | grep -Ei 'vga|3d|display')
    grep -qi 'amd\|ati' <<<"$gpu" && ek+=(vulkan-radeon lib32-vulkan-radeon)
    grep -qi 'intel' <<<"$gpu" && ek+=(vulkan-intel lib32-vulkan-intel)
    if grep -qi 'nvidia' <<<"$gpu"; then
        if pacman -Qq nvidia-utils >/dev/null 2>&1; then
            ek+=(lib32-nvidia-utils)
        else
            uyar "NVIDIA kart var ama NVIDIA sürücüsü kurulu değil: önce 'nvidia-open' (yeni kartlar) ya da 'nvidia' kurun."
        fi
    fi
    if [ "${#ek[@]}" -gt 0 ]; then
        bilgi "Ekran kartı sürücüleri: ${ek[*]}"
        VULKAN=("${ek[@]}")
        depo_kur VULKAN
    fi
}

# --- Kategoriye özel ayarlar -----------------------------------------------
sonra_temel() {
    calis sudo systemctl enable --now ufw.service
    calis sudo ufw default deny incoming
    calis sudo ufw default allow outgoing
    calis sudo ufw --force enable
    calis sudo systemctl enable --now paccache.timer fstrim.timer
    # Türkiye'ye yakın, hızlı aynalar; haftada bir yenilenir.
    if [ "$KURU" = 1 ] || [ ! -f /etc/xdg/reflector/reflector.conf.yedek ]; then
        calis sudo cp -n /etc/xdg/reflector/reflector.conf /etc/xdg/reflector/reflector.conf.yedek
        calis sudo sh -c 'printf "%s\n" "--save /etc/pacman.d/mirrorlist" "--protocol https" "--country Turkey,Germany,Bulgaria,Romania" "--latest 10" "--sort rate" > /etc/xdg/reflector/reflector.conf'
    fi
    calis sudo systemctl enable reflector.timer
    # RAM'in yarısı kadar sıkıştırılmış takas alanı.
    if [ "$KURU" = 1 ] || [ ! -f /etc/systemd/zram-generator.conf ]; then
        calis sudo sh -c 'printf "[zram0]\nzram-size = ram / 2\ncompression-algorithm = zstd\n" > /etc/systemd/zram-generator.conf'
    fi
    calis xdg-user-dirs-update
}

sonra_windows() {
    # .exe dosyaları çift tıkla Wine ile açılsın.
    local d=/usr/share/applications/wine.desktop
    if [ "$KURU" = 1 ] || [ -f "$d" ]; then
        calis xdg-mime default wine.desktop application/x-ms-dos-executable application/x-msdownload application/vnd.microsoft.portable-executable
    else
        mkdir -p "$HOME/.local/share/applications"
        printf '%s\n' "[Desktop Entry]" "Type=Application" "Name=Wine (Windows programı)" "Exec=wine start /unix %f" "MimeType=application/x-ms-dos-executable;application/x-msdownload;application/vnd.microsoft.portable-executable;" "Icon=wine" "NoDisplay=true" >"$HOME/.local/share/applications/wine.desktop"
        xdg-mime default wine.desktop application/x-ms-dos-executable application/x-msdownload application/vnd.microsoft.portable-executable
    fi
}

sonra_oyun() {
    vulkan_suruculeri
    calis sudo usermod -aG gamemode "$KULLANICI"
    # Bazı oyunlar (CS2, Star Citizen, DayZ…) daha fazla bellek eşlemesi ister.
    if [ "$KURU" = 1 ] || [ ! -f /etc/sysctl.d/80-oyun.conf ]; then
        calis sudo sh -c 'echo "vm.max_map_count = 2147483642" > /etc/sysctl.d/80-oyun.conf'
        calis sudo sysctl --system
    fi
}

sonra_gelistirme() {
    calis sudo systemctl enable --now docker.socket
    calis sudo usermod -aG docker "$KULLANICI"
}

sonra_yazici() {
    calis sudo systemctl enable --now cups.socket avahi-daemon.service
    # Ağdaki yazıcılar için .local adları.
    if ! grep -q 'mdns_minimal' /etc/nsswitch.conf; then
        calis sudo sed -i 's/^hosts: mymachines /hosts: mymachines mdns_minimal [NOTFOUND=return] /' /etc/nsswitch.conf
    fi
}

sonra_arsiv() { :; }
sonra_internet() { :; }
sonra_medya() { :; }
sonra_ofis() { :; }
sonra_sistem() { :; }
sonra_yazitipi() { calis fc-cache -f; }

# --- Kurulum ---------------------------------------------------------------
SECILEN=()
if [ "$HEPSI" = 1 ]; then
    SECILEN=("${KATEGORILER[@]}")
else
    printf 'Kurulabilecekler (tam liste için: %s --liste):\n' "$0"
    for k in "${KATEGORILER[@]}"; do
        printf '\n\033[1m%s\033[0m\n' "${BASLIK[$k]}"
        printf '%s\n' "${ACIKLAMA[$k]}" | fold -s -w 76 | sed 's/^/   /'
        sor "   Kurulsun mu?" && SECILEN+=("$k")
    done
fi
[ "${#SECILEN[@]}" -eq 0 ] && { echo "Hiçbir şey seçilmedi."; exit 0; }

# Flatpak ve paru'yu temel kategori olmadan da hazırla (başkaları onlara muhtaç).
hazirla
pacman -Qq flatpak >/dev/null 2>&1 || calis sudo pacman -S --needed --noconfirm flatpak

for k in "${SECILEN[@]}"; do
    say "${BASLIK[$k]}"
    depo_kur "PAC_$k"
    aur_kur "AUR_$k"
    flat_kur "FLAT_$k"
    "sonra_$k"
done

# --- Özet ------------------------------------------------------------------
say "Bitti"
if [ "${#EKSIK[@]}" -gt 0 ]; then
    uyar "Depoda bulunamadı (adı değişmiş olabilir, atlandı): ${EKSIK[*]}"
fi
if [ "${#HATA[@]}" -gt 0 ]; then
    uyar "Kurulurken hata verdi: ${HATA[*]}"
fi
cat <<'EOF'

   Grup üyelikleri (gamemode, docker) ve zram için bir kez çıkış yapıp
   yeniden girin (en iyisi yeniden başlatın).

   İpuçları:
   - Windows programı: Bottles'ı açın → "Uygulama" ortamı oluşturun →
     "Çalıştırılabilir dosya çalıştır" ile .exe'yi seçin. Basit programlar
     için .exe'ye çift tıklamak da yeter (Wine).
   - Steam: Ayarlar → Uyumluluk → "Diğer tüm oyunlar için Steam Play'i
     etkinleştir". Oyunun başlatma seçeneklerine: gamemoderun mangohud %command%
   - Epic / GOG oyunları: Heroic. Battle.net, EA, Ubisoft: Lutris
     (lutris.net'te oyunun "Install" düğmesi).
   - Proton-GE gibi ek Proton sürümleri: ProtonPlus.
   - Arşiv: dosyaya sağ tık → "Buraya Çıkar" ya da File Roller ile açın.
   - Sistem yedeği: Timeshift'i açıp bir kez ayarlayın; güncellemeden önce
     anlık görüntü almak iyi bir alışkanlıktır.
EOF
