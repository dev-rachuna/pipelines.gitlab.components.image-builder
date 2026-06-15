# <img src=".gitlab/container.png" alt="Container" height="30"/> Image Builder CI/CD Components

::include{file=.gitlab/badges.md}

Zestaw komponentów GitLab CI/CD do walidowania konfiguracji, budowania,
publikowania, testowania i skanowania obrazów kontenerów.

## Komponenty

| Komponent | Zastosowanie | Domyślny job |
|---|---|---|
| [`validator`](templates/validator/README.md) | Walidacja `config.yml` za pomocą Conftest i polityk Rego | `image-validator` |
| [`builder`](templates/builder/README.md) | Budowanie obrazu za pomocą Buildah i eksport do `container-image.tar` | `image-builder` |
| [`publisher`](templates/publisher/README.md) | Import archiwum i publikacja obrazu w GitLab Container Registry | `image-publisher` |
| [`tester`](templates/tester/README.md) | Testy funkcjonalne obrazu przez repozytoryjny `container_test.sh` | `image-tester` |
| [`trivy`](templates/trivy/README.md) | Skanowanie podatności, generowanie SBOM i raportów bezpieczeństwa | `trivy` |

Wszystkie komponenty są wersjonowane wspólnie. Dla stabilnych pipeline należy
używać pełnego taga SemVer, na przykład `1.0.0`.

## Szybki start

Komponenty korzystają z ukrytych jobów `.before_script` i `.after_script`
dostarczanych przez repozytorium `bootstrap`. Przykładowy kompletny pipeline:

```yaml
stages:
  - validate
  - build
  - publish
  - tests

include:
  - component: $CI_SERVER_FQDN/dev.rachuna/pipelines/gitlab/components/bootstrap/_before_script@1.0.0
  - component: $CI_SERVER_FQDN/dev.rachuna/pipelines/gitlab/components/bootstrap/_after_script@1.0.0

  - component: $CI_SERVER_FQDN/dev.rachuna/pipelines/gitlab/components/image-builder/validator@1.0.0
    inputs:
      buildah-config-file-path: config.yml

  - component: $CI_SERVER_FQDN/dev.rachuna/pipelines/gitlab/components/image-builder/builder@1.0.0
    inputs:
      buildah-config-file-path: config.yml
      job-needs:
        - image-validator

  - component: $CI_SERVER_FQDN/dev.rachuna/pipelines/gitlab/components/image-builder/publisher@1.0.0
    inputs:
      job-needs:
        - image-builder

  - component: $CI_SERVER_FQDN/dev.rachuna/pipelines/gitlab/components/image-builder/tester@1.0.0
    inputs:
      job-image: $CI_REGISTRY_IMAGE:$RELEASE_CANDIDATE_VERSION
      job-needs:
        - image-publisher

  - component: $CI_SERVER_FQDN/dev.rachuna/pipelines/gitlab/components/image-builder/trivy@1.0.0
    inputs:
      trivy-image-to-scan: $CI_REGISTRY_IMAGE:$RELEASE_CANDIDATE_VERSION
      job-needs:
        - image-publisher
```

Pipeline wymaga plików `config.yml` i `container_test.sh` w projekcie. Tester
można pominąć, jeżeli projekt nie dostarcza własnych testów funkcjonalnych.

> [!warning]
> Komponent `validator` klonuje polityki Rego przez `glab` i wymaga zmiennej
> `GITLAB_TOKEN` przygotowanej dla komponentu bootstrap `_before_script`.
> Joby `publisher` i `trivy` wymagają dostępu do GitLab Container Registry.

## Przepływ obrazu

```text
config.yml
    │
    ▼
validator ──► builder ── cache: container-image.tar ──► publisher
                                                        │
                                                        ▼
                                             GitLab Container Registry
                                                        │
                                          ┌─────────────┴─────────────┐
                                          ▼                           ▼
                                       tester                       trivy
```

1. `validator` sprawdza konfigurację za pomocą polityk Rego.
2. `builder` tworzy obraz i zapisuje go jako `container-image.tar` w cache o
   kluczu `image-builder`.
3. `publisher` pobiera archiwum z cache i publikuje obraz jako
   `$CI_REGISTRY_IMAGE:$RELEASE_CANDIDATE_VERSION`.
4. `tester` uruchamia `container_test.sh` bezpośrednio w opublikowanym obrazie.
5. `trivy` skanuje obraz z rejestru, publikuje raporty i blokuje pipeline dla
   podatności `CRITICAL`.

Jeżeli `RELEASE_CANDIDATE_VERSION` nie jest ustawiona, komponenty `builder` i
`publisher` używają wartości `0.0.1`. Zalecane jest ustawienie wersji przez
osobny job wersjonujący i przekazanie tej samej wartości do wszystkich jobów.

## Konfiguracja obrazu

Minimalny plik `config.yml`:

```yaml
base_image: debian:12-slim

labels:
  maintainer: platform@example.com
  image_source: https://gitlab.example.com/group/project
```

Przykład rozszerzony:

```yaml
base_image: debian:12-slim

labels:
  maintainer: platform@example.com
  image_source: https://gitlab.example.com/group/project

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

set_user: app
entrypoint: /usr/local/bin/app
cmd: --help
```

Szczegółowy format konfiguracji znajduje się w dokumentacji komponentów
[`validator`](templates/validator/README.md) i
[`builder`](templates/builder/README.md).

## Wspólne inputy

Każdy komponent udostępnia następujące inputy:

| Input | Zastosowanie |
|---|---|
| `job-name` | Nazwa tworzonego joba GitLab CI |
| `job-stage` | Etap pipeline, w którym zostanie uruchomiony job |
| `job-image` | Obraz kontenera używany przez job |
| `job-rules` | Reguły określające warunki dodania joba do pipeline |
| `job-needs` | Lista jobów wymaganych przed uruchomieniem komponentu |
| `job-resource-group` | Grupa zasobów ograniczająca równoległe wykonanie |
| `job-before-script` | Dodatkowy skrypt wykonywany przed główną logiką joba |
| `job-after-script` | Dodatkowy skrypt wykonywany po głównej logice joba |

Inputy specyficzne dla komponentów:

| Komponent | Input | Zastosowanie |
|---|---|---|
| `validator` | `buildah-config-file-path` | Ścieżka do walidowanego pliku YAML |
| `builder` | `buildah-config-file-path` | Ścieżka do konfiguracji budowanego obrazu |
| `builder` | `buildah-storage-root` | Katalog root storage Buildah |
| `builder` | `buildah-storage-nonroot` | Katalog runroot Buildah |
| `trivy` | `trivy-image-to-scan` | Pełna nazwa obrazu skanowanego przez Trivy |

Szczegółowe typy i wartości domyślne są opisane w dokumentacji każdego
komponentu.

## Wymagane zmienne

| Zmienna | Używana przez | Opis |
|---|---|---|
| `GITLAB_TOKEN` | `validator`, bootstrap | Token używany przez `glab` do pobrania polityk Rego |
| `RELEASE_CANDIDATE_VERSION` | `builder`, `publisher`, przykłady testów | Tag budowanego i publikowanego obrazu |
| `CI_REGISTRY` | `publisher`, `trivy` | Adres GitLab Container Registry |
| `CI_REGISTRY_IMAGE` | `builder`, `publisher`, `tester`, `trivy` | Ścieżka obrazu bieżącego projektu |
| `CI_REGISTRY_USER` | `publisher`, `trivy` | Użytkownik rejestru kontenerów |
| `CI_REGISTRY_PASSWORD` | `publisher`, `trivy` | Hasło lub token rejestru kontenerów |

Zmienne `CI_REGISTRY*` są standardowo dostarczane przez GitLab, gdy Container
Registry jest włączony dla projektu. Poświadczenia muszą mieć prawo do pobrania
i, dla komponentu `publisher`, publikowania obrazu.

## Artefakty i cache

| Komponent | Wynik |
|---|---|
| `builder` | Zapisuje `container-image.tar` w cache `image-builder` z polityką `push` |
| `publisher` | Pobiera `container-image.tar` z cache z polityką `pull` |
| `trivy` | Publikuje raporty JSON, HTML, SARIF, CycloneDX, JUnit i Container Scanning |

Komponent `trivy` przechowuje bazę i dane robocze w cache `.trivycache/`.

## Struktura repozytorium

```text
.
├── templates/
│   ├── builder/
│   │   ├── README.md
│   │   ├── script.sh.yml
│   │   └── template.yml
│   ├── publisher/
│   ├── tester/
│   ├── trivy/
│   └── validator/
├── test/
│   └── rego/
│       └── image-builder/
├── .gitlab/
└── README.md
```

---

::include{file=.gitlab/footer.md}
