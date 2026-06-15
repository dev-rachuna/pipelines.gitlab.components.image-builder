package image_builder

# METADATA
# title: Sprawdzenie atrybutu user, jest słownikiem
deny contains msg if {
  input.user != null
  not is_object(input.user)
  msg := sprintf("Pole 'user' musi być obiektem (dict/map) lub null, a jest: %v", [type_name(input.user)])
}

# METADATA
# title: Sprawdzenie atrybutu user, posiada atrybut name
deny contains msg if {
  is_object(input.user)
  not input.user.name
  msg := "Pole 'user.name' jest wymagane"
}

# METADATA
# title: Sprawdzenie atrybutu user, posiada atrybut shell
deny contains msg if {
  is_object(input.user)
  not input.user.shell
  msg := "Pole 'user.shell' jest wymagane"
}

# METADATA
# title: Sprawdzenie atrybutu user, posiada atrybut home
deny contains msg if {
  is_object(input.user)
  not input.user.home
  msg := "Pole 'user.home' jest wymagane"
}
