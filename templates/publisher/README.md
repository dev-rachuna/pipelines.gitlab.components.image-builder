# Komponent: publisher

Komponent GitLab CI/CD pobiera archiwum obrazu utworzone przez job
`builder`, importuje je do lokalnego storage Buildah i publikuje obraz w GitLab
Container Registry.

Obraz jest publikowany jako:

```text
$CI_REGISTRY_IMAGE:$RELEASE_CANDIDATE_VERSION
```

## Użycie

```yaml
include:
  - component: $CI_SERVER_FQDN/dev.rachuna/pipelines/gitlab/components/bootstrap/_before_script@1.0.0
  - component: $CI_SERVER_FQDN/dev.rachuna/pipelines/gitlab/components/bootstrap/_after_script@1.0.0
  - component: $CI_SERVER_FQDN/dev.rachuna/pipelines/gitlab/components/image-builder/builder@1.0.0
    inputs:
      job-name: image-builder
  - component: $CI_SERVER_FQDN/dev.rachuna/pipelines/gitlab/components/image-builder/publisher@1.0.0
    inputs:
      job-needs:
        - image-builder
```

Komponent korzysta z ukrytych jobów `.before_script` i `.after_script`, dlatego
muszą być dostępne w konfiguracji pipeline. W pipeline produkcyjnym należy
wskazywać opublikowany tag SemVer komponentów.

Domyślnie tworzony jest job `image-publisher` w etapie `publish`.

## Działanie

Job wykonuje kolejno:

1. Pobiera z cache plik `container-image.tar` zapisany przez job `builder`.
2. Ustala nazwę obrazu na podstawie `CI_REGISTRY_IMAGE` i
   `RELEASE_CANDIDATE_VERSION`.
3. Importuje archiwum poleceniem:

   ```shell
   buildah pull docker-archive:container-image.tar
   ```

4. Loguje się do GitLab Container Registry za pomocą zmiennych GitLab CI.
5. Publikuje obraz poleceniem odpowiadającym:

   ```shell
   buildah push "$FULL_IMAGE_NAME" "docker://$FULL_IMAGE_NAME"
   ```

Jeżeli `RELEASE_CANDIDATE_VERSION` nie jest ustawiona, komponent używa wersji
`0.0.1`. Wartość musi być taka sama w jobach `builder` i `publisher`, ponieważ tag
obrazu zapisany w archiwum jest używany jako źródło podczas publikowania.

## Inputy

| Input | Typ | Wartość domyślna | Opis |
|---|---|---|---|
| `job-name` | `string` | `image-publisher` | Nazwa joba publikującego obraz. |
| `job-stage` | `string` | `publish` | Etap pipeline, w którym zostanie uruchomiony job. |
| `job-image` | `string` | `registry.gitlab.com/dev.rachuna/artifacts/containers/buildah:1.2.0` | Obraz joba zawierający Buildah. |
| `job-rules` | `array` | `[{ when: on_success }]` | Reguły określające warunki dodania joba do pipeline. |
| `job-needs` | `array` | `[]` | Lista zależności przekazywana do pola `needs`. |
| `job-resource-group` | `string` | `${CI_PIPELINE_ID}-${CI_JOB_NAME}` | Grupa zasobów ograniczająca równoległe wykonywanie joba. |
| `job-before-script` | `string` | `:` | Dodatkowy skrypt wykonywany przed importem i publikacją obrazu. |
| `job-after-script` | `string` | `:` | Dodatkowy skrypt wykonywany po zakończeniu publikacji. |

Dozwolone wartości `job-stage` to: `.pre`, `prepare`, `dependency`,
`validate`, `build`, `deployment`, `tests`, `publish` i `.post`.

## Zależność od komponentu builder

Komponent oczekuje pliku `container-image.tar` w cache o kluczu
`image-builder`. Taki cache jest zapisywany przez job `builder`.

Zalecane jest wskazanie joba budującego przez `job-needs`, aby job publikujący
nie rozpoczął się przed zakończeniem budowania:

```yaml
inputs:
  job-needs:
    - image-builder
```

Jeżeli zmieniono input `job-name` w jobie `builder`, tę samą nazwę należy
umieścić na liście `job-needs`  w jobie `publisher`.

Cache ma politykę `pull`. Komponent nie publikuje ani nie modyfikuje archiwum
`container-image.tar`.

## Reguły publikowania

Domyślnie job jest dodawany do pipeline z `when: on_success`. Publikowanie
można ograniczyć na przykład do domyślnej gałęzi i tagów:

```yaml
include:
  - component: $CI_SERVER_FQDN/dev.rachuna/pipelines/gitlab/components/image-builder/publisher@1.0.0
    inputs:
      job-rules:
        - if: '$CI_COMMIT_TAG'
        - if: '$CI_COMMIT_BRANCH == $CI_DEFAULT_BRANCH'
        - when: never
```

## Zmienne

| Zmienna | Pochodzenie | Opis |
|---|---|---|
| `RELEASE_CANDIDATE_VERSION` | pipeline lub `0.0.1` | Tag publikowanego obrazu. |
| `FULL_IMAGE_NAME` | komponent | Pełna nazwa `$CI_REGISTRY_IMAGE:$RELEASE_CANDIDATE_VERSION`. |
| `CI_REGISTRY_IMAGE` | GitLab CI | Ścieżka obrazu bieżącego projektu w rejestrze. |
| `CI_REGISTRY` | GitLab CI | Adres GitLab Container Registry. |
| `CI_REGISTRY_USER` | GitLab CI | Użytkownik używany przez `buildah login`. |
| `CI_REGISTRY_PASSWORD` | GitLab CI | Hasło używane przez `buildah login`. |
| `DOCS_MD_FILE_PATH` | komponent | Ścieżka do dokumentacji komponentu. |
| `GITLAB_CI_COMPONENTS_PATH` | komponent | Ścieżka repozytorium komponentów używana przez skrypty bootstrap. |
| `GITLAB_CI_COMPONENTS_VERSION` | komponent | Tag, gałąź lub SHA użytej wersji komponentu. |

## Uprawnienia

Job wymaga dostępu do GitLab Container Registry. Standardowe zmienne
`CI_REGISTRY_USER` i `CI_REGISTRY_PASSWORD` są dostępne, gdy rejestr kontenerów
jest włączony dla projektu. Użyte poświadczenia muszą mieć prawo do publikacji
obrazu pod ścieżką `CI_REGISTRY_IMAGE`.

Obraz joba musi zawierać narzędzie `buildah`. Runner musi pozwalać na jego
uruchomienie i odczyt pliku `container-image.tar` pobranego z cache.
