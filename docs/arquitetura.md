[🏠 Início](../README.md) / **Arquitetura** · [⚙️ Configuração](configuracao.md) · [📖 Glossário](glossario.md)

# 🏗️ Rede, segurança e servidor

![O jogador chega à EC2 pelo endereço público e pela porta 25565. A instância grava o mundo em EBS e se comunica com o Systems Manager e, opcionalmente, o S3.](assets/arquitetura.svg)

O Terraform trata cada elemento que administra como um **recurso**. No endereço `aws_instance.minecraft`, a primeira parte identifica o tipo de recurso e a segunda é o nome local escolhido no projeto. Quando um recurso precisa do identificador de outro, o Terraform usa essa referência para ordenar a criação.

<a id="caminho-do-jogador"></a>

## 🌐 Caminho do jogador

A **VPC** é a rede virtual isolada deste ambiente na AWS. Dentro dela, uma **sub-rede** reserva uma parte dos endereços para as máquinas. A notação **CIDR** representa uma faixa de endereços. Quanto maior o número após a barra, menor a faixa. O projeto escolhe `10.47.10.0/24` dentro de `10.47.0.0/16`.

Todos os trechos desta seção vêm de [network.tf](../network.tf). Os nomes na primeira coluna correspondem aos blocos do arquivo.

| Recurso | O que faz e como aparece no código | O que depende dele |
| --- | --- | --- |
| `aws_vpc.minecraft` | Define o espaço da rede com `cidr_block           = "10.47.0.0/16"` e ativa a resolução de nomes | A sub-rede, o gateway e o grupo de segurança usam o identificador dessa VPC |
| `aws_subnet.public` | Separa a faixa `cidr_block = "10.47.10.0/24"` para hospedar a EC2 | A instância precisa de `aws_subnet.public.id` para escolher onde ficar |
| `aws_internet_gateway.minecraft` | Liga a VPC à internet com `vpc_id = aws_vpc.minecraft.id` | A rota de saída aponta para esse gateway |
| `aws_route_table.public` | Define o próximo salto da rota geral IPv4 com `gateway_id = aws_internet_gateway.minecraft.id` | Sem a rota para `0.0.0.0/0`, a sub-rede perde o caminho configurado para a internet |
| `aws_route_table_association.public` | Aplica a tabela à sub-rede por `route_table_id = aws_route_table.public.id` | Criar a tabela sozinha não faz a sub-rede usá-la |
| `aws_security_group.minecraft` | Agrupa as regras de tráfego da instância na VPC, com `vpc_id      = aws_vpc.minecraft.id` | A EC2 e as regras abaixo referenciam esse grupo |
| `aws_vpc_security_group_ingress_rule.player` | Cria uma regra de entrada por origem com `for_each = var.player_cidrs` e `cidr_ipv4         = each.value` | Um jogador sem regra correspondente não chega ao serviço na porta TCP 25565 |
| `aws_vpc_security_group_egress_rule.https` | Permite conexões de saída em TCP 443 com `from_port         = 443` e `to_port           = 443` | O instalador, o agente de administração e o envio de backups precisam alcançar serviços HTTPS |
| `aws_eip.minecraft` | Reserva um endereço IPv4 público estável, o Elastic IP, com `domain = "vpc"` | A saída `minecraft_address` usa esse endereço |
| `aws_eip_association.minecraft` | Une a reserva à máquina por `instance_id   = aws_instance.minecraft.id` e `allocation_id = aws_eip.minecraft.id` | A reserva precisa da associação para direcionar conexões à EC2 |

**Por que existe uma rota para toda a internet?** A rota escolhe o destino do tráfego. O Security Group filtra quais conexões podem começar. Aqui a entrada só permite os IPs cadastrados na porta do jogo. O protocolo TCP mantém a conexão entre cliente e servidor. O tráfego de resposta é permitido pelo grupo de segurança para conexões já estabelecidas.

A máquina nasce com `associate_public_ip_address = false`. O Terraform associa o Elastic IP em uma etapa separada. O instalador espera que o serviço de metadados da EC2 (IMDSv2) informe um IPv4 público antes de baixar pacotes. Se a rede ainda não estiver pronta, o systemd repete a preparação após a falha. [Elastic IP na AWS](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/elastic-ip-addresses-eip.html).

<a id="quem-pode-fazer-o-quê"></a>

## 🔐 Quem pode fazer o quê

O **IAM** é o serviço que controla identidades e permissões da AWS. O Terraform usa a identidade do operador. Dentro da máquina, os programas usam uma função IAM, que fornece credenciais temporárias à EC2. O projeto não cria contas para o operador nem para os jogadores.

| Identidade | Responsabilidade |
| --- | --- |
| Operador do Terraform | Criar, consultar e remover os recursos. Precisa de permissão para passar a função IAM à EC2 |
| Administrador do jogo | Abrir sessão pelo Session Manager e executar comandos no sistema. Para restaurar backups, precisa também de acesso de leitura aos objetos |
| EC2 | Registrar o agente no Systems Manager e enviar backups ao prefixo configurado, quando ativo |
| Jogador | Conectar de uma origem liberada e autenticar a conta no Minecraft Java |

<a id="função-e-perfil-da-ec2"></a>

### 🪪 Função e perfil da EC2

O arquivo [iam.tf](../iam.tf) define a relação de confiança e as políticas abaixo. Uma **política** é um conjunto de permissões. O campo `Principal` identifica quem pode assumir a função.

| Recurso | Trecho real | Função no ambiente |
| --- | --- | --- |
| `aws_iam_role.minecraft` | `Principal = { Service = "ec2.amazonaws.com" }` | Autoriza o serviço EC2 a assumir a função. A relação de confiança é necessária para a máquina usar as permissões |
| `aws_iam_role_policy_attachment.ssm` | `role       = aws_iam_role.minecraft.name` | Anexa `AmazonSSMManagedInstanceCore`. O agente depende dessas permissões para se comunicar com o Systems Manager |
| `aws_iam_instance_profile.minecraft` | `role        = aws_iam_role.minecraft.name` | Entrega a função à máquina. A instância referencia o nome desse perfil em `compute.tf` |
| `aws_iam_role_policy.backups` | `Action   = ["s3:PutObject", "s3:AbortMultipartUpload"]` | Quando habilitada, permite enviar objetos e cancelar envios em partes no caminho `world/*`. Sem ela, o envio do script pode falhar por falta de autorização |

O bloco `data "aws_partition" "current" {}` consulta a partição AWS para montar o identificador da política gerenciada. Um bloco `data` consulta informações existentes. O projeto também usa esse mecanismo para localizar a imagem do sistema operacional.

<a id="máquina-disco-e-inicialização"></a>

## 🖥️ Máquina, disco e inicialização

A **EC2** fornece a máquina virtual. Uma **AMI** é a imagem de sistema que serve de base para criar essa máquina. Quando `ami_id` fica em `null`, o Terraform lê o identificador público do Amazon Linux 2023 para x86_64 pelo Systems Manager (SSM).

O trecho em [compute.tf](../compute.tf) define a consulta. Se você fornecer uma AMI, `count` passa a zero e o Terraform usa o identificador informado.

```hcl
data "aws_ssm_parameter" "al2023" {
  count = var.ami_id == null ? 1 : 0
  name  = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}
```

O bloco `aws_instance.minecraft` reúne a imagem, a sub-rede, o grupo de segurança e o perfil IAM. Ele também exige tokens para consultar os metadados da máquina (`http_tokens = "required"`). Sem a instância, nenhum processo executaria o servidor.

O **EBS** é o armazenamento em disco ligado à EC2. O volume raiz guarda o sistema operacional e o instalador. O trecho abaixo pertence à própria instância.

```hcl
  root_block_device {
    encrypted             = true
    volume_size           = var.volume_size_gib
    volume_type           = "gp3"
    delete_on_termination = true
  }
```

Um reinício conserva o disco. A opção `delete_on_termination = true` faz a AWS apagá-lo ao encerrar a instância. Os dados ficam em um segundo volume descrito em [storage.tf](../storage.tf).

| Recurso | Papel |
| --- | --- |
| `aws_ebs_volume.world` | Cria o disco criptografado na mesma zona da sub-rede com `availability_zone = aws_subnet.public.availability_zone`. O disco independe do ID da EC2 |
| `aws_volume_attachment.world` | Anexa o disco à instância. Antes de desconectar o volume, o Terraform solicita a parada da máquina. A remoção forçada está desativada |

O [serviço de montagem](../scripts/storage.sh) localiza o disco NVMe pelo número de série correspondente ao ID do EBS. Recusa dispositivos particionados, ocupados em outro caminho ou com assinatura inesperada. Em um disco sem assinatura e com o primeiro MiB zerado, cria o sistema de arquivos XFS. Em um volume XFS existente, monta e expande o sistema de arquivos. A montagem em `/srv/minecraft` precisa funcionar antes de iniciar o jogo. [Identificação de volumes na AWS](https://docs.aws.amazon.com/ebs/latest/userguide/identify-nvme-ebs-device.html).

O volume acompanha a substituição da EC2 na mesma zona. Trocar de zona ou região requer planejamento de migração. A destruição completa do Terraform exclui também o volume de dados.

<a id="o-que-acontece-no-primeiro-boot"></a>

### ⚡ O que acontece no primeiro boot

O Terraform preenche o [modelo de inicialização](../scripts/bootstrap.sh.tftpl) com a região, a memória do Java, os dados da versão e a configuração de backup. O Linux usa o cloud-init para executar esse script na primeira inicialização.

1. O cloud-init ativa o agente SSM, cria o usuário de sistema `minecraft` e registra os serviços de armazenamento e preparação.
2. O serviço `minecraft-setup` inicia a montagem e aguarda o IP público na instalação. Ele instala o pacote `java-25-amazon-corretto-headless`. Em novos boots da mesma máquina, o marcador `/opt/minecraft/installed` permite reutilizar a instalação e iniciar o servidor após montar o disco.
3. Baixa o arquivo oficial `server.jar`. Antes de instalá-lo, confere o SHA-1 do download com o valor registrado em `compute.tf`. Uma divergência interrompe o processo.
4. Grava o aceite da licença e cria `server.properties` se o arquivo estiver ausente. A configuração do Terraform exige o aceite explícito no plano.
5. Registra `minecraft.service` no **systemd**, que gerencia os serviços Linux. O processo executa como usuário `minecraft`, inicia com o sistema e tenta reiniciar após falhas.
6. Com backup habilitado, instala também o serviço e o agendamento que enviam o arquivo compactado ao S3.

<a id="armazenamento-opcional"></a>

## 🪣 Armazenamento opcional

O **Amazon S3** guarda arquivos como objetos em um contêiner chamado **bucket**. Os quatro recursos em [backups.tf](../backups.tf) dependem de `var.enable_backups`. Com a opção desativada, nenhum deles é criado.

| Recurso | Trecho real | Efeito e dependência |
| --- | --- | --- |
| `aws_s3_bucket.backups` | `force_destroy = false` | Define o destino dos arquivos e impede que o Terraform esvazie um bucket para excluí-lo |
| `aws_s3_bucket_public_access_block.backups` | `restrict_public_buckets = true` | Reforça o bloqueio de acesso público com quatro opções explícitas. Sem o bloco, o projeto deixa de gerenciar essas proteções |
| `aws_s3_bucket_server_side_encryption_configuration.backups` | `sse_algorithm = "AES256"` | Define a criptografia padrão gerenciada pelo S3. Sem o bloco, a configuração fica fora do controle do Terraform |
| `aws_s3_bucket_lifecycle_configuration.backups` | `days = var.backup_retention_days` | Define a expiração em `world/` e cancela uploads incompletos após um dia. Sem essa regra, o projeto perde a limpeza automática |

[⚙️ Consultar os valores padrão](configuracao.md) · [💾 Ver o fluxo de backup](03-backup-e-atualizacao.md) · [🏠 Voltar ao README](../README.md)
