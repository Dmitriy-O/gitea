packer {
  required_version = "= 1.16.3"

  required_plugins {
    amazon = {
      version = "= 1.8.4"
      source  = "github.com/hashicorp/amazon"
    }
  }
}
