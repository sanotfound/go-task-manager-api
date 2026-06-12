# 📋 Gerenciador de Tarefas API

API REST desenvolvida em **Go** utilizando o framework **Gin**, criada para gerenciamento simples de tarefas por meio de operações CRUD (Create, Read, Update e Delete).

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

- Saulo
- (Adicionar os demais integrantes)

## 📄 Licença

Projeto desenvolvido para fins acadêmicos.
