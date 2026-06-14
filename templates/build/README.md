# Job: build container image

Buduje obraz kontenera przy użyciu **Buildah** na podstawie pliku konfiguracyjnego `config.yml`, eksportuje go jako artefakt `container-image.tar` i commituje do lokalnego storage pod tagiem `$RELEASE_CANDIDATE_TAG`.

## Co robi

1. **Inicjalizacja** — przypisuje i eksportuje `BASE_IMAGE`, `FULL_IMAGE_NAME`, `BUILDAH_CMD`
2. **Before build commands** — wykonuje polecenia z `before_build_commands` *na runnerze*, poza kontenerem
3. **Init container** — tworzy kontener roboczy (`buildah from`), wykrywa rodzinę OS z `/etc/os-release`
4. **Apply labels** — ustawia etykiety OCI (`buildah config --label`)
5. **Install ca-certificates** — instaluje `ca-certificates` zależnie od rodziny OS (apt/dnf/apk)
6. **Configure repositories** — dodaje repozytoria APT do `/etc/apt/sources.list.d/` (Debian/Ubuntu)
7. **Install packages** — instaluje pakiety z listy `packages` zależnie od OS
8. **Copy files** — kopiuje pliki z workspace runnera do obrazu (`buildah copy`)
9. **Set env variables** — ustawia zmienne środowiskowe obrazu (`buildah config --env`)
10. **Extra commands** — wykonuje polecenia *wewnątrz kontenera* (`buildah run -- bash -c`)
11. **Configure user** — tworzy użytkownika, ustawia chown/sudo/finalnego usera
12. **Set entrypoint & cmd** — ustawia `--entrypoint` i `--cmd`
13. **Commit & export** — commituje obraz, eksportuje do `container-image.tar`, sprząta

## Kiedy się uruchamia

- ✔️ Zawsze (`when: on_success`)

## Zmienne

| Zmienna | Wartość domyślna | Opis |
|---------|-----------------|------|
| `BUILDAH_CONFIG_FILE_PATH` | `config.yml` | Ścieżka do pliku konfiguracyjnego Buildah |
| `BUILDAH_STORAGE_ROOT` | `/tmp/buildah-root` | Katalog główny storage Buildah |
| `BUILDAH_STORAGE_RUNROOT` | `/tmp/buildah-runroot` | Katalog runroot Buildah |
| `RELEASE_CANDIDATE_TAG` | z `versioning.env` | Tag obrazu (ustawiany przez `🕵 Set Version`) |
| `DOCS_MD_FILE_PATH` | `technologies/image-builder/jobs/build/README.md` | Ścieżka do dokumentacji |

## Wymagania obrazu

Obraz musi zawierać `buildah` i `yq`.

Aktualny obraz: `registry.gitlab.com/pl.rachuna-net/artifacts/containers/buildah:1.1.0`

## Struktura `config.yml`

### Minimalna

```yaml
base_image: debian:12-slim
```

### Pełna

```yaml
base_image: debian:12-slim

before_build_commands:
  - echo "Preparing build context..."

labels:
  org.opencontainers.image.source: "$CI_PROJECT_URL"
  org.opencontainers.image.revision: "$CI_COMMIT_SHA"

custom_repos:
  - name: hashicorp
    key_url: https://apt.releases.hashicorp.com/gpg
    key_path: /usr/share/keyrings/hashicorp-archive-keyring.gpg
    repo_entry: deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com noble main

packages:
  - curl
  - ca-certificates

copy:
  - source: ./bin/app
    destination: /usr/local/bin/app

env:
  APP_ENV: production

extra_commands:
  - chmod +x /usr/local/bin/app

user:
  name: app
  shell: /bin/bash
  home: /home/app
  chown: /usr/local/bin/app
  uid: 1000
  enable_sudo: false

set_user: app
entrypoint: ["/usr/local/bin/app"]
cmd: ["--help"]
```

## Pola `config.yml`

**Wymagane:**

- `base_image` — obraz bazowy przekazywany do `buildah from`

**Opcjonalne:**

- `before_build_commands` — polecenia wykonywane *poza kontenerem* przed budową
- `labels` — mapowanie `key: value` → `buildah config --label`
- `custom_repos` — repozytoria APT (Debian/Ubuntu); pola: `name`, `key_url`, `key_path`, `repo_entry`
- `packages` — lista pakietów; instalowane przez apt/dnf/apk zależnie od OS (word splitting celowy — każdy pakiet jako osobny argument)
- `copy` — lista `{source, destination}` → `buildah copy`
- `env` — zmienne środowiskowe → `buildah config --env`
- `extra_commands` — polecenia wykonywane *wewnątrz kontenera* przez `bash -c` (wymaga `bash` w obrazie)
- `user.name` / `user.shell` / `user.home` / `user.uid` / `user.chown` / `user.enable_sudo` — konfiguracja użytkownika
- `set_user` — finalny użytkownik obrazu → `buildah config --user`
- `entrypoint` / `cmd` — zalecane jako lista YAML; `buildah config --entrypoint` / `--cmd`

## Obsługiwane rodziny OS

| Rodzina | Wykrywanie (`ID_LIKE` / `ID`) | Menedżer pakietów |
|---------|------------------------------|-------------------|
| Debian / Ubuntu | `debian`, `ubuntu` | `apt-get` |
| RHEL / Fedora / CentOS | `rhel`, `fedora`, `centos` | `dnf` |
| Alpine | `alpine` | `apk` |

> `custom_repos` obsługiwane wyłącznie dla Debian/Ubuntu (zapis do `/etc/apt/sources.list.d/`).

## Typowe problemy

**`bash: not found` (Alpine)**
Dodaj `bash` do `packages`, ponieważ `extra_commands` używają `bash -c`.

**`E: Unable to locate package`**
Upewnij się, że `packages` w `config.yml` to lista YAML — każdy pakiet jako osobna pozycja, nie jeden string ze spacjami.

**Błąd pobierania klucza GPG**
Sprawdź dostępność `key_url` i poprawność `key_path` w `repo_entry` (`signed-by=...`).

**`copy: no such file or directory`**
`source` odnosi się do ścieżki w workspace runnera — upewnij się, że plik istnieje przed buildem.
