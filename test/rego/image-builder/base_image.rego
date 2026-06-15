package image_builder

# METADATA
# title: Sprawdzenie atrybutu base_image
deny contains msg if {
  not input.base_image
  msg := "Pole 'base_image' jest wymagane"
}

# METADATA
# title: Sprawdzenie atrybutu base_image czy jest formacie <name>:<tag>
deny contains msg if {
  input.base_image
  not contains(input.base_image, ":")
  msg := sprintf("Base image '%v' musi mieć tag (np. ubuntu:noble)", [input.base_image])
}

# METADATA
# title: Sprawdzenie atrybutu base_image nie ma pustego taga
deny contains msg if {
  input.base_image
  contains(input.base_image, ":")
  endswith(input.base_image, ":")
  msg := sprintf("Base image '%v' musi mieć niepusty tag po ':'", [input.base_image])
}