package image_builder

# METADATA
# title: Sprawdzenie atrybut copy zawiera listę słowników z atrybutem source
deny contains msg if {
  some i
  repo := input.copy[i]
  not repo.source
  msg := sprintf("Copy %d nie ma pola 'source'", [i])
}

# METADATA
# title: Sprawdzenie atrybut copy zawiera listę słowników z atrybutem destination
deny contains msg if {
  some i
  repo := input.copy[i]
  not repo.destination
  msg := sprintf("Copy %d nie ma pola 'destination'", [i])
}
