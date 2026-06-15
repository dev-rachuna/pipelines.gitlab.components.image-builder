package image_builder

# METADATA
# title: Sprawdzenie atrybutu cmd jest typu string
deny contains msg if {
  input.cmd != null
  not is_string(input.cmd)
  msg := sprintf("Pole 'cmd' musi być stringiem lub null, a jest: %v", [type_name(input.cmd)])
}