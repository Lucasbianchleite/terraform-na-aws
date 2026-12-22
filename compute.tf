data "aws_ssm_parameter" "al2023" {
  count = var.ami_id == null ? 1 : 0
  name  = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

locals {
  # A versão e os metadados de download vêm do manifesto oficial da Mojang.
  minecraft = {
    version = "26.4.1"
    url     = "https://piston-data.mojang.com/v1/objects/20079a472e74225dc17f924ae69eb7710b372f58/server.jar"
    sha1    = "20079a472e74225dc17f924ae69eb7710b372f58"
  }

  max_heap_mib = {
    "t3.medium" = 3072
    "t3.large"  = 6144
    "t3.xlarge" = 12288
  }
}

resource "aws_instance" "minecraft" {
  ami                         = var.ami_id == null ? data.aws_ssm_parameter.al2023[0].value : var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.public.id
  associate_public_ip_address = false
  vpc_security_group_ids      = [aws_security_group.minecraft.id]
  iam_instance_profile        = aws_iam_instance_profile.minecraft.name

  # O cloud-init executa na criação. Alterar o bootstrap requer uma nova instância.
  user_data_replace_on_change = true
  user_data = templatefile("${path.module}/scripts/bootstrap.sh.tftpl", {
    aws_region     = var.aws_region
    world_volume   = aws_ebs_volume.world.id
    storage_script = file("${path.module}/scripts/storage.sh")
    java_heap_mib  = var.java_heap_mib
    minecraft      = local.minecraft
    backup_bucket  = var.enable_backups ? aws_s3_bucket.backups[0].id : ""
    backup_script  = file("${path.module}/scripts/backup.sh")
  })

  credit_specification {
    cpu_credits = "standard"
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
    instance_metadata_tags      = "disabled"
  }

  root_block_device {
    encrypted             = true
    volume_size           = var.volume_size_gib
    volume_type           = "gp3"
    delete_on_termination = true
  }

  lifecycle {
    precondition {
      condition     = var.java_heap_mib <= lookup(local.max_heap_mib, var.instance_type, 0)
      error_message = "Reduza java_heap_mib ou aumente a instância para reservar memória para o sistema."
    }
  }

  depends_on = [
    aws_iam_role_policy_attachment.ssm,
    aws_iam_role_policy.backups,
    aws_route_table_association.public,
    aws_vpc_security_group_egress_rule.https,
  ]

  tags = { Name = var.project_name }
}
