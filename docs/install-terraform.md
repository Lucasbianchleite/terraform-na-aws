para começarmos a instalar e configurar o terraform, primeiramente vamos abrir o wsl


primeramente atualize as dependencias do sistema

sudo apt update && sudo apt upgrade -y


após isso istale as dependencias do terraform

sudo apt install -y gnupg software-properties-common curl



Adicione o repositório oficial da HashiCorp




Adicione o repositório oficial da HashiCorp

echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] \
https://apt.releases.hashicorp.com $(lsb_release -cs) main" | \
sudo tee /etc/apt/sources.list.d/hashicorp.list



Atualize e instale o Terraform

sudo apt update
sudo apt install terraform -y


