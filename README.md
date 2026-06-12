# 📋 Gerenciador de Tarefas API

<p align="center">

![Go](https://img.shields.io/badge/Go-00ADD8?style=for-the-badge&logo=go&logoColor=white)
![Gin](https://img.shields.io/badge/Gin-009688?style=for-the-badge)
![REST_API](https://img.shields.io/badge/REST_API-FF6F00?style=for-the-badge)
![JSON](https://img.shields.io/badge/JSON-000000?style=for-the-badge&logo=json)

</p>

<p align="center">
    <img src="images/banner.png" alt="Banner do Projeto">
</p>

<p align="center">
    API REST desenvolvida em <strong>Go</strong> utilizando o framework <strong>Gin</strong>, criada para gerenciamento simples de tarefas por meio de operações CRUD (Create, Read, Update e Delete).
</p>

---

## 🎥 Demonstração

<p align="center">
    <img src="images/Vídeo.gif" alt="Demonstração da API" width="900">
</p>

---


## 🚀 Tecnologias utilizadas

- Go
- Gin Framework
- JSON (persistência dos dados)
- Git
- GitHub

## 📂 Estrutura do projeto

```
Trabalho_API/
│
├── controllers/
│   └── task_controller.go
├── models/
│   └── task.go
├── routes/
│   └── routes.go
├── .gitignore
├── README.md
├── go.mod
├── go.sum
├── main.go
└── tarefas.json
```

## ⚙️ Funcionalidades

- ✅ Listar todas as tarefas
- ✅ Buscar tarefa por ID
- ✅ Criar uma nova tarefa
- ✅ Atualizar uma tarefa existente
- ✅ Excluir uma tarefa

## 📌 Endpoints

| Método | Endpoint | Descrição |
|---------|----------------|----------------------------|
| GET | `/tarefas` | Lista todas as tarefas |
| GET | `/tarefas/:id` | Busca uma tarefa pelo ID |
| POST | `/tarefas` | Cria uma nova tarefa |
| PUT | `/tarefas/:id` | Atualiza uma tarefa |
| DELETE | `/tarefas/:id` | Remove uma tarefa |

## 📝 Exemplo de JSON

```json
{
    "titulo": "Estudar Go",
    "descricao": "Finalizar trabalho da API",
    "status": "Pendente",
    "prioridade": "Alta"
}
```

## ▶️ Como executar

Clone o repositório:

```bash
git clone https://github.com/sanotfound/Trabalho_API.git
```

Entre na pasta do projeto:

```bash
cd Trabalho_API
```

Execute:

```bash
go run .
```

A API ficará disponível em:

```
http://localhost:8080
```

## 👥 Integrantes

## 👥 Integrantes

## 👥 Integrantes

| Nome | GitHub |
|------|---------|
| Makgregor | [@Makgregor-Alte](https://github.com/Makgregor-Alte) |
| Miriã | [@nebulosaorion](https://github.com/nebulosaorion) |
| Saulo | [@sanotfound](https://github.com/sanotfound) |

## Projeto desenvolvido para fins acadêmicos.
