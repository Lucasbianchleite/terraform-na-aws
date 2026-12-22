# Terraform na AWS

Laboratório em andamento sobre infraestrutura como código para hospedar um servidor Minecraft na AWS. O repositório contém anotações de instalação, uma configuração inicial do provedor AWS e um Dockerfile experimental. **Ainda não há recursos AWS definidos**, portanto `terraform apply` não provisiona um servidor neste estágio.

## Começar

1. [Instale o Terraform](docs/1-%20install-terraform.md) e [a AWS CLI](docs/2-%20install-aws-cli.md).
2. Configure credenciais pelo mecanismo padrão da AWS CLI, sem gravá-las em arquivos `.tf`.
3. Veja a [conexão entre Terraform e AWS](docs/connection-terraform-aws.md).
4. Execute a partir da pasta `notes`:

```bash
terraform init
terraform fmt -check
terraform validate
terraform plan
```

O arquivo [terraform.aula1.tf](notes/terraform.aula1.tf) define versões compatíveis, o provedor e a região. Um `plan` vazio é esperado até que recursos sejam adicionados.

## Próximos passos do laboratório

- Definir VPC, subnets, regras de rede e instância EC2.
- Definir armazenamento persistente e estratégia de backup do mundo.
- Separar variáveis do ambiente e revisar custos antes de aplicar.
- Validar o Dockerfile do servidor Minecraft com build e teste local.

**Cuidado com custos:** instâncias e armazenamento AWS podem gerar cobrança mesmo em testes. Use `terraform destroy` após concluir um laboratório provisionado.
