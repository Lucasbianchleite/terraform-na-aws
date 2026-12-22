data "aws_partition" "current" {}

resource "aws_iam_role" "minecraft" {
  name_prefix = "${var.project_name}-ec2-"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.minecraft.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "minecraft" {
  name_prefix = "${var.project_name}-ec2-"
  role        = aws_iam_role.minecraft.name
}

resource "aws_iam_role_policy" "backups" {
  count = var.enable_backups ? 1 : 0
  name  = "write-world-backups"
  role  = aws_iam_role.minecraft.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["s3:PutObject", "s3:AbortMultipartUpload"]
      Resource = "${aws_s3_bucket.backups[0].arn}/world/*"
    }]
  })
}
