# 03 · Backup, atualização e limpeza

[Início](../README.md) · [← Operação](02-operacao.md)

## Backup opcional em S3

Defina `enable_backups = true` no primeiro deploy para criar o bucket privado. O timer executa diariamente às **05:00 UTC**, com atraso aleatório de até cinco minutos. O serviço para o Minecraft para gravar o mundo no disco, compacta o mundo e as configurações, volta a iniciar o jogo e só então envia o arquivo ao S3. Combine a janela com os jogadores. A retenção padrão é 14 dias.

Na EC2, por SSM, execute um backup manual e confira o resultado.

```bash
sudo systemctl start minecraft-backup.service
sudo journalctl -u minecraft-backup.service -n 50 --no-pager
sudo systemctl list-timers minecraft-backup.timer
```

No terminal local, usando um perfil AWS com permissão de listar e ler o bucket:

```bash
BUCKET=$(terraform output -raw backup_bucket)
aws s3 ls "s3://$BUCKET/world/"
mkdir -p backups-locais
aws s3 sync "s3://$BUCKET/world/" ./backups-locais/
```

Abra o arquivo baixado com `tar -tzf` e confira `./world/level.dat`. A EC2 tem permissão apenas para gravar backups. O operador usa suas permissões para baixar, restaurar e remover arquivos.

Se os backups estiverem desativados, você pode parar o jogo por SSM e criar manualmente um arquivo com `sudo tar -czf /var/tmp/minecraft-mundo.tar.gz -C /srv/minecraft .`. Reinicie o serviço em seguida e transfira o arquivo para armazenamento de sua confiança antes de substituir ou destruir a EC2.

## Restaurar o mundo

Teste a restauração antes de depender do arquivo. Use a mesma versão do Minecraft com a qual o mundo foi salvo. Para restaurar em uma versão mais recente, primeiro faça uma cópia do mundo e teste a atualização em separado.

No terminal local, gere uma URL temporária para **um backup escolhido**. A URL dá acesso ao arquivo enquanto estiver válida, portanto mantenha-a dentro da sua sessão.

```bash
BUCKET=$(terraform output -raw backup_bucket)
REGION=us-east-1 # ajuste para a região do laboratório
aws s3 ls "s3://$BUCKET/world/"
aws s3 presign "s3://$BUCKET/world/NOME-DO-BACKUP.tar.gz" --expires-in 900 --region "$REGION"
```

Na sessão SSM, faça o download e confira a estrutura **antes** de parar o jogo. Use apenas um arquivo gerado pelo seu laboratório.

```bash
ARCHIVE=$(mktemp /var/tmp/minecraft-restore.XXXXXXXX)
read -rsp 'URL temporária do backup: ' BACKUP_URL
printf '\n'
curl -fSL --proto '=https' "$BACKUP_URL" -o "$ARCHIVE"
unset BACKUP_URL
tar -tzf "$ARCHIVE" ./world/level.dat
```

Prossiga somente se o download e a leitura do arquivo concluírem com sucesso. Se o timer estiver ativo, pare-o durante a manutenção e aguarde o fim de qualquer backup em andamento. Na sequência, a restauração usa o mesmo lock do backup, prepara os dados antes de parar a instância do jogo e guarda a pasta substituída.

```bash
sudo systemctl stop minecraft-backup.timer   # somente com backup habilitado
sudo flock -w 120 /run/lock/minecraft-world.lock bash -s -- "$ARCHIVE" <<'RESTORE'
set -euo pipefail
stage=$(mktemp -d /srv/.minecraft-restore.XXXXXXXX)
archive=$1
previous="/srv/minecraft.before-restore.$(date -u +%Y%m%dT%H%M%SZ)"
tar --extract --gzip --file "$archive" --directory "$stage" --no-same-owner
test -s "$stage/world/level.dat"
test -s "$stage/eula.txt"
test -s "$stage/server.properties"
chown -R minecraft:minecraft "$stage"
chmod 0750 "$stage"
systemctl stop minecraft
mv /srv/minecraft "$previous"
if ! mv "$stage" /srv/minecraft; then
  mv "$previous" /srv/minecraft
  systemctl start minecraft
  exit 1
fi
systemctl start minecraft
echo "Mundo anterior preservado em $previous"
RESTORE
```

Confira o journal e conecte pelo cliente para validar o mundo. Depois, reative o timer com `sudo systemctl start minecraft-backup.timer` se ele estava ativo. Se o jogo falhar após a troca, pare o serviço e mova a pasta `minecraft.before-restore.*` de volta para `/srv/minecraft`, preservando a pasta restaurada para diagnóstico.

## Atualizar as versões

1. Faça backup e confira o arquivo baixado fora da EC2.
2. Encontre a versão estável no [manifesto oficial da Mojang](https://piston-meta.mojang.com/mc/game/version_manifest_v2.json) ou rode o comando abaixo com Python 3.
3. Atualize `locals.minecraft` em [compute.tf](../compute.tf) com a versão, o URL e o hash fornecidos no mesmo manifesto. Confira também `javaVersion.majorVersion`. Se ele mudar, atualize o pacote, o caminho de Java no bootstrap e a documentação.
4. Se atualizar Terraform ou o provedor AWS, revise as notas da versão, ajuste as restrições e execute `terraform init -upgrade`. Inclua o lock file atualizado no Git.
5. Valide o plano, implante e restaure a cópia do mundo. Mudanças de `user_data` ou da AMI substituem a EC2. Para controlar quando atualizar a AMI, fixe a AMI AL2023 x86_64 da sua região em `ami_id`.

```bash
python3 scripts/minecraft-version.py
python3 scripts/minecraft-version.py 26.4.1
```

Não volte a abrir no servidor antigo um mundo que já foi carregado e salvo por uma versão nova. Use o arquivo exportado antes da atualização para retornar à versão anterior.

## Remover o laboratório

Exporte o mundo e guarde o arquivo fora da AWS se quiser preservá-lo. Se habilitou o bucket, ele precisa ser esvaziado antes que o Terraform possa excluí-lo. Depois de verificar sua cópia, veja quais objetos seriam apagados e limpe o bucket quando estiver pronto.

```bash
# Execute este bloco somente se o laboratório criou um bucket de backup.
BUCKET=$(terraform output -raw backup_bucket)
test -n "$BUCKET" && aws s3 rm "s3://$BUCKET/world/" --recursive --dryrun
test -n "$BUCKET" && aws s3 rm "s3://$BUCKET/world/" --recursive
```

```bash
terraform plan -destroy -out=destroy.tfplan
terraform show destroy.tfplan
terraform apply destroy.tfplan
```

Confira na região escolhida se o Elastic IP foi liberado. Guarde o estado Terraform enquanto houver recursos: ele registra quais recursos pertencem ao laboratório. O estado local, os planos e o `terraform.tfvars` ficam fora do Git.
