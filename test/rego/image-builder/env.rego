package image_builder

# METADATA
# title: Sprawdzenie atrybutu env jest typu dict/map
deny contains msg if {
  input.env
  not is_object(input.env)
  msg := sprintf("Pole 'env' musi być obiektem (dict/map), a jest: %v", [type_name(input.env)])
}