package controllers

import (
	"encoding/json"
	"os"
	"sync"

	"trabalho_api/internal/appfiles"
	"trabalho_api/models"
)

const (
	tasksFileEnv     = "TASKS_FILE"
	tasksFileDefault = "data/tarefas.json"
	tasksFileLegacy  = "tarefas.json"
)

var tarefasMu sync.Mutex

func carregarTarefas() ([]models.Task, error) {
	tarefasMu.Lock()
	defer tarefasMu.Unlock()

	return carregarTarefasSemLock()
}

func salvarTarefas(tarefas []models.Task) error {
	tarefasMu.Lock()
	defer tarefasMu.Unlock()

	return salvarTarefasSemLock(tarefas)
}

func carregarTarefasSemLock() ([]models.Task, error) {
	var tarefas []models.Task

	arquivo, err := os.ReadFile(appfiles.ReadPath(tasksFileEnv, tasksFileDefault, tasksFileLegacy))
	if err != nil {
		if os.IsNotExist(err) {
			return tarefas, nil
		}
		return nil, err
	}

	if len(arquivo) == 0 {
		return tarefas, nil
	}

	if err := json.Unmarshal(arquivo, &tarefas); err != nil {
		return nil, err
	}

	return tarefas, nil
}

func salvarTarefasSemLock(tarefas []models.Task) error {
	dados, err := json.MarshalIndent(tarefas, "", "    ")
	if err != nil {
		return err
	}

	path := appfiles.WritePath(tasksFileEnv, tasksFileDefault)
	if err := appfiles.EnsureParentDir(path); err != nil {
		return err
	}

	return os.WriteFile(path, dados, 0644)
}
