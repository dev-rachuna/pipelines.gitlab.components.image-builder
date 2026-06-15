package image_builder

# METADATA
# title: Sprawdzenie atrybut custom_repos zawiera listę słowników z atrybutem name
deny contains msg if {
  some i
  repo := input.custom_repos[i]
  not repo.name
  msg := sprintf("Repo %d nie ma pola 'name'", [i])
}

# METADATA
# title: Sprawdzenie atrybut custom_repos zawiera listę słowników z atrybutem repo_entry
deny contains msg if {
  some i
  repo := input.custom_repos[i]
  not repo.repo_entry
  msg := sprintf("Repo %d nie ma pola 'repo_entry'", [i])
}
