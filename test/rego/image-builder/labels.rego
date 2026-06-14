package image_builder

# METADATA
# title: Sprawdzenie atrybutu labels jest słownikiem/mapą
deny contains msg if {
  input.labels
  not is_object(input.labels)
  msg := sprintf("Pole 'labels' musi być obiektem (dict/map), a jest: %v", [type_name(input.labels)])
}

# METADATA
# title: Sprawdzenie atrybutu labels, czy zawiera pole maintainer
deny contains msg if {
  not input.labels.maintainer
  msg := "Pole 'labels.maintainer' jest wymagane"
}

# METADATA
# title: Sprawdzenie atrybutu labels, czy zawiera pole image_source
deny contains msg if {
  not input.labels.image_source
  msg := "Pole 'labels.image_source' jest wymagane"
}

# METADATA
# title: Sprawdzenie atrybutu labels, czy pole image_source jest url
deny contains msg if {
  input.labels.image_source
  not startswith(input.labels.image_source, "http://")
  not startswith(input.labels.image_source, "https://")
  msg := sprintf("Pole 'labels.image_source' musi być poprawnym URL: %v", [input.labels.image_source])
}