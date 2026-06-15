# Komponent: builder

Komponent GitLab CI/CD buduje obraz kontenera za pomocą Buildah na podstawie
pliku YAML. Gotowy obraz zapisuje w pliku `container-image.tar` i publikuje w
cache GitLab CI o kluczu `image-builder`.

Komponent nie wysyła obrazu bezpośrednio do rejestru kontenerów.

## Użycie

```yaml
include:
  - component: $CI_SERVER_FQDN/dev.rachuna/pipelines/gitlab/components/bootstrap/_before_script@1.0.0
  - component: $CI_SERVER_FQDN/dev.rachuna/pipelines/gitlab/components/bootstrap/_after_script@1.0.0
  - component: $CI_SERVER_FQDN/dev.rachuna/pipelines/gitlab/components/image-builder/builder@1.0.0
    inputs:
      job-stage: build
      buildah-config-file-path: config.yml
```

Komponent korzysta z ukrytych jobów `.before_script` i `.after_script`, dlatego
muszą być dostępne w konfiguracji pipeline. W pipeline produkcyjnym należy
wskazywać opublikowany tag SemVer komponentów.

Domyślnie tworzony jest job `image-builder` w etapie `build`.

## Działanie

Job wykonuje kolejno:

1. Odczytuje obraz bazowy i pozostałe ustawienia z pliku konfiguracyjnego.
2. Wykonuje `before_build_commands` na runnerze, poza budowanym kontenerem.
3. Tworzy kontener roboczy i wykrywa rodzinę systemu z `/etc/os-release`.
4. Ustawia etykiety obrazu i instaluje certyfikaty CA.
5. Konfiguruje dodatkowe repozytoria oraz instaluje pakiety.
6. Kopiuje pliki, ustawia zmienne środowiskowe i wykonuje dodatkowe polecenia.
7. Opcjonalnie tworzy użytkownika oraz ustawia użytkownika, entrypoint i cmd.
8. Zapisuje obraz jako `$CI_REGISTRY_IMAGE:$RELEASE_CANDIDATE_VERSION`.
9. Eksportuje obraz do `container-image.tar` i zapisuje plik w cache.

Jeżeli `RELEASE_CANDIDATE_VERSION` nie jest ustawiona, komponent używa wersji
`0.0.1`. Utworzenie lokalnego tagu nie oznacza wysłania obrazu do
`$CI_REGISTRY_IMAGE`.

## Inputy

| Input | Typ | Wartość domyślna | Opis |
|---|---|---|---|
| `job-name` | `string` | `image-builder` | Nazwa joba budującego obraz. |
| `job-stage` | `string` | `build` | Etap pipeline, w którym zostanie uruchomiony job. |
| `job-image` | `string` | `registry.gitlab.com/dev.rachuna/artifacts/containers/buildah:1.2.0` | Obraz joba zawierający Buildah, `yq` i wymagane narzędzia. |
| `job-rules` | `array` | `[{ when: on_success }]` | Reguły określające warunki dodania joba do pipeline. |
| `job-needs` | `array` | `[]` | Lista zależności przekazywana do pola `needs`. |
| `job-resource-group` | `string` | `${CI_PIPELINE_ID}-${CI_JOB_NAME}` | Grupa zasobów ograniczająca równoległe wykonywanie joba. |
| `job-before-script` | `string` | `:` | Dodatkowy skrypt wykonywany przed budowaniem obrazu. |
| `job-after-script` | `string` | `:` | Dodatkowy skrypt wykonywany po zakończeniu budowania obrazu. |
| `buildah-config-file-path` | `string` | `config.yml` | Ścieżka do pliku konfiguracji obrazu. |
| `buildah-storage-root` | `string` | `/tmp/buildah-root` | Katalog root storage Buildah. |
| `buildah-storage-nonroot` | `string` | `/tmp/buildah-runroot` | Katalog runroot Buildah. |

Dozwolone wartości `job-stage` to: `.pre`, `prepare`, `dependency`,
`validate`, `build`, `deployment`, `tests`, `publish` i `.post`.

## Konfiguracja obrazu

Przykładowy `config.yml`:

```yaml
base_image: debian:12-slim

before_build_commands:
  - echo "Preparing build context"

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

### Pola pliku konfiguracyjnego

| Pole | Wymagane | Opis |
|---|---|---|
| `base_image` | tak | Obraz bazowy przekazywany do `buildah from`. |
| `before_build_commands` | nie | Lista poleceń wykonywanych na runnerze przed utworzeniem kontenera. |
| `labels` | nie | Mapa etykiet ustawianych przez `buildah config --label`. |
| `custom_repos` | nie | Lista dodatkowych repozytoriów APT. |
| `packages` | nie | Lista pakietów instalowanych przez `apt-get`, `dnf` albo `apk`. |
| `copy` | nie | Lista obiektów `source` i `destination` kopiowanych do obrazu. |
| `env` | nie | Mapa zmiennych środowiskowych ustawianych w obrazie. |
| `extra_commands` | nie | Lista poleceń wykonywanych w kontenerze przez `bash -c`. |
| `user` | nie | Parametry tworzonego użytkownika: `name`, `shell`, `home`, `chown`, `uid`, `enable_sudo`. |
| `set_user` | nie | Użytkownik ustawiany jako finalny użytkownik obrazu. |
| `entrypoint` | nie | Entrypoint obrazu, zalecany w formie listy YAML. |
| `cmd` | nie | Domyślne argumenty obrazu, zalecane w formie listy YAML. |

`custom_repos` zapisuje pliki w `/etc/apt/sources.list.d`, dlatego jest
przeznaczone dla obrazów Debian i Ubuntu. `extra_commands` wymaga dostępnego
polecenia `bash` w obrazie.

## Obsługiwane systemy

| Rodzina | Wykrywanie | Menedżer pakietów |
|---|---|---|
| Debian / Ubuntu | `ID_LIKE` lub `ID`: `debian`, `ubuntu` | `apt-get` |
| RHEL / Fedora / CentOS | `ID_LIKE` lub `ID`: `rhel`, `fedora`, `centos` | `dnf` |
| Alpine | `ID_LIKE` lub `ID`: `alpine` | `apk` |

Inna rodzina systemu powoduje zakończenie joba błędem podczas instalowania
certyfikatów CA.

## Cache i użycie obrazu

Plik `container-image.tar` jest zapisywany w cache z polityką `push`. Kolejny
job może pobrać ten cache i załadować obraz, na przykład:

```shell
buildah pull docker-archive:container-image.tar
```

Komponent ma ustawione `artifacts: {}`, więc plik nie jest publikowany jako
artefakt joba.

## Zmienne

| Zmienna | Pochodzenie | Opis |
|---|---|---|
| `BUILDAH_CONFIG_FILE_PATH` | input `buildah-config-file-path` | Ścieżka do konfiguracji obrazu. |
| `BUILDAH_STORAGE_ROOT` | input `buildah-storage-root` | Katalog root storage Buildah. |
| `BUILDAH_STORAGE_RUNROOT` | input `buildah-storage-nonroot` | Katalog runroot Buildah. |
| `RELEASE_CANDIDATE_VERSION` | pipeline lub `0.0.1` | Wersja używana w lokalnym tagu obrazu. |
| `DOCS_MD_FILE_PATH` | komponent | Ścieżka do dokumentacji komponentu. |
| `GITLAB_CI_COMPONENTS_PATH` | komponent | Ścieżka repozytorium komponentów używana przez skrypty bootstrap. |
| `GITLAB_CI_COMPONENTS_VERSION` | komponent | Tag, gałąź lub SHA użytej wersji komponentu. |

## Wymagania

Obraz joba musi zawierać co najmniej `buildah`, `yq`, `bash`, `curl` oraz
podstawowe narzędzia systemowe używane przez skrypt. Runner musi pozwalać na
uruchomienie Buildah ze sterownikiem storage `vfs`.
