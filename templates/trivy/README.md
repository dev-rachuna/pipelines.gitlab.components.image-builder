# Komponent: trivy

Komponent GitLab CI/CD skanuje wskazany obraz kontenera za pomocą Trivy.
Generuje raporty przeznaczone do analizy ręcznej, integracji z GitLab oraz
dalszego przetwarzania przez narzędzia bezpieczeństwa.

Job kończy się błędem, jeżeli Trivy wykryje co najmniej jedną podatność o
poziomie `CRITICAL`. Podatności `HIGH` są raportowane, ale nie zatrzymują
pipeline.

## Użycie

```yaml
include:
  - component: $CI_SERVER_FQDN/dev.rachuna/pipelines/gitlab/components/bootstrap/_before_script@1.0.0
  - component: $CI_SERVER_FQDN/dev.rachuna/pipelines/gitlab/components/bootstrap/_after_script@1.0.0
  - component: $CI_SERVER_FQDN/dev.rachuna/pipelines/gitlab/components/image-builder/trivy@1.0.0
    inputs:
      trivy-image-to-scan: $CI_REGISTRY_IMAGE:$RELEASE_CANDIDATE_VERSION
```

Komponent korzysta z ukrytych jobów `.before_script` i `.after_script`, dlatego
muszą być dostępne w konfiguracji pipeline. W pipeline produkcyjnym należy
wskazywać opublikowany tag SemVer komponentów.

Domyślnie tworzony jest job `trivy` w etapie `tests`.

## Działanie

Job wykonuje kolejno:

1. Loguje Trivy do GitLab Container Registry za pomocą standardowych zmiennych
   `CI_REGISTRY_USER` i `CI_REGISTRY_PASSWORD`.
2. Skanuje obraz wskazany przez `trivy-image-to-scan`.
3. Generuje raporty JSON, HTML, SARIF, CycloneDX, JUnit i GitLab Container
   Scanning.
4. Raportuje podatności `HIGH` bez przerywania pipeline.
5. Ponownie sprawdza podatności `CRITICAL` i kończy job błędem, jeżeli zostały
   wykryte.
6. Publikuje raporty również po niepowodzeniu skanowania.

Komponent skanuje obraz dostępny w rejestrze. Nie korzysta z archiwum
`container-image.tar` tworzonego przez komponent `builder`.

## Inputy

| Input | Typ | Wartość domyślna | Opis |
|---|---|---|---|
| `job-name` | `string` | `trivy` | Nazwa joba skanującego obraz. |
| `job-stage` | `string` | `tests` | Etap pipeline, w którym zostanie uruchomiony job. |
| `job-image` | `string` | `registry.gitlab.com/dev.rachuna/artifacts/containers/trivy:0.0.1` | Obraz joba zawierający Trivy i szablony raportów. |
| `job-rules` | `array` | `[{ when: on_success }]` | Reguły określające warunki dodania joba do pipeline. |
| `job-needs` | `array` | `[]` | Lista zależności przekazywana do pola `needs`. |
| `job-resource-group` | `string` | `${CI_PIPELINE_ID}-${CI_JOB_NAME}` | Grupa zasobów ograniczająca równoległe wykonywanie joba. |
| `job-before-script` | `string` | `:` | Dodatkowy skrypt wykonywany przed skanowaniem. |
| `job-after-script` | `string` | `:` | Dodatkowy skrypt wykonywany po zakończeniu skanowania. |
| `trivy-image-to-scan` | `string` | `$CI_REGISTRY_IMAGE:$CI_COMMIT_TAG` | Pełna nazwa skanowanego obrazu wraz z tagiem. |

Dozwolone wartości `job-stage` to: `.pre`, `prepare`, `dependency`,
`validate`, `build`, `deployment`, `tests`, `publish` i `.post`.

## Raporty

Job publikuje następujące pliki jako artefakty:

| Plik | Format | Zastosowanie |
|---|---|---|
| `trivy-report.json` | JSON | Pełny wynik skanowania do automatycznego przetwarzania. |
| `trivy-report.html` | HTML | Raport przeznaczony do ręcznej analizy. |
| `trivy-report.sarif` | SARIF | Integracja z zewnętrznymi analizatorami bezpieczeństwa. |
| `trivy-sbom.cdx.json` | CycloneDX JSON | SBOM obrazu do celów compliance i dalszych analiz. |
| `trivy-junit.xml` | JUnit XML | Raport testowy wyświetlany przez GitLab. |
| `gl-container-scanning-report.json` | GitLab JSON | Raport przekazywany do funkcji Container Scanning GitLab. |

`trivy-junit.xml` jest zadeklarowany jako raport JUnit, a
`gl-container-scanning-report.json` jako raport `container_scanning`. Artefakty
mają ustawione `when: always`, dlatego GitLab próbuje je opublikować także po
wykryciu podatności krytycznych.

## Próg bezpieczeństwa

Raporty są generowane z `--exit-code 0`, aby pojedynczy format raportu nie
przerywał joba. O wyniku joba decydują dwa końcowe skany:

```shell
trivy image --exit-code 0 --severity HIGH "$IMAGE_TO_SCAN"
trivy image --exit-code 1 --severity CRITICAL "$IMAGE_TO_SCAN"
```

W efekcie:

- podatności `HIGH` są widoczne w logu i raportach, ale job pozostaje zielony,
- podatności `CRITICAL` powodują niepowodzenie joba,
- niższe poziomy nie wpływają na wynik bramki bezpieczeństwa.

## Skanowanie obrazu z pipeline

Domyślna wartość używa `CI_COMMIT_TAG`. W pipeline uruchamianym dla gałęzi ta
zmienna jest pusta, dlatego zwykle należy jawnie przekazać wersję obrazu
opublikowaną przez komponent `publisher`:

```yaml
include:
  - component: $CI_SERVER_FQDN/dev.rachuna/pipelines/gitlab/components/image-builder/trivy@1.0.0
    inputs:
      trivy-image-to-scan: $CI_REGISTRY_IMAGE:$RELEASE_CANDIDATE_VERSION
      job-needs:
        - image-publisher
```

Wskazanie `job-needs` zapewnia, że skanowanie rozpocznie się po opublikowaniu
obrazu. Nazwa zależności musi odpowiadać wartości `job-name` komponentu
`publisher`.

## Cache

Baza danych i pozostałe dane cache Trivy są przechowywane w katalogu
`.trivycache/`. GitLab zachowuje ten katalog między pipeline, co ogranicza
liczbę ponownych pobrań danych podatności.

## Zmienne

| Zmienna | Pochodzenie | Opis |
|---|---|---|
| `IMAGE_TO_SCAN` | input `trivy-image-to-scan` | Pełna nazwa obrazu przekazywana do Trivy. |
| `TRIVY_CACHE_DIR` | komponent | Katalog `.trivycache/` używany przez wszystkie skany. |
| `CI_REGISTRY` | GitLab CI | Adres GitLab Container Registry. |
| `CI_REGISTRY_USER` | GitLab CI | Użytkownik używany podczas logowania Trivy. |
| `CI_REGISTRY_PASSWORD` | GitLab CI | Hasło używane podczas logowania Trivy. |
| `DOCS_MD_FILE_PATH` | komponent | Ścieżka do dokumentacji komponentu. |
| `GITLAB_CI_COMPONENTS_PATH` | komponent | Ścieżka repozytorium komponentów używana przez skrypty bootstrap. |
| `GITLAB_CI_COMPONENTS_VERSION` | komponent | Tag, gałąź lub SHA użytej wersji komponentu. |

## Wymagania

Obraz joba musi zawierać program `trivy` oraz szablony:

- `/opt/trivy/templates/html.tpl`,
- `/opt/trivy/templates/junit.tpl`,
- `/opt/trivy/templates/gitlab.tpl`.

Poświadczenia GitLab CI muszą pozwalać na pobranie skanowanego obrazu z
Container Registry. Dostęp do internetu lub wewnętrznego mirroru jest wymagany
przy aktualizowaniu bazy podatności Trivy.
