build {
  name = "gitea-golden-ami"

  sources = [
    "source.amazon-ebs.gitea"
  ]

  provisioner "file" {
    source      = "${path.root}/../ansible"
    destination = "/tmp"
  }

  provisioner "file" {
    source      = "${path.root}/../gitea/custom"
    destination = "/tmp"
  }

  # The base image has neither Ansible nor a supported controller Python.
  provisioner "shell" {
    inline = [
      "set -eu",
      "cloud-init status --wait",
      "sudo dnf install -y python3.12 python3.12-pip",
      "sudo python3.12 -m venv /opt/gitea-ansible",
      "sudo /opt/gitea-ansible/bin/pip install --no-cache-dir -r /tmp/ansible/requirements.txt",
      "sudo /opt/gitea-ansible/bin/ansible-playbook -i localhost, -c local /tmp/ansible/image.yml -e 'gitea_version=${var.gitea_version} gitea_sha256=${var.gitea_sha256} git_sha=${substr(var.git_sha, 0, 7)} git_uid=${var.git_uid} git_gid=${var.git_gid}'"
    ]
  }

  provisioner "shell" {
    inline = [
      "set -eu",
      "echo 'Removing Ansible build workspace'",
      "sudo rm -rf -- /tmp/ansible",
      "sudo test ! -e /tmp/ansible",
      "sudo sync"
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
