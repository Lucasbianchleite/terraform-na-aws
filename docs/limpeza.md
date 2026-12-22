[🏠 Início](../README.md) / **Limpeza** · [💾 Backup e restauração](03-backup-e-atualizacao.md)

# 🧹 Remover o ambiente

A remoção definitiva exclui a EC2, o volume raiz, o disco independente do mundo (inclusive os backups pendentes) e o endereço público reservado. Para uma pausa temporária, consulte [como parar e voltar a iniciar a máquina](02-operacao.md#parar-e-voltar-a-iniciar-a-máquina).

> [!CAUTION]
> Uma falha ao excluir o bucket pode ocorrer **depois** de a EC2 ter sido removida. Verifique o backup externo antes de iniciar a destruição.

<a id="confirmar-o-ambiente"></a>

## 🔎 Confirmar o ambiente

No computador local, abra a pasta de implantação com o estado original. Consulte a identidade AWS, as saídas e a lista de recursos que o Terraform administra.

```bash
aws sts get-caller-identity
terraform output
terraform state list
```

Compare a conta, a região informada em `ssm_command` e o `instance_id` com a máquina que deseja remover. Se o estado estiver ausente ou vazio e ainda houver recursos na conta, recupere o arquivo correto antes de continuar.

<a id="preservar-o-mundo"></a>

## 💾 Preservar o mundo

- **Com backup ativo**, execute uma última cópia e baixe o arquivo para fora do bucket. Aguarde a confirmação de envio antes de pausar o agendamento.
- **Com backup desativado**, use o [procedimento de exportação manual](03-backup-e-atualizacao.md#exportação-sem-bucket) antes de desligar a máquina.

Na EC2, confira `sudo ls -lh /srv/minecraft/pending/`. Um pacote nessa pasta ainda pode não ter chegado ao S3. Resolva o envio antes de remover a infraestrutura.

Confirme que o arquivo contém o mundo e as configurações. Se o mundo for importante, conclua um [teste de restauração](03-backup-e-atualizacao.md#restauração) antes de apagar a origem.

<a id="esvaziar-o-bucket-opcional"></a>

## 🪣 Esvaziar o bucket opcional

Se o ambiente não tem bucket, siga para o [plano de remoção](#plano-de-remoção).

Depois do último backup, **na EC2**, pare o timer e confira se o serviço de cópia ainda está executando.

```bash
sudo systemctl stop minecraft-backup.timer
sudo systemctl is-active minecraft-backup.service
```

Espere o serviço ficar `inactive`. Esse resultado pode produzir código de saída diferente de zero. Se aparecer `failed`, confira o último envio e a cópia baixada antes de seguir.

**No computador local**, obtenha o nome do bucket pelo estado. Liste todo o conteúdo e simule a remoção só do prefixo `world/`.

```bash
BUCKET=$(terraform output -raw backup_bucket) &&
  test -n "$BUCKET" &&
  aws s3 ls "s3://$BUCKET/" --recursive &&
  aws s3 rm "s3://$BUCKET/world/" --recursive --dryrun
```

Revise todos os caminhos da simulação. Se houver objetos fora de `world/`, identifique a origem e preserve os arquivos necessários. O projeto impede a exclusão forçada de buckets com conteúdo.

Depois de conferir as cópias externas e autorizar a exclusão dos arquivos listados, execute o bloco abaixo. A segunda linha de comando verifica se restaram objetos no bucket.

```bash
aws s3 rm "s3://${BUCKET:?}/world/" --recursive &&
  aws s3 ls "s3://$BUCKET/" --recursive
```

A listagem final deve estar vazia. Em caso de `AccessDenied`, confirme que o perfil do operador tem acesso de listagem e exclusão. A função da EC2 só recebe permissões de envio para esse prefixo.

<a id="plano-de-remoção"></a>

## 📋 Plano de remoção

Gere um plano de destruição e abra o plano salvo para uma última conferência.

```bash
terraform plan -destroy -out=destroy.tfplan
terraform show destroy.tfplan
```

Confirme que a lista contém apenas o ambiente escolhido. Se o plano disser que não há ações e ainda existir uma EC2, confira novamente a conta e o arquivo de estado.

Ao executar o plano salvo, o Terraform inicia a exclusão sem nova confirmação.

```bash
terraform apply destroy.tfplan
```

Aguarde a conclusão. Se o processo falhar, preserve o estado, resolva a causa e gere outro plano de remoção. Um plano antigo pode já estar desatualizado.

<a id="conferência-final"></a>

## ✅ Conferência final

Liste novamente os recursos sob controle do Terraform.

```bash
terraform state list
```

Após uma remoção completa, a lista deve estar vazia. Confira também no console da AWS a região e os identificadores anotados.

| Serviço | Resultado esperado |
| --- | --- |
| EC2 e EBS | Instância encerrada e ambos os volumes removidos. Confira o ID de `world_volume_id` anotado antes da destruição |
| Elastic IP | Endereço do projeto liberado |
| VPC | Rede e recursos associados removidos |
| IAM | Função e perfil de instância do laboratório removidos |
| S3 opcional | Bucket do projeto removido, com as cópias que você decidiu guardar em outro local |

Se a lista do Terraform estiver vazia e algum recurso ainda existir, investigue a conta, a região e o estado usado antes de remover qualquer recurso manualmente.

[🏠 Voltar ao README](../README.md) · [📖 Consultar o glossário](glossario.md)
