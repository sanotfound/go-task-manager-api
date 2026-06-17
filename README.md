# Projeto Ativo

A versao ativa do sistema esta em [api_go_json_auth](/home/mi/Documentos/Faculdade/SO/go-task-manager-api/api_go_json_auth/README.md).

Ela concentra:

- backend Go com autenticacao JWT
- perfis `professor` e `aluno`
- persistencia simples em JSON
- integracao com Google Calendar
- frontend Flutter Web em `api_go_json_auth/web_frontend`

Execucao:

```bash
cd api_go_json_auth
go mod tidy
go run .
```

```bash
cd api_go_json_auth/web_frontend
flutter pub get
flutter run -d chrome
```
