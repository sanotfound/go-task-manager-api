package controllers

import (
	"encoding/json"
	"net/http"
	"os"
	"strconv"

	"trabalho_api/models"

	"github.com/gin-gonic/gin"
)

const arquivoJSON = "tarefas.json"

func carregarTarefas() []models.Task {

	var tarefas []models.Task

	arquivo, err := os.ReadFile(arquivoJSON)

	if err != nil {
		return tarefas
	}

	json.Unmarshal(arquivo, &tarefas)

	return tarefas

}

func salvarTarefas(tarefas []models.Task) {

	dados, _ := json.MarshalIndent(tarefas, "", "    ")

	os.WriteFile(arquivoJSON, dados, 0644)

}

func GetTasks(c *gin.Context) {

	tarefas := carregarTarefas()

	c.JSON(http.StatusOK, tarefas)

}

func GetTaskByID(c *gin.Context) {

	tarefas := carregarTarefas()

	id, _ := strconv.Atoi(c.Param("id"))

	for _, tarefa := range tarefas {

		if tarefa.ID == id {

			c.JSON(http.StatusOK, tarefa)

			return

		}

	}

	c.JSON(http.StatusNotFound, gin.H{
		"erro": "Tarefa não encontrada",
	})

}

func CreateTask(c *gin.Context) {

	tarefas := carregarTarefas()

	var novaTask models.Task

	if err := c.ShouldBindJSON(&novaTask); err != nil {

		c.JSON(http.StatusBadRequest, gin.H{
			"erro": "JSON inválido",
		})

		return

	}

	if len(tarefas) == 0 {

		novaTask.ID = 1

	} else {

		novaTask.ID = tarefas[len(tarefas)-1].ID + 1

	}

	tarefas = append(tarefas, novaTask)

	salvarTarefas(tarefas)

	c.JSON(http.StatusCreated, novaTask)

}

func UpdateTask(c *gin.Context) {

	tarefas := carregarTarefas()

	id, _ := strconv.Atoi(c.Param("id"))

	var taskAtualizada models.Task

	if err := c.ShouldBindJSON(&taskAtualizada); err != nil {

		c.JSON(http.StatusBadRequest, gin.H{
			"erro": "JSON inválido",
		})

		return

	}

	for i := range tarefas {

		if tarefas[i].ID == id {

			taskAtualizada.ID = id

			tarefas[i] = taskAtualizada

			salvarTarefas(tarefas)

			c.JSON(http.StatusOK, taskAtualizada)

			return

		}

	}

	c.JSON(http.StatusNotFound, gin.H{
		"erro": "Tarefa não encontrada",
	})

}

func DeleteTask(c *gin.Context) {

	tarefas := carregarTarefas()

	id, _ := strconv.Atoi(c.Param("id"))

	for i := range tarefas {

		if tarefas[i].ID == id {

			tarefas = append(tarefas[:i], tarefas[i+1:]...)

			salvarTarefas(tarefas)

			c.JSON(http.StatusOK, gin.H{
				"mensagem": "Tarefa removida com sucesso",
			})

			return

		}

	}

	c.JSON(http.StatusNotFound, gin.H{
		"erro": "Tarefa não encontrada",
	})

}