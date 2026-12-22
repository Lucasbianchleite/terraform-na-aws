[🏠 Início](../README.md) / **Backup e atualização** · [🛠️ Operação](02-operacao.md) · [🧹 Limpeza](limpeza.md)

# 💾 Preservar e restaurar o mundo

[💾 Backup automático](#backup-automático) · [📤 Exportação sem bucket](#exportação-sem-bucket) · [♻️ Restauração](#restauração) · [⬆️ Atualização](#atualização)

O diretório `/srv/minecraft/server` fica no volume de dados independente da EC2. A pasta `/srv/minecraft/pending` pertence ao mesmo volume e fica fora do diretório compactado. Antes de substituir a máquina, guarde uma cópia **fora da instância** e confira se ela contém o mundo. O estado do Terraform guarda os identificadores da infraestrutura, não os arquivos do jogo.

<a id="migração-do-layout-antigo"></a>

## 📦 Migração do layout antigo

> [!WARNING]
> A primeira aplicação desta versão em uma instalação antiga pode substituir a EC2 e apagar os arquivos da raiz. O Terraform cria um disco de dados vazio e não transfere o mundo antigo automaticamente.

1. Antes de aplicar, bloqueie novas entradas durante a manutenção e salve uma cópia externa da máquina antiga. Se já houver backup, confira o download. Para a [exportação manual](#exportação-sem-bucket), na máquina antiga use `-C /srv/minecraft .` no comando de compactação. Na nova, use `-C /srv/minecraft/server .`.
2. Confira o arquivo baixado e mantenha-o fora da infraestrutura. Para a restauração abaixo, tenha uma cópia em um bucket privado acessível ao operador. Se a máquina antiga já usa o bucket do projeto, mantenha os backups habilitados durante a migração.
3. Revise o plano, aplique e aguarde a montagem do novo EBS e o início do jogo. Mantenha o acesso restrito ao operador até concluir a [restauração](#restauração).
4. Confira o mundo pelo cliente e o ID de `world_volume_id`. Em substituições futuras, se esse volume for preservado, o serviço monta os dados existentes automaticamente.

<a id="backup-automático"></a>

## 💾 Backup automático

![O script obtém acesso exclusivo, pausa o jogo se estiver ativo, verifica o mundo, compacta os dados, volta a iniciar o jogo e envia o arquivo ao S3.](assets/backup.svg)

Defina `enable_backups = true` antes da primeira implantação para criar um bucket privado no Amazon S3 e instalar o agendamento. Ao ativar essa opção em uma máquina existente, o texto de inicialização muda e o Terraform substitui a instância. Faça primeiro uma [exportação manual](#exportação-sem-bucket).

O [instalador](../scripts/bootstrap.sh.tftpl) configura o timer, o agendador do Linux. O horário é **05:00 UTC**, com atraso aleatório de até cinco minutos. Com `Persistent=true`, uma execução perdida pode acontecer assim que o timer voltar a ficar ativo. Combine a janela com os jogadores.

O [script de backup](../scripts/backup.sh) usa um bloqueio exclusivo em `/run/lock/minecraft-world.lock` para evitar operações simultâneas. Se o serviço estava ativo, o script o para, confere o encerramento e exige um arquivo `world/level.dat` com conteúdo. Ele compacta `/srv/minecraft/server`, exceto `logs`, `libraries` e `versions`.

O script volta a iniciar o serviço antes de enviar o arquivo ao caminho `world/` do bucket. Se o jogo já estava parado, continua parado. Se a compactação falhar após o script parar o jogo, a rotina de saída tenta iniciá-lo novamente. Um pacote completo só é removido após o envio confirmado. Se o envio falhar, a próxima execução tenta reenviá-lo antes de parar o jogo ou criar outro pacote. Se o S3 continuar indisponível, o serviço falha e preserva a fila. Arquivos parciais da compactação são descartados.

Antes da pausa, o script compara o espaço disponível com o tamanho aparente dos dados mais 512 MiB de margem. Essa estimativa pode ser conservadora. Se faltar espaço, o serviço cancela a cópia antes de interromper o servidor. Para verificar a fila e o volume na EC2, consulte:

```bash
sudo ls -lh /srv/minecraft/pending/
df -h /srv/minecraft
```

Depois de corrigir a causa, inicie uma execução manual. Uma fila vazia e a mensagem de envio no registro indicam que os pacotes foram entregues. Se o bucket mudar, os pendentes serão enviados para o novo destino configurado.

<a id="executar-e-confirmar"></a>

### ✅ Executar e confirmar

**Na EC2**, consulte a próxima execução e, se puder interromper o jogo, solicite uma cópia agora.

```bash
sudo systemctl list-timers minecraft-backup.timer
sudo systemctl start minecraft-backup.service
```

O timer deve listar o próximo disparo. O segundo comando espera o fim do serviço. Se a unidade não existir, confira se o backup estava habilitado quando a máquina foi criada. Para localizar o arquivo enviado ou a causa de uma falha, consulte o registro.

```bash
sudo journalctl -u minecraft-backup.service -n 50 --no-pager
```

Procure `Backup gravado em s3://` e guarde o nome do arquivo. Se o registro apontar falta de espaço, confira o volume de `/srv/minecraft`. Para `AccessDenied`, confira a função da EC2 e o prefixo de destino. Um serviço do tipo `oneshot` pode aparecer como inativo após terminar com sucesso.

**No computador local**, use um perfil autorizado a listar e baixar os objetos. Obtenha o bucket pelo Terraform e liste o conteúdo do prefixo de backups.

```bash
BUCKET=$(terraform output -raw backup_bucket) &&
  aws s3 ls "s3://$BUCKET/world/"
```

Se não aparecer o arquivo esperado, confira o registro de envio e a conta ativa. Para guardar uma cópia específica, substitua o nome abaixo pelo objeto escolhido na listagem. O comando baixa o arquivo e lista os dados essenciais no pacote.

```bash
ARQUIVO='NOME-EXATO-DO-BACKUP.tar.gz'
mkdir -p backups-locais &&
  aws s3 cp "s3://$BUCKET/world/$ARQUIVO" "backups-locais/$ARQUIVO" &&
  tar -tzf "backups-locais/$ARQUIVO" ./world/level.dat ./server.properties ./eula.txt
```

Os três caminhos devem aparecer. Um arquivo legível ainda precisa de um teste de restauração para confirmar que o jogo carrega o mundo correto. A [regra de expiração](../backups.tf) usa 14 dias por padrão, com o prazo configurável em `backup_retention_days`. [Como o S3 trata a expiração](https://docs.aws.amazon.com/AmazonS3/latest/userguide/lifecycle-expire-general-considerations.html).

<a id="exportação-sem-bucket"></a>

## 📤 Exportação sem bucket

Este procedimento manual usa o encaminhamento de portas do Session Manager e Python 3 na EC2. O operador precisa de permissão para abrir uma sessão com o documento `AWS-StartPortForwardingSession`. Ele permite acessar pelo computador local uma porta que só escuta dentro da máquina. [Encaminhamento pelo Session Manager](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-sessions-start.html).

**Na EC2**, com o jogo em execução, avise os jogadores. Crie uma pasta temporária, pare o serviço e gere o pacote. O último comando solicita o início do serviço mesmo se a compactação falhar.

```bash
PASTA=$(mktemp -d /var/tmp/export-mundo.XXXXXXXX) &&
  sudo systemctl stop minecraft &&
  sudo tar --exclude=./logs --exclude=./libraries --exclude=./versions \
    -czf - -C /srv/minecraft/server . > "$PASTA/mundo.tar.gz"
sudo systemctl start minecraft
```

Se houver erro, confira se o serviço voltou a funcionar e corrija a causa antes de prosseguir. Para conferir o conteúdo e oferecer apenas essa pasta no endereço local da EC2, rode os comandos abaixo na mesma sessão.

```bash
tar -tzf "$PASTA/mundo.tar.gz" ./world/level.dat ./server.properties ./eula.txt &&
  python3 -m http.server 8765 --bind 127.0.0.1 --directory "$PASTA"
```

Após a listagem, mantenha o servidor temporário em execução. Se a porta estiver ocupada, escolha outra porta livre e ajuste também `portNumber` abaixo.

**No computador local**, abra outro terminal na pasta do projeto. Ajuste a região e encaminhe a porta local 8765 até a EC2.

```bash
REGION=us-east-1
INSTANCE=$(terraform output -raw instance_id) &&
  aws ssm start-session --target "$INSTANCE" --region "$REGION" \
    --document-name AWS-StartPortForwardingSession \
    --parameters '{"portNumber":["8765"],"localPortNumber":["8765"]}'
```

Aguarde a mensagem indicando que a porta foi aberta. Se a sessão for recusada, confira as permissões para o documento de encaminhamento. **Em um terceiro terminal local**, baixe o pacote para um arquivo com data e hora e confira o mundo.

```bash
EXPORT="mundo-$(date -u +%Y%m%dT%H%M%SZ).tar.gz"
curl --fail --output "$EXPORT" http://127.0.0.1:8765/mundo.tar.gz &&
  tar -tzf "$EXPORT" ./world/level.dat ./server.properties ./eula.txt
```

Confirme os três caminhos e guarde o arquivo em local protegido. Encerre o encaminhamento e o servidor temporário com **Ctrl+C** em seus respectivos terminais. Na EC2, depois de verificar a cópia local, remova somente o pacote temporário e a pasta vazia da sessão.

```bash
rm -- "${PASTA:?}/mundo.tar.gz" && rmdir -- "$PASTA"
```

O comando termina sem mensagem se a pasta estiver vazia. Se a variável estiver ausente, volte ao terminal em que criou a pasta. Para usar essa exportação no procedimento abaixo, envie o arquivo a um bucket S3 privado sob seu controle e use a chave correspondente.

<a id="restauração"></a>

## ♻️ Restauração

Comece pela mesma versão do servidor que gravou o mundo. Restaure somente arquivos de origem conhecida. Mantenha espaço para o arquivo baixado, o mundo atual e o conteúdo extraído. A restauração abaixo é manual e preserva a pasta anterior.

<a id="1-receber-e-conferir-o-pacote"></a>

### 📥 1. Receber e conferir o pacote

**No computador local**, use um perfil com acesso de leitura ao objeto. Ajuste a região do bucket e o caminho do arquivo. Se o bucket veio do projeto, consulte seu nome na saída `backup_bucket`. Gere um link de download com validade de 900 segundos.

```bash
REGION=us-east-1
aws s3 presign 's3://NOME-DO-BUCKET/world/NOME-DO-BACKUP.tar.gz' \
  --expires-in 900 --region "$REGION"
```

A saída é um link temporário que permite baixar o objeto. Mantenha-o privado. Se expirar ou retornar `403`, confira o perfil, a chave do objeto, a região e a validade da sessão antes de gerar outro. [Comando de URL assinada](https://docs.aws.amazon.com/cli/latest/reference/s3/presign.html).

**Na EC2**, leia o link sem exibi-lo na tela, baixe o pacote e confira os três caminhos antes de interromper o jogo.

```bash
ARCHIVE=$(mktemp /var/tmp/minecraft-restore.XXXXXXXX)
read -rsp 'URL temporária do backup: ' BACKUP_URL
printf '\n'
curl --fail --location --proto '=https' "$BACKUP_URL" --output "$ARCHIVE" &&
  tar -tzf "$ARCHIVE" ./world/level.dat ./server.properties ./eula.txt
unset BACKUP_URL
```

Só prossiga se os três arquivos forem exibidos. Se o timer de backup estiver habilitado, pause o agendamento para evitar que ele rode durante a troca.

```bash
sudo systemctl stop minecraft-backup.timer
```

A parada do timer não interrompe uma cópia em andamento. O bloco seguinte aguarda até 120 segundos pelo mesmo bloqueio usado no backup. Se não conseguir obtê-lo, espere o backup terminar antes de repetir.

<a id="2-trocar-o-diretório-do-mundo"></a>

### 🔄 2. Trocar o diretório do mundo

Na mesma sessão, o bloco abaixo extrai os arquivos em uma pasta separada, verifica os dados, para o serviço e guarda a pasta anterior com a data. Depois ele coloca a cópia em uso e inicia o jogo.

```bash
sudo flock -w 120 /run/lock/minecraft-world.lock bash -s -- "$ARCHIVE" <<'RESTORE'
set -euo pipefail
mountpoint -q /srv/minecraft
stage=$(mktemp -d /srv/minecraft/.minecraft-restore.XXXXXXXX)
previous="/srv/minecraft/server.before-restore.$(date -u +%Y%m%dT%H%M%SZ)"
test ! -e "$previous"
tar --extract --gzip --file "$1" --directory "$stage" --no-same-owner
test -s "$stage/world/level.dat"
test -s "$stage/eula.txt"
test -s "$stage/server.properties"
chown -R minecraft:minecraft "$stage"
chmod 0750 "$stage"
systemctl stop minecraft
mv /srv/minecraft/server "$previous"
echo "Mundo anterior preservado em $previous"
if ! mv "$stage" /srv/minecraft/server; then
  mv "$previous" /srv/minecraft/server
  systemctl start minecraft
  exit 1
fi
systemctl start minecraft
RESTORE
```

Guarde o caminho de `server.before-restore` exibido no terminal. Acompanhe os registros do jogo até a mensagem `Done`.

```bash
sudo journalctl -u minecraft -f
```

Entre no servidor e confirme um ponto conhecido do mundo e os dados do jogador. Se o mundo estiver incorreto, mantenha o agendamento pausado e siga a reversão abaixo. Se estiver correto, pule para a conclusão.

<a id="3-reverter-se-necessário"></a>

### ↩️ 3. Reverter se necessário

Use somente se a troca foi concluída e a pasta antiga ainda existe. Substitua o caminho de exemplo pelo que o procedimento imprimiu. O bloco verifica a pasta anterior, move o mundo restaurado para outro nome e recupera o original.

```bash
ANTERIOR='/srv/minecraft/server.before-restore.DATA-EXATA'
sudo flock -w 120 /run/lock/minecraft-world.lock bash -s -- "$ANTERIOR" <<'ROLLBACK'
set -euo pipefail
mountpoint -q /srv/minecraft
test -s "$1/world/level.dat"
failed="/srv/minecraft/server.rejected.$(date -u +%Y%m%dT%H%M%SZ)"
test ! -e "$failed"
systemctl stop minecraft
mv /srv/minecraft/server "$failed"
if ! mv "$1" /srv/minecraft/server; then
  mv "$failed" /srv/minecraft/server
  systemctl start minecraft
  exit 1
fi
systemctl start minecraft
ROLLBACK
```

Confira o registro e entre novamente no mundo. Se a verificação inicial falhar, confira o nome e a presença de `level.dat` na pasta antiga antes de repetir.

<a id="4-concluir-a-manutenção"></a>

### ✅ 4. Concluir a manutenção

Depois de verificar o mundo e a cópia externa, remova o pacote temporário da sessão de restauração.

```bash
rm -- "${ARCHIVE:?}"
```

Se o timer estava ativo, reative-o e confira o próximo disparo.

```bash
sudo systemctl start minecraft-backup.timer
sudo systemctl list-timers minecraft-backup.timer
```

Confirme a presença do timer na listagem. A pasta anterior continua no disco e ocupa espaço até você decidir removê-la.

<a id="atualização"></a>

## ⬆️ Atualização

O projeto fixa a versão do servidor em [compute.tf](../compute.tf). Para consultar a versão estável mais recente e, em seguida, a versão configurada neste projeto, execute o [utilitário de consulta](../scripts/minecraft-version.py) no computador local com Python 3.

```bash
python3 scripts/minecraft-version.py
python3 scripts/minecraft-version.py 26.4.1
```

Cada execução exibe `version`, `java_major`, `server_url` e `server_sha1`. Um erro de versão indica que o manifesto não contém a versão solicitada ou o arquivo do servidor. Falhas de rede exigem acesso HTTPS ao [manifesto da Mojang](https://piston-meta.mojang.com/mc/game/version_manifest_v2.json).

Para uma atualização planejada, preserve a cópia original, confira a versão do Java exigida e mantenha juntos os valores de versão, URL e hash no bloco `local.minecraft`. Se o Java exigido mudar, revise também o pacote e o caminho do executável usados pelo instalador.

Valide a configuração, confira se o plano mantém o volume de dados e teste a atualização com uma cópia do mundo em ambiente separado. A nova instância usará o mundo existente assim que montar o volume. Para voltar à versão anterior do jogo, restaure os dados salvos **antes** da atualização. Um mundo salvo pela versão mais recente pode ter formato incompatível com a antiga.

[⚙️ Configuração e testes](configuracao.md) · [🧹 Limpeza](limpeza.md) · [🏠 Voltar ao README](../README.md)
