package image_builder

# METADATA
# title: Sprawdzenie atrybutu extra_commands jest listą stringów
deny contains msg if {
  some i
  not is_string(input.extra_commands[i])
  msg := sprintf("Wartość pod indeksem %d w 'extra_commands' nie jest stringiem: %v", [i, input.extra_commands[i]])
}