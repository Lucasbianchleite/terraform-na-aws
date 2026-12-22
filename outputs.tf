output "world_volume_id" {
  description = "Volume EBS que contém os dados persistentes do servidor."
  value       = aws_ebs_volume.world.id
}

output "minecraft_address" {
  description = "Endereço a inserir no multiplayer do Minecraft Java."
  value       = "${aws_eip.minecraft.public_ip}:25565"
}

output "instance_id" {
  description = "ID da EC2 para a sessão administrativa."
  value       = aws_instance.minecraft.id
}

output "ssm_command" {
  description = "Comando para abrir uma sessão administrativa com o perfil AWS ativo."
  value       = "aws ssm start-session --region ${var.aws_region} --target ${aws_instance.minecraft.id}"
}

output "backup_bucket" {
  description = "Nome do bucket quando enable_backups está ativo."
  value       = var.enable_backups ? aws_s3_bucket.backups[0].id : null
}
