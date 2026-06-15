# Komponent: validator

Komponent GitLab CI/CD waliduje plik konfiguracji obrazu używany przez
komponent `builder`. Walidacja jest wykonywana przez Conftest z politykami Rego
utrzymywanymi w repozytorium komponentu `image-builder`.

Job kończy się błędem, jeżeli konfiguracja narusza co najmniej jedną politykę.
Nie buduje ani nie publikuje obrazu kontenera.

## Użycie

```yaml
include:
  - component: $CI_SERVER_FQDN/dev.rachuna/pipelines/gitlab/components/bootstrap/_before_script@1.0.0
  - component: $CI_SERVER_FQDN/dev.rachuna/pipelines/gitlab/components/bootstrap/_after_script@1.0.0
  - component: $CI_SERVER_FQDN/dev.rachuna/pipelines/gitlab/components/image-builder/validator@1.0.0
    inputs:
      buildah-config-file-path: config.yml
```

Komponent korzysta z ukrytych jobów `.before_script` i `.after_script`, dlatego
muszą być dostępne w konfiguracji pipeline. W pipeline produkcyjnym należy
wskazywać opublikowany tag SemVer komponentów.

Domyślnie tworzony jest job `image-validator` w etapie `validate`.

## Działanie

Job wykonuje kolejno:

1. Klonuje wersję repozytorium `image-builder` odpowiadającą użytej wersji
   komponentu.
2. Kopiuje polityki z `test/rego/image-builder` do katalogu roboczego.
3. Uruchamia walidację poleceniem odpowiadającym:

   ```shell
   conftest test "$BUILDAH_CONFIG_FILE_PATH" \
     --policy image-builder \
     --namespace image_builder
   ```

4. Zwraca błędy wygenerowane przez reguły `deny` i kończy job niepowodzeniem,
   gdy konfiguracja jest niepoprawna.

## Inputy

| Input | Typ | Wartość domyślna | Opis |
|---|---|---|---|
| `job-name` | `string` | `image-validator` | Nazwa joba walidującego konfigurację. |
| `job-stage` | `string` | `validate` | Etap pipeline, w którym zostanie uruchomiony job. |
| `job-image` | `string` | `registry.gitlab.com/dev.rachuna/artifacts/containers/conftest:1.2.0` | Obraz zawierający Conftest i `glab`. |
| `job-rules` | `array` | `[{ when: on_success }]` | Reguły określające warunki dodania joba do pipeline. |
| `job-needs` | `array` | `[]` | Lista zależności przekazywana do pola `needs`. |
| `job-resource-group` | `string` | `${CI_PIPELINE_ID}-${CI_JOB_NAME}` | Grupa zasobów ograniczająca równoległe wykonywanie joba. |
| `job-before-script` | `string` | `:` | Dodatkowy skrypt wykonywany przed pobraniem polityk i walidacją. |
| `job-after-script` | `string` | `:` | Dodatkowy skrypt wykonywany po zakończeniu walidacji. |
| `buildah-config-file-path` | `string` | `config.yml` | Ścieżka do pliku YAML przekazywanego do Conftest. |

Dozwolone wartości `job-stage` to: `.pre`, `prepare`, `dependency`,
`validate`, `build`, `deployment`, `tests`, `publish` i `.post`.

## Sprawdzane reguły

Polityki Rego sprawdzają obecnie:

| Pole | Walidacja |
|---|---|
| `base_image` | Pole jest wymagane, zawiera tag po `:` i tag nie jest pusty. |
| `labels` | Wartość jest mapą, zawiera `maintainer` i `image_source`, a `image_source` rozpoczyna się od `http://` lub `https://`. |
| `env` | Wartość, jeżeli została podana, jest mapą. |
| `before_build_commands` | Każda pozycja listy jest stringiem. |
| `packages` | Każda pozycja listy jest stringiem. |
| `extra_commands` | Każda pozycja listy jest stringiem. |
| `custom_repos` | Każda pozycja zawiera pola `name` i `repo_entry`. |
| `copy` | Każda pozycja zawiera pola `source` i `destination`. |
| `user` | Wartość jest mapą lub `null`; mapa zawiera `name`, `shell` i `home`. |
| `entrypoint` | Wartość jest stringiem lub `null`. |
| `cmd` | Wartość jest stringiem lub `null`. |

Walidator opisuje aktualny kontrakt polityk Rego. Może być bardziej
restrykcyjny niż sam skrypt budujący, dlatego plik zaakceptowany przez parser
YAML nie musi przejść walidacji Conftest.

## Przykładowa konfiguracja

```yaml
base_image: debian:12-slim

labels:
  maintainer: platform@example.com
  image_source: https://gitlab.example.com/group/project

packages:
  - curl
  - ca-certificates

env:
  APP_ENV: production

copy:
  - source: ./bin/app
    destination: /usr/local/bin/app

user:
  name: app
  shell: /bin/bash
  home: /home/app

entrypoint: /usr/local/bin/app
cmd: --help
```

## Reguły uruchamiania

Domyślnie job jest dodawany do pipeline z `when: on_success`. Walidację można
ograniczyć do zmian plików konfiguracyjnych:

```yaml
include:
  - component: $CI_SERVER_FQDN/dev.rachuna/pipelines/gitlab/components/image-builder/validator@1.0.0
    inputs:
      job-rules:
        - changes:
            - config.yml
        - when: never
```

## Zmienne

| Zmienna | Pochodzenie | Opis |
|---|---|---|
| `BUILDAH_CONFIG_FILE_PATH` | input `buildah-config-file-path` | Ścieżka do walidowanej konfiguracji. |
| `DOCS_MD_FILE_PATH` | komponent | Ścieżka do dokumentacji komponentu. |
| `GITLAB_CI_COMPONENTS_PATH` | komponent | Repozytorium, z którego pobierane są polityki Rego. |
| `GITLAB_CI_COMPONENTS_VERSION` | komponent | Ref repozytorium odpowiadający użytej wersji komponentu. |

## Wymagania

Obraz joba musi zawierać narzędzia `conftest` i `glab`. Klonowanie repozytorium
z politykami wymaga dostępu do projektu komponentu. Komponent bootstrap
`_before_script` przygotowuje uwierzytelnienie `glab` na podstawie zmiennej
`GITLAB_TOKEN`.
