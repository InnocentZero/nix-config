# My nix config

Need to write a lot more here, but see the literate comments in the source files itself.

![kbin + repo](./images/1.png)

![wall + ashell](./images/2.png)

![server homepage](./images/3.png)


![fastfetches](./images/4.png)

## How to start?

### Nixpad

- Boot the installer in UEFI mode. Turn off secure boot.
- **These commands wipe the target disk. CHECK WITH LSBLK**

```sh
sudo sgdisk --clear \
  --new=1:0:+1G --typecode=1:ef00 \
  --new=2:0:-16G --typecode=2:8309 \
  --new=3:0:0 --typecode=3:8309 /dev/nvme0n1
sudo udevadm settle

sudo mkfs.fat -F 32 -n EFI /dev/nvme0n1p1
sudo cryptsetup luksFormat --type luks2 --label rootenc /dev/nvme0n1p2
sudo cryptsetup luksFormat --type luks2 --label swapenc /dev/nvme0n1p3
sudo cryptsetup open /dev/nvme0n1p2 luks-root
sudo cryptsetup open /dev/nvme0n1p3 luks-swap
sudo mkfs.btrfs -L nixos /dev/mapper/luks-root
sudo mkswap /dev/mapper/luks-swap

sudo mount -o compress=zstd,noatime /dev/mapper/luks-root /mnt
sudo btrfs subvolume create /mnt/home
sudo btrfs subvolume create /mnt/nix
sudo mkdir -p /mnt/boot
sudo mount -o subvol=home,compress=zstd,noatime /dev/mapper/luks-root /mnt/home
sudo mount -o subvol=nix,compress=zstd,noatime /dev/mapper/luks-root /mnt/nix
sudo mount -o fmask=0077,dmask=0077 /dev/disk/by-label/EFI /mnt/boot
```

If it's new hardware, you might need to check the kernel drivers in hardware-config
and update them before you install from the flake.

From the repo root, run `sudo nixos-install --flake .#nixpad`.

After install, enter setup mode in secure boot UEFI and let lanzaboote do its thing

#### Stuff to run after startup

- rbw needs to register with bitwarden and then login
- signal needs to login
- websites login on firefox
- electronmail login
- pimsync sync

### Nixbox

- Boot the installer in UEFI mode. Turn off secure boot.
- **These commands wipe the target disk. CHECK WITH LSBLK**
- **You will need to change some parts of hardware-config if you're switching hardware!!**

On a minimal USB:

```sh
sudo parted /dev/nvme0n1 -- mklabel gpt
sudo parted /dev/nvme0n1 -- mkpart ESP fat32 1MiB 1025MiB
sudo parted /dev/nvme0n1 -- set 1 esp on
sudo parted /dev/nvme0n1 -- mkpart primary 1025MiB 100%

sudo mkfs.fat -F 32 -n EFI /dev/nvme0n1p1

sudo cryptsetup luksFormat --type luks2 --label rootenc /dev/nvme0n1p2
sudo cryptsetup open /dev/disk/by-label/rootenc encroot

sudo mkfs.btrfs -L nixos /dev/mapper/encroot
sudo mount /dev/mapper/encroot /mnt
sudo btrfs subvolume create /mnt/home
sudo btrfs subvolume create /mnt/nix
sudo umount /mnt

sudo mount -o compress=zstd,noatime /dev/mapper/encroot /mnt
sudo mkdir -p /mnt/{home,nix,boot}
sudo mount -o subvol=home,compress=zstd,noatime /dev/mapper/encroot /mnt/home
sudo mount -o subvol=nix,compress=zstd,noatime /dev/mapper/encroot /mnt/nix
sudo mount -o umask=0077 /dev/disk/by-label/EFI /mnt/boot
```

- nixbox will have zero open lan ports. You **need** to be connected to the PC or comment out the firewalling

#### Stuff to run after

- netbird: `sudo netbird up --setup-key <insert-key-here> --extra-dns-labels "*.nixbox"`

- To restore from backup:
  - mount the backup drive
  - `sudo systemctl stop 'compose-*.service'`

- Following that, run the migration:

```sh
sudo rsync -aH --numeric-ids --delete /mnt/backup/nixbox-backup/config/ ~/docker/config/
sudo rsync -aH --numeric-ids --delete /mnt/backup/nixbox-backup/data/   ~/docker/data/
sudo rsync -aH --numeric-ids --delete /mnt/backup/nixbox-backup/content/ ~/docker/content/
```

- Now you need to migrate the postgresql databases

```sh
sudo docker start immich-postgres paperless-postgres audiomuse-postgres miniflux-postgres; sleep 5

sudo docker exec immich-postgres psql -U postgres -d postgres -c "DROP DATABASE IF EXISTS immich; CREATE DATABASE immich;"
gunzip -c /mnt/backup/nixbox-backup/db/immich.sql.gz \
  | sed "s/SELECT pg_catalog.set_config('search_path', '', false);/SELECT pg_catalog.set_config('search_path', 'public, pg_catalog', true);/g" \
  | sudo docker exec -i immich-postgres psql -U postgres -d immich --single-transaction --set ON_ERROR_STOP=on

sudo docker exec paperless-postgres psql -U paperless -d postgres -c "DROP DATABASE IF EXISTS paperless; CREATE DATABASE paperless OWNER paperless;"
gunzip -c /mnt/backup/nixbox-backup/db/paperless.sql.gz \
  | sudo docker exec -i paperless-postgres psql -U paperless -d paperless --single-transaction --set ON_ERROR_STOP=on

sudo docker exec audiomuse-postgres psql -U audiomuse -d postgres -c "DROP DATABASE IF EXISTS audiomusedb; CREATE DATABASE audiomusedb OWNER audiomuse;"
gunzip -c /mnt/backup/nixbox-backup/db/audiomuse.sql.gz \
  | sudo docker exec -i audiomuse-postgres psql -U audiomuse -d audiomusedb --single-transaction --set ON_ERROR_STOP=on

sudo docker exec miniflux-postgres psql -U miniflux -d postgres -c "DROP DATABASE IF EXISTS miniflux; CREATE DATABASE miniflux OWNER miniflux;"
gunzip -c /mnt/backup/nixbox-backup/db/miniflux.sql.gz \
  | sudo docker exec -i miniflux-postgres psql -U miniflux -d miniflux --single-transaction --set ON_ERROR_STOP=on

sudo systemctl start 'compose-*.service'

sudo docker exec paperless document_thumbnails
```

If, **AND ONLY IF** you're starting from zero (aka no backups):

- In SFTPGo admin webui
  - create user `innocentzero` and add public key
  - Per-directory permissions:
    - `/` = `*`
    - `/paperless/library` = `list,download`
    - `/immich/uploads` = `list,download`
- For forgejo + gollum, remove the `my_home` repo gollum created and create one from forgejo initialized, then restart the compose-forgejo.service
- For navidrome + audiomuse
  - Create navidrome admin
  - In audiomuse, choose navidrome, URL http://navidrome:4533, enter navidrome login, and start analysis
  - in navidrome, settings -> plugins -> audiomuseai: enable, set API URL http://audiomuse:8000, leave API token blank
- for immich
  - create admin -> administration -> storage template: enable and set `{{y}}/{{y}}-{{MM}}/{{filename}}`
  - administration -> external libraries: create library, import `/mnt/media/immich`, and scan
- For paperless:
  - create `~/docker/config/paperless/paperless.env` (mode `0600`) with `PAPERLESS_SECRET_KEY`,
    `PAPERLESS_DBPASS`, and a matching `POSTGRES_PASSWORD` before starting `compose-paperless.service`
  - create admin login: `sudo docker exec -it paperless python3 manage.py createsuperuser`
- For jellyfin and kavita:
  - jellyfin: add `/media` `/media2` and `/media3`
  - kavita: add `/books` and `/manga`
- For Miniflux + ReactFlux:
  - create admin login: `sudo docker exec -it miniflux miniflux -create-admin`
  - sign in to ReactFlux (`http://rss.nixbox.netbird.cloud`) or mobile apps using server URL `http://miniflux.nixbox.netbird.cloud`
- For Readeck:
  - open `http://readeck.nixbox.netbird.cloud` and create the initial admin user on first visit
- For Omniverse:
  - Open `http://omniverse.nixbox.netbird.cloud` over NetBird and reconnect the Mbin account once in Settings to grant notification access.
  - Omniverse has no separate login. Only allow trusted peers to reach it; anyone who can open it can use the connected accounts.
  - Restore `~/docker/data/omniverse/.kek` with the SQLite database. To update the fork, change the pinned archive URL and checksum in the stack’s `compose.yaml`, then rebuild/switch.
- For ezBookkeeping:
  - create `~/docker/config/ezbookkeeping/ezbookkeeping.env` (mode `0600`) with `EBK_SECURITY_SECRET_KEY`
    before starting `compose-ezbookkeeping.service`; the key also encrypts 2FA secrets, so restore it with
    the data
- For Immich, AudioMuse and Miniflux, create these (mode `0600`) before starting their services:
  - `~/docker/config/immich/immich.env`: `DB_PASSWORD` and a matching `POSTGRES_PASSWORD`
  - `~/docker/config/audiomuse/audiomuse.env`: `POSTGRES_PASSWORD`
  - `~/docker/config/miniflux/miniflux.env`: `POSTGRES_PASSWORD` and
    `DATABASE_URL=postgres://miniflux:<same password>@db/miniflux?sslmode=disable`


## TODO list

- [ ] Zero setuid binaries article: https://hedgedoc.grimmauld.de/s/P2_wvU0w58
- [ ] switch to Shenix (my own custom evaluator, in any case cppnix has become faster than lix)
- [ ] Use a nix DSL if possible (Shen is the way of life)
- [ ] Rewrite todoman in rust (ongoing)
- [ ] Fork nixpak and just run things yourself

## Basic ideas

Deps here mean things the program doesn't directly depend on, but I configure them to

Eg: fonts configured in style.css/commands run by a script/keybinds specified in niri etc

- EVERYTHING IS SINGLE USER
- REDUCE MAINTENANCE BURDEN!
- I have been told this is dendritic but custom? In any case idc lol
- If writing a script, try to pass the deps to the script
- In general, try to have the deps of a particular package close to the package config
- I want to keep options defined close to where I'm using them.
- I also want to bundle soft deps/logical deps together.
