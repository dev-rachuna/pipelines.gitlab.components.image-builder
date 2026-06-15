# Komponent: tester

Komponent GitLab CI/CD uruchamia testy funkcjonalne wewnątrz wskazanego obrazu
kontenera. Testowany obraz jest używany jako `image` joba, a właściwe testy są
wykonywane przez plik `container_test.sh` znajdujący się w katalogu głównym
projektu.

Job kończy się błędem, jeżeli skrypt testowy zwróci kod wyjścia różny od zera.

## Użycie

```yaml
include:
  - component: $CI_SERVER_FQDN/dev.rachuna/pipelines/gitlab/components/bootstrap/_before_script@1.0.0
  - component: $CI_SERVER_FQDN/dev.rachuna/pipelines/gitlab/components/bootstrap/_after_script@1.0.0
  - component: $CI_SERVER_FQDN/dev.rachuna/pipelines/gitlab/components/image-builder/tester@1.0.0
    inputs:
      job-image: $CI_REGISTRY_IMAGE:$CI_COMMIT_TAG
```

Komponent korzysta z ukrytych jobów `.before_script` i `.after_script`, dlatego
muszą być dostępne w konfiguracji pipeline. W pipeline produkcyjnym należy
wskazywać opublikowany tag SemVer komponentów.

Domyślnie tworzony jest job `image-tester` w etapie `tests`.

## Działanie

GitLab Runner uruchamia job bezpośrednio w obrazie wskazanym przez input
`job-image`. Komponent wykonuje kolejno:

1. Skrypt bootstrap z ukrytego joba `.before_script`.
2. Polecenia przekazane przez `job-before-script`.
3. Testy obrazu:

   ```shell
   bash container_test.sh
   ```

4. Skrypt bootstrap z ukrytego joba `.after_script`.
5. Polecenia przekazane przez `job-after-script`.

Komponent nie buduje, nie pobiera i nie publikuje obrazu. Obraz wskazany przez
`job-image` musi być dostępny dla GitLab Runnera przed rozpoczęciem joba.

## Inputy

| Input | Typ | Wartość domyślna | Opis |
|---|---|---|---|
| `job-name` | `string` | `image-tester` | Nazwa joba uruchamiającego testy obrazu. |
| `job-stage` | `string` | `tests` | Etap pipeline, w którym zostanie uruchomiony job. |
| `job-image` | `string` | `$CI_REGISTRY_IMAGE:$CI_COMMIT_TAG` | Obraz kontenera używany jako środowisko testów. |
| `job-rules` | `array` | `[{ when: on_success }]` | Reguły określające warunki dodania joba do pipeline. |
| `job-needs` | `array` | `[]` | Lista zależności przekazywana do pola `needs`. |
| `job-resource-group` | `string` | `${CI_PIPELINE_ID}-${CI_JOB_NAME}` | Grupa zasobów ograniczająca równoległe wykonywanie joba. |
| `job-before-script` | `string` | `:` | Dodatkowy skrypt wykonywany przed `container_test.sh`. |
| `job-after-script` | `string` | `:` | Dodatkowy skrypt wykonywany po zakończeniu testów. |

Dozwolone wartości `job-stage` to: `.pre`, `prepare`, `dependency`,
`validate`, `build`, `deployment`, `tests`, `publish` i `.post`.

## Skrypt testowy

Projekt korzystający z komponentu musi zawierać plik `container_test.sh` w
katalogu głównym repozytorium. Plik nie musi mieć ustawionego bitu wykonywania,
ponieważ komponent uruchamia go jawnie przez `bash`.

Przykład:

```bash
#!/usr/bin/env bash
set -euo pipefail

command -v curl
curl --version

test -f /etc/ssl/certs/ca-certificates.crt
test "$(id -u)" -ne 0
```

Skrypt powinien sprawdzać elementy charakterystyczne dla obrazu, na przykład:

- dostępność i wersje wymaganych programów,
- obecność plików konfiguracyjnych i certyfikatów,
- wartości zmiennych środowiskowych,
- uprawnienia i domyślnego użytkownika,
- możliwość uruchomienia głównego procesu obrazu.

## Testowanie obrazu z pipeline

Domyślna wartość `job-image` używa `CI_COMMIT_TAG`. W pipeline uruchamianym dla
gałęzi zmienna ta jest pusta, dlatego należy podać tag utworzony i opublikowany
przez wcześniejsze joby, na przykład:

```yaml
include:
  - component: $CI_SERVER_FQDN/dev.rachuna/pipelines/gitlab/components/image-builder/tester@1.0.0
    inputs:
      job-image: $CI_REGISTRY_IMAGE:$RELEASE_CANDIDATE_VERSION
      job-needs:
        - image-publisher
```

Wskazanie `job-needs` porządkuje wykonanie pipeline, ale GitLab Runner nadal
musi mieć uprawnienia do pobrania obrazu z rejestru. Jeżeli obraz znajduje się
w prywatnym projekcie, należy odpowiednio skonfigurować dostęp do Container
Registry.

## Reguły uruchamiania

Domyślnie job jest dodawany do pipeline z `when: on_success`. Testowanie można
ograniczyć na przykład do tagów:

```yaml
include:
  - component: $CI_SERVER_FQDN/dev.rachuna/pipelines/gitlab/components/image-builder/tester@1.0.0
    inputs:
      job-rules:
        - if: '$CI_COMMIT_TAG'
        - when: never
```

## Zmienne

| Zmienna | Pochodzenie | Opis |
|---|---|---|
| `CI_REGISTRY_IMAGE` | GitLab CI | Ścieżka obrazu bieżącego projektu w Container Registry. |
| `CI_COMMIT_TAG` | GitLab CI | Tag Git używany w domyślnej nazwie testowanego obrazu. |
| `DOCS_MD_FILE_PATH` | komponent | Ścieżka do dokumentacji komponentu. |
| `GITLAB_CI_COMPONENTS_PATH` | komponent | Ścieżka repozytorium komponentów używana przez skrypty bootstrap. |
| `GITLAB_CI_COMPONENTS_VERSION` | komponent | Tag, gałąź lub SHA użytej wersji komponentu. |

## Wymagania obrazu

Testowany obraz musi zawierać `bash`, ponieważ komponent uruchamia
`bash container_test.sh`. Musi być również zgodny ze skryptami komponentów
bootstrap używanymi w `before_script` i `after_script`.

Entrypoint obrazu nie może uniemożliwiać GitLab Runnerowi wykonania poleceń
joba. W razie potrzeby obraz należy przygotować z entrypointem zgodnym z
mechanizmem GitLab CI.
