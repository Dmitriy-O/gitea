build {
  name = "gitea-golden-ami"

  sources = [
    "source.amazon-ebs.gitea"
  ]

  provisioner "file" {
    source      = "${path.root}/files/gitea.service"
    destination = "/tmp/gitea.service"
  }

  provisioner "file" {
    content = templatefile(
      "${path.root}/../gitea/custom/templates/custom/extra_links_footer.tmpl",
      {
        gitea_version = var.gitea_version
        git_sha       = substr(var.git_sha, 0, 7)
      }
    )

    destination = "/tmp/extra_links_footer.tmpl"
  }

  provisioner "shell" {
    execute_command = "chmod +x {{ .Path }} && sudo -n env {{ .Vars }} {{ .Path }}"

    environment_vars = [
      "GITEA_VERSION=${var.gitea_version}",
      "GITEA_SHA256=${var.gitea_sha256}",
      "GIT_UID=${var.git_uid}",
      "GIT_GID=${var.git_gid}"
    ]

    scripts = [
      "${path.root}/scripts/01-install-dependencies.sh",
      "${path.root}/scripts/02-create-user.sh",
      "${path.root}/scripts/03-install-gitea.sh",
      "${path.root}/scripts/04-configure-systemd.sh"
    ]
  }

  provisioner "shell" {
    inline = [
      "set -eu",

      "sudo install -d -o root -g git -m 0750 /var/lib/gitea/custom/templates/custom",

      "sudo install -o root -g git -m 0640 /tmp/extra_links_footer.tmpl /var/lib/gitea/custom/templates/custom/extra_links_footer.tmpl",

      "sudo -u git test -r /var/lib/gitea/custom/templates/custom/extra_links_footer.tmpl",

      "sudo grep -Fq '${var.gitea_version}' /var/lib/gitea/custom/templates/custom/extra_links_footer.tmpl",

      "sudo grep -Fq '${substr(var.git_sha, 0, 7)}' /var/lib/gitea/custom/templates/custom/extra_links_footer.tmpl",

      "rm -f /tmp/extra_links_footer.tmpl"
    ]
  }

  provisioner "shell" {
    execute_command = "chmod +x {{ .Path }} && sudo -n env {{ .Vars }} {{ .Path }}"

    environment_vars = [
      "GITEA_VERSION=${var.gitea_version}",
      "GITEA_SHA256=${var.gitea_sha256}",
      "GIT_UID=${var.git_uid}",
      "GIT_GID=${var.git_gid}"
    ]

    scripts = [
      "${path.root}/scripts/05-verify.sh",
      "${path.root}/scripts/06-cleanup.sh"
    ]
  }

  post-processor "manifest" {
    output     = "${path.root}/manifest.json"
    strip_path = true

    custom_data = {
      gitea_version = var.gitea_version
      git_sha       = var.git_sha
      project       = var.project_name
    }
  }
}
