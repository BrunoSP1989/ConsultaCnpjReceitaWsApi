# 🏢 Consulta CNPJ - ReceitaWS

Aplicação desenvolvida em **Lazarus** para consultar dados cadastrais de empresas.

## 📋 Funcionalidades
* Busca de dados cadastrais por CNPJ.
* Utiliza o verbo **GET** através da [API do ReceitaWS](https://receitaws.com.br/api).
* Tratamento de retorno em formato **JSON**.
* Exibição de Razão Social, Nome Fantasia e CNAE.

## 🛠️ Tecnologias
* **Lazarus IDE** (Free Pascal).
* API **ReceitaWS** (v1).
* Bibliotecas nativas para comunicação HTTPS.

## 🚀 Como usar
1. Abra o projeto no Lazarus (`.lpi`).
2. Compile o sistema (**F9**).
3. Insira o CNPJ (apenas números) e realize a consulta.

> **Atenção:** A API gratuita do ReceitaWS possui um limite de 3 consultas por minuto via verbo **GET**.

---
*Desenvolvido como parte de estudos em Pascal e integração de APIs.*
*Desenvolvido por Bruno Pereira*
