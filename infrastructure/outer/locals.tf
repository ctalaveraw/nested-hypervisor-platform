locals {
  image = jsondecode(file("${path.module}/image.json"))

  image_path = abspath(
    "${path.module}/../../.runtime/images/${local.image.release}/${local.image.filename}"
  )
}
