terraform {
  backend "local" {
    path = "../../.runtime/outer/terraform.tfstate"
  }
}