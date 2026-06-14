package image_builder

# METADATA
# title: Sprawdzenie atrybutu before_build_commands jest listą stringów
deny contains msg if {
  some i
  not is_string(input.before_build_commands[i])
  msg := sprintf("Wartość pod indeksem %d w 'before_build_commands' nie jest stringiem: %v", [i, input.before_build_commands[i]])
}