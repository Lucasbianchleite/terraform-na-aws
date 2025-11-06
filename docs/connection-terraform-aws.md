## 🔐 Configurando credenciais da AWS CLI


Para este passo, será necessário criar uma **AWS Access Key ID**.
Caso ainda não tenha uma, siga o tutorial do vídeo abaixo para gerar suas credenciais:
🎥 [Como criar uma Access Key na AWS](https://www.youtube.com/watch?v=TIfFnORQAic)


---


Com sua **AWS Access Key ID** em mãos, execute o comando abaixo no terminal:


```bash
aws configure
```


Ele solicitará quatro informações:


```
AWS Access Key ID [None]: SUA_ACCESS_KEY
AWS Secret Access Key [None]: SUA_SECRET_KEY
Default region name [None]: us-east-1
Default output format [None]: json
```


---


Se desejar editar ou revisar as credenciais posteriormente, elas ficam salvas nos seguintes arquivos:


📁 **Credenciais:**
```bash
nano ~/.aws/credentials
```


📁 **Arquivo de configuração:**
```bash
cat ~/.aws/config

```

Ou, para **mudar as credenciais**, utilize novamente o comando:


```bash
aws configure
```
> ⚠️ **Dica** O AWS Access Key ID fica em IAM> Usuario>@seu@usuario@> credenciais de segurança/chaves de acesso
><img width="1900" height="559" alt="image" src="https://github.com/user-attachments/assets/1833fdf7-7d32-4d70-b14f-40496f6ee1dd" />
> já o AWS Secret Access Key, fica disponivel quando se cria a chave de acesso, se voce perdeu, crie uma nova


## ✅ Verificando a Conexão com a AWS
Após concluir todas as etapas anteriores, verifique se a AWS CLI está corretamente conectada à sua conta.
No terminal, execute o comando abaixo:
```bash
aws sts get-caller-identity
```
Se tudo estiver configurado corretamente, você verá uma resposta semelhante a esta:

```bash
{
    "UserId": "S3UIDDAAWS1234556",
    "Account": "SUAAACCOUNT",
    "Arn": "arn:aws:iam::SEUARNNDAAWS:*****/********"
}

```


## 🔂 Teste de conexão entre aws e o terraform

Agora, para finalizada essa etapa, vamos ver se o terraform já consegue subir a infraestrutura na AWS

No terminal, crie e entre em um diretório para o terraform:
```bash
mkdir terraform-aws
cd terraform-aws
```

Crie um arquivo de teste para o terraform:
```bash
nano main.tf    
```
coloque o script nele 







e inicie o terraform



terraform init


(apagar depois: MEc2FYseTkyPSnsTG0mAVClA+ordQ7r8m/NZsXtT)


Arquivo em python para as variáveis, tipo perguntando quais sao as ami, vpcs e essas coisas 















