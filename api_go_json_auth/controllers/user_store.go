package controllers

import (
	"encoding/json"
	"os"
	"strings"
	"sync"

	"trabalho_api/internal/appfiles"
	"trabalho_api/models"

	"golang.org/x/crypto/bcrypt"
)

const (
	usersFileEnv     = "USERS_FILE"
	usersFileDefault = "data/usuarios.json"
	usersFileLegacy  = "usuarios.json"
)

var usuariosMu sync.Mutex

func carregarUsuarios() ([]models.User, error) {
	usuariosMu.Lock()
	defer usuariosMu.Unlock()

	return carregarUsuariosSemLock()
}

func carregarUsuariosSemLock() ([]models.User, error) {
	var usuarios []models.User

	arquivo, err := os.ReadFile(appfiles.ReadPath(usersFileEnv, usersFileDefault, usersFileLegacy))
	if err != nil {
		if os.IsNotExist(err) {
			return criarUsuariosPadraoSemLock()
		}
		return nil, err
	}

	if len(arquivo) == 0 {
		return criarUsuariosPadraoSemLock()
	}

	if err := json.Unmarshal(arquivo, &usuarios); err != nil {
		return nil, err
	}

	if len(usuarios) == 0 {
		return criarUsuariosPadraoSemLock()
	}

	return usuarios, nil
}

func criarUsuariosPadraoSemLock() ([]models.User, error) {
	senhaHash, err := bcrypt.GenerateFromPassword([]byte("123456"), bcrypt.DefaultCost)
	if err != nil {
		return nil, err
	}

	usuarios := []models.User{
		{
			ID:        1,
			Nome:      "Professor Teste",
			Email:     "professor@escola.com",
			SenhaHash: string(senhaHash),
			Role:      models.RoleProfessor,
		},
		{
			ID:        2,
			Nome:      "Aluno Teste",
			Email:     "aluno@escola.com",
			SenhaHash: string(senhaHash),
			Role:      models.RoleAluno,
		},
	}

	if err := salvarUsuariosSemLock(usuarios); err != nil {
		return nil, err
	}

	return usuarios, nil
}

func salvarUsuariosSemLock(usuarios []models.User) error {
	dados, err := json.MarshalIndent(usuarios, "", "    ")
	if err != nil {
		return err
	}

	path := appfiles.WritePath(usersFileEnv, usersFileDefault)
	if err := appfiles.EnsureParentDir(path); err != nil {
		return err
	}

	return os.WriteFile(path, dados, 0600)
}

func buscarUsuarioPorEmail(email string) (models.User, bool, error) {
	usuarios, err := carregarUsuarios()
	if err != nil {
		return models.User{}, false, err
	}

	email = strings.TrimSpace(strings.ToLower(email))
	for _, usuario := range usuarios {
		if strings.ToLower(usuario.Email) == email {
			return usuario, true, nil
		}
	}

	return models.User{}, false, nil
}
