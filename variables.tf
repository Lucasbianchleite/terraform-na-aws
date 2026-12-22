variable "aws_region" {
  description = "Região onde os recursos serão criados."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Prefixo dos nomes dos recursos. Use um nome distinto por ambiente."
  type        = string
  default     = "minecraft-lab"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,26}[a-z0-9]$", var.project_name))
    error_message = "Use 4 a 28 caracteres, começando com letra minúscula e terminando com letra ou número."
  }
}

variable "player_cidrs" {
  description = "Endereços IPv4 autorizados a jogar, em CIDR. Use /32 para cada IP público."
  type        = set(string)

  validation {
    condition = (
      length(var.player_cidrs) > 0 && length(var.player_cidrs) <= 30 &&
      alltrue([for cidr in var.player_cidrs : try(
        can(cidrnetmask(cidr)) &&
        can(regex("/(2[4-9]|3[0-2])$", cidr)) &&
        split("/", cidr)[0] == cidrhost(cidr, 0),
      false)])
    )
    error_message = "Use de 1 a 30 redes IPv4 de /24 a /32, começando pelo endereço da rede (ex.: 203.0.113.0/24). Para um único IP, use /32."
  }
}

variable "accept_minecraft_eula" {
  description = "Defina true somente após ler e aceitar https://www.minecraft.net/eula."
  type        = bool
  default     = false

  validation {
    condition     = var.accept_minecraft_eula
    error_message = "Leia o EULA do Minecraft e defina accept_minecraft_eula = true para provisionar."
  }
}

variable "instance_type" {
  description = "Capacidade da EC2 x86_64. O valor padrão tem 4 GiB de memória."
  type        = string
  default     = "t3.medium"

  validation {
    condition     = contains(["t3.medium", "t3.large", "t3.xlarge"], var.instance_type)
    error_message = "Escolha t3.medium, t3.large ou t3.xlarge."
  }
}

variable "java_heap_mib" {
  description = "Limite de heap da JVM em MiB. O restante da RAM fica para o sistema e a JVM."
  type        = number
  default     = 2048

  validation {
    condition     = var.java_heap_mib >= 1024 && floor(var.java_heap_mib) == var.java_heap_mib
    error_message = "Use um número inteiro a partir de 1024 MiB."
  }
}

variable "volume_size_gib" {
  description = "Tamanho do volume raiz gp3 do sistema operacional."
  type        = number
  default     = 25

  validation {
    condition     = var.volume_size_gib >= 20 && var.volume_size_gib <= 128 && floor(var.volume_size_gib) == var.volume_size_gib
    error_message = "Use um tamanho inteiro entre 20 e 128 GiB."
  }
}

variable "world_size_gib" {
  description = "Volume gp3 independente para o mundo, configurações e envios pendentes."
  type        = number
  default     = 25

  validation {
    condition     = var.world_size_gib >= 10 && var.world_size_gib <= 512 && floor(var.world_size_gib) == var.world_size_gib
    error_message = "Use um número inteiro entre 10 e 512 GiB para os dados."
  }
}

variable "ami_id" {
  description = "AMI AL2023 x86_64 fixada para reproduzir um deploy. Null consulta a AMI atual no SSM."
  type        = string
  default     = null

  validation {
    condition     = var.ami_id == null ? true : can(regex("^ami-[a-f0-9]{17}$", var.ami_id))
    error_message = "Informe um identificador de AMI válido ou deixe null."
  }
}

variable "enable_backups" {
  description = "Cria um bucket privado e agenda snapshots do mundo em arquivos tar.gz."
  type        = bool
  default     = false
}

variable "backup_retention_days" {
  description = "Dias até expirar um backup no S3."
  type        = number
  default     = 14

  validation {
    condition     = var.backup_retention_days >= 1 && var.backup_retention_days <= 365 && floor(var.backup_retention_days) == var.backup_retention_days
    error_message = "Use um número inteiro entre 1 e 365."
  }
}
