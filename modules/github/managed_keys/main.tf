locals {
  github_keys = {
    backup = {
      key = "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAICXbp0wnxYoNsyGJaR8y2ssyfnwdmXYUa2INRdwALgYwAAAAEXNzaDpiYWNrdXAtZ2l0aHVi superpim@nolte"
    },

    key = {
      key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJCjVUgpqCxTJEXYRZ4aeswNlGZkB/wVKMQ9aNEvyMpj superpim@nolte"
    }
  }
}

resource "github_user_ssh_key" "managed" {
  for_each = local.github_keys
  title    = each.key
  # Split comment from key
  key = join(" ", slice(split(" ", each.value.key), 0, 2))
}
