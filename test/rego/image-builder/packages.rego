package image_builder

# METADATA
# title: Sprawdzenie atrybutu labels, czy pole image_source jest url
deny contains msg if {
  some i
  not is_string(input.packages[i])
  msg := sprintf("Wartość pod indeksem %d w 'packages' nie jest stringiem: %v", [i, input.packages[i]])
}