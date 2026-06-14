package image_builder

import data.image_builder

test_base_image if {
  deny_msgs := image_builder.deny with input as {"base_image": "ubuntu:"}
  deny_msgs[_] == "Base image 'ubuntu:' musi mieć niepusty tag po ':'"
}

test_base_image if {
  deny_msgs := image_builder.deny with input as {"base_image": "ubuntu"}
  deny_msgs[_] == "Base image 'ubuntu' musi mieć tag (np. ubuntu:noble)"
}

test_labels if {
  deny_msgs := image_builder.deny with input as { "labels": ["maintainer", "version"] }
  deny_msgs[_] == "Pole 'labels' musi być obiektem (dict/map), a jest: array"
}

test_labels if {
  deny_msgs := image_builder.deny with input as { "labels": {} }
  deny_msgs[_] == "Pole 'labels.maintainer' jest wymagane"
}

test_labels if {
  deny_msgs := image_builder.deny with input as { "labels": {} }
  deny_msgs[_] == "Pole 'labels.image_source' jest wymagane"
}

test_labels if {
  deny_msgs := image_builder.deny with input as { "labels": {"image_buildertainer": "I AM", "image_source": "ABC" }}
  deny_msgs[_] == "Pole 'labels.image_source' musi być poprawnym URL: ABC"
}

test_env if {
  deny_msgs := image_builder.deny with input as { "env": ["image_buildertainer", "version"] }
  deny_msgs[_] == "Pole 'env' musi być obiektem (dict/map), a jest: array"
}

test_before_build_commands if {
  deny_msgs := image_builder.deny with input as { "before_build_commands": [ 123 ] }
  deny_msgs[_] == "Wartość pod indeksem 0 w 'before_build_commands' nie jest stringiem: 123"
}

test_packages if {
  deny_msgs := image_builder.deny with input as { "packages": [ 123 ] }
  deny_msgs[_] == "Wartość pod indeksem 0 w 'packages' nie jest stringiem: 123"
}

test_custom_repos if {
  deny_msgs := image_builder.deny with input as {
    "custom_repos": [
      {
        "key_url": "https://apt.releases.hashicorp.com/gpg",
        "key_path": "/usr/share/keyrings/hashicorp-archive-keyring.gpg",
        "repo_entry": "deb [arch=amd64 signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg trusted=yes] https://apt.releases.hashicorp.com noble image_builder"
      }
    ]
  }
  deny_msgs[_] == "Repo 0 nie ma pola 'name'"
}

test_custom_repos if {
  deny_msgs := image_builder.deny with input as {
    "custom_repos": [
      {
        "name": "hashicorp",
        "key_url": "https://apt.releases.hashicorp.com/gpg",
        "key_path": "/usr/share/keyrings/hashicorp-archive-keyring.gpg",
      }
    ]
  }
  deny_msgs[_] == "Repo 0 nie ma pola 'repo_entry'"
}

test_extra_commands if {
  deny_msgs := image_builder.deny with input as { "extra_commands": [ 123 ] }
  deny_msgs[_] == "Wartość pod indeksem 0 w 'extra_commands' nie jest stringiem: 123"
}

test_custom_repos if {
  deny_msgs := image_builder.deny with input as {
    "copy": [
      {
        "destination": "/opt/scripts/",
      }
    ]
  }
  deny_msgs[_] == "Copy 0 nie ma pola 'source'"
}

test_custom_repos if {
  deny_msgs := image_builder.deny with input as {
    "copy": [
      {
        "source": "scripts/",
      }
    ]
  }
  deny_msgs[_] == "Copy 0 nie ma pola 'destination'"
}


test_user if {
    msgs := image_builder.deny with input as {"user": "janek"}
    msgs[_] == "Pole 'user' musi być obiektem (dict/map) lub null, a jest: string"
}

test_user if {
    msgs := image_builder.deny with input as {"user": {"shell": "/bin/bash", "home": "/home/test", "chown": "root:root"}}
    msgs[_] == "Pole 'user.name' jest wymagane"
}

test_user if {
    msgs := image_builder.deny with input as {"user": {"name": "jan", "home": "/home/test", "chown": "root:root"}}
    msgs[_] == "Pole 'user.shell' jest wymagane"
}

test_user if {
    msgs := image_builder.deny with input as {"user": {"name": "jan", "shell": "/bin/bash", "chown": "root:root"}}
    msgs[_] == "Pole 'user.home' jest wymagane"
}

test_entrypoint if {
  deny_msgs := image_builder.deny with input as {"entrypoint": 123}
  deny_msgs[_] == "Pole 'entrypoint' musi być stringiem lub null, a jest: number"
}

test_cmd if {
  deny_msgs := image_builder.deny with input as {"cmd": 123}
  deny_msgs[_] == "Pole 'cmd' musi być stringiem lub null, a jest: number"
}