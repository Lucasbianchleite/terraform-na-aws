mock_provider "aws" {
  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }
}

variables {
  accept_minecraft_eula = true
  player_cidrs          = ["203.0.113.14/32", "198.51.100.8/32"]
  ami_id                = "ami-0123456789abcdef0"
}

run "default_plan" {
  command = plan

  assert {
    condition     = length(aws_vpc_security_group_ingress_rule.player) == 2 && alltrue([for rule in aws_vpc_security_group_ingress_rule.player : rule.from_port == 25565 && rule.to_port == 25565])
    error_message = "Deve haver uma regra de Minecraft para cada CIDR."
  }

  assert {
    condition     = length(aws_s3_bucket.backups) == 0 && aws_instance.minecraft.metadata_options[0].http_tokens == "required" && aws_instance.minecraft.root_block_device[0].encrypted
    error_message = "O padrão usa IMDSv2 e EBS criptografado e não cria o bucket opcional."
  }
}

run "backup_plan" {
  command = plan

  variables {
    enable_backups = true
  }

  assert {
    condition     = aws_s3_bucket_public_access_block.backups[0].block_public_policy && aws_s3_bucket_public_access_block.backups[0].restrict_public_buckets && !aws_s3_bucket.backups[0].force_destroy
    error_message = "O backup precisa ficar privado, e a destruição não pode apagar seus objetos."
  }
}

run "reject_eula_not_accepted" {
  command = plan

  variables {
    accept_minecraft_eula = false
  }

  expect_failures = [var.accept_minecraft_eula]
}

run "reject_open_firewall" {
  command = plan

  variables {
    player_cidrs = ["0.0.0.0/0"]
  }

  expect_failures = [var.player_cidrs]
}

run "reject_host_in_network" {
  command = plan

  variables {
    player_cidrs = ["203.0.113.10/24"]
  }

  expect_failures = [var.player_cidrs]
}

run "persistent_world" {
  command = plan

  variables {
    player_cidrs   = ["203.0.113.0/24"]
    world_size_gib = 40
  }

  assert {
    condition = (
      aws_ebs_volume.world.encrypted && aws_ebs_volume.world.size == 40 &&
      aws_volume_attachment.world.stop_instance_before_detaching &&
      !aws_volume_attachment.world.force_detach
    )
    error_message = "O disco de dados deve ser independente, criptografado e desanexado com a EC2 parada."
  }
}

run "reject_heap_above_instance_capacity" {
  command = plan

  variables {
    java_heap_mib = 4096
  }

  expect_failures = [aws_instance.minecraft]
}
