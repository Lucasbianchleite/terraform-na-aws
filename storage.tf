# O disco segue a zona da sub-rede, sem depender do ciclo de vida da EC2.
resource "aws_ebs_volume" "world" {
  availability_zone = aws_subnet.public.availability_zone
  encrypted         = true
  type              = "gp3"
  size              = var.world_size_gib

  tags = { Name = "${var.project_name}-world" }
}

resource "aws_volume_attachment" "world" {
  device_name                    = "/dev/sdf"
  instance_id                    = aws_instance.minecraft.id
  volume_id                      = aws_ebs_volume.world.id
  stop_instance_before_detaching = true
  force_detach                   = false
}
