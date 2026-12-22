# 02 · Arquitetura e operação

[Início](../README.md) · [← Implantação](01-implantacao.md) · [Backup e atualização →](03-backup-e-atualizacao.md)

## Da conexão ao processo

1. O cliente Java se conecta ao Elastic IP na porta TCP 25565. O Internet Gateway encaminha o tráfego para a EC2.
2. O Security Group permite a porta de jogo apenas para os IPv4 declarados. O Minecraft usa `online-mode=true` para autenticar contas.
3. Para administração, o agente SSM da EC2 inicia conexões HTTPS de saída. A identidade do operador abre a sessão pelo serviço da AWS. Não é preciso configurar uma chave SSH ou liberar a porta 22.
4. O cloud-init instala Java e baixa o arquivo oficial do servidor. O serviço `minecraft.service` inicia no boot com o usuário `minecraft`. O mundo fica no volume gp3 criptografado.

O Elastic IP continua o mesmo quando a instância para e volta, enquanto permanecer alocado. O mundo permanece no EBS durante um reboot ou um ciclo de stop/start. A exclusão ou substituição da instância por este Terraform remove o volume raiz.

## Comandos de rotina

Abra o comando SSM que o Terraform exibe e use os comandos abaixo dentro da EC2.

| Tarefa | Comando |
| --- | --- |
| Ver o estado da instalação | `sudo cloud-init status --long` |
| Ler o log do instalador | `sudo tail -n 100 /var/log/minecraft-bootstrap.log` |
| Ver o estado do jogo | `sudo systemctl status minecraft --no-pager` |
| Ver logs do boot atual | `sudo journalctl -u minecraft -b -n 100 --no-pager` |
| Conferir a porta | `sudo ss -lntp 'sport = :25565'` |
| Conferir RAM e disco | `free -h` e `df -h /srv/minecraft` |
| Reiniciar o servidor do jogo | `sudo systemctl restart minecraft` |

Para mudar as regras do jogo, edite `/srv/minecraft/server.properties` com `sudoedit` e reinicie o serviço. Mantenha `level-name=world` se usar o backup incluído. Mudanças de configuração no disco duram enquanto o volume existir. Para mudar quem pode conectar, edite `player_cidrs` no Terraform e revise o plano antes de aplicar.

## Diagnóstico

| Sintoma | Onde olhar |
| --- | --- |
| `TargetNotConnected` no SSM | Região e ID da instância, associação do Elastic IP e perfil da EC2. Confira se a instância figura como nó gerenciado no console SSM |
| SSM diz `AccessDenied` | Permissões do usuário que inicia a sessão. O perfil anexado à EC2 é uma identidade separada |
| Cliente fica em timeout | Endereço do output, IPv4 atual do jogador e escuta TCP 25565 na EC2 |
| Cliente informa versão incompatível | Selecione o perfil Java 26.4.1 no launcher |
| Log mostra erro de download ou pacote | Veja o log de bootstrap, rotas de saída e conectividade HTTPS |
| Servidor encerra por falta de memória | Confira `free -h` e o journal. Avalie reduzir alcance de visão, número de jogadores ou dimensionar a EC2 |
| TPS cai depois de longas sessões | Confira CPU e créditos no CloudWatch. Instâncias T3 em modo standard reduzem o desempenho ao consumir o saldo de créditos |

<!-- Adicionar captura do Session Manager com o serviço ativo. -->
