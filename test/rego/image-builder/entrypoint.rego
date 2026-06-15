package image_builder

# METADATA
# title: Sprawdzenie atrybutu cmd jest typu entrypoint
deny contains msg if {
  input.entrypoint != null
  not is_string(input.entrypoint)
  msg := sprintf("Pole 'entrypoint' musi być stringiem lub null, a jest: %v", [type_name(input.entrypoint)])
}