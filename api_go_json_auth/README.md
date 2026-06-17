# API GO com Autenticacao em JSON

Esta pasta concentra a versao ativa do projeto. Apenas os arquivos necessarios para o backend Go e para o frontend Flutter Web foram mantidos aqui.

## Estrutura

```text
api_go_json_auth/
├── controllers/
│   ├── auth_controller.go
│   ├── google_controller.go
│   ├── task_controller.go
│   ├── task_controller_test.go
│   ├── task_store.go
│   └── user_store.go
├── middleware/
│   └── auth.go
├── models/
│   ├── task.go
│   └── user.go
├── routes/
│   └── routes.go
├── services/
│   └── google_calendar.go
├── data/
│   └── tarefas.json
├── internal/
│   └── appfiles/
│       └── paths.go
├── web_frontend/
│   ├── analysis_options.yaml
│   ├── lib/
│   │   └── main.dart
│   ├── pubspec.yaml
│   ├── test/
│   │   └── widget_test.dart
│   └── web/
│       └── index.html
├── .env.example
├── .gitignore
├── go.mod
├── go.sum
├── main.go
└── README.md
```

## Contas padrao

Na primeira execucao, caso `data/usuarios.json` nao exista, duas contas sao criadas automaticamente:

- Professor: `professor@escola.com`
- Aluno: `aluno@escola.com`
- Senha inicial: `123456`

As senhas sao salvas com hash `bcrypt`.

## Backend

Rotas publicas:

- `POST /auth/login`
- `GET /google/auth/callback`

Rotas autenticadas:

- `GET /auth/me`
- `GET /tarefas`
- `GET /tarefas/:id`
- `PUT /tarefas/:id`
- `GET /google/status`
- `GET /google/events`

Rotas exclusivas de professor:

- `POST /tarefas`
- `DELETE /tarefas/:id`
- `GET /google/auth/url`
- `POST /google/sync`

## Regras de permissao

- Professor cria, edita, exclui, lista e sincroniza tarefas.
- Aluno lista tarefas e altera apenas o `status`.
- Tarefas sem `aluno_id` continuam visiveis como tarefas gerais.
- Tarefas antigas sem `professor_id` permanecem visiveis para preservar compatibilidade com os caminhos antigos de persistencia.

## Execucao

Backend:

```bash
cd api_go_json_auth
go mod tidy
go run .
```

Frontend:

```bash
cd api_go_json_auth/web_frontend
flutter pub get
flutter run -d chrome
```

## Variaveis recomendadas

```bash
export JWT_SECRET="troque-este-segredo"
export TASKS_FILE="data/tarefas.json"
export USERS_FILE="data/usuarios.json"
export GOOGLE_CLIENT_ID="..."
export GOOGLE_CLIENT_SECRET="..."
export GOOGLE_REDIRECT_URL="http://localhost:8080/google/auth/callback"
export GOOGLE_CREDENTIALS_FILE="data/credentials.json"
export GOOGLE_TOKEN_FILE="data/google_token.json"
```

## Seguranca

Os arquivos `data/credentials.json`, `data/google_token.json` e `data/usuarios.json` nao devem ser enviados ao GitHub. Eles ja foram incluidos no `.gitignore`.

## Persistencia local

- `data/tarefas.json` concentra as tarefas versionadas do projeto.
- `data/usuarios.json` e criado localmente na primeira execucao.
- `data/google_token.json` e criado apos a autorizacao OAuth.
- Os caminhos antigos na raiz ainda sao lidos como compatibilidade, mas as novas gravacoes passam a ser feitas em `data/`.
