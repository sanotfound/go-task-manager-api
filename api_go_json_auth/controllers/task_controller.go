package controllers

import (
	"errors"
	"net/http"
	"sort"
	"strconv"

	"trabalho_api/middleware"
	"trabalho_api/models"
	"trabalho_api/services"

	"github.com/gin-gonic/gin"
)

var googleCalendarService = services.NewGoogleCalendarService()

const (
	defaultTaskPageLimit = 10
	maxTaskPageLimit     = 50
)

var statusPermitidos = map[string]bool{
	"Pendente":     true,
	"Em andamento": true,
	"Concluida":    true,
}

var prioridadesPermitidas = map[string]bool{
	"Baixa": true,
	"Media": true,
	"Alta":  true,
}

type taskPageResponse struct {
	Items      []models.Task `json:"items"`
	NextCursor *int          `json:"next_cursor,omitempty"`
	HasMore    bool          `json:"has_more"`
}

func GetTasks(c *gin.Context) {
	usuario, ok := middleware.CurrentUser(c)
	if !ok {
		c.JSON(http.StatusUnauthorized, gin.H{"erro": "Usuario autenticado nao foi identificado."})
		return
	}

	tarefas, err := carregarTarefas()
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"erro": "As tarefas nao puderam ser carregadas."})
		return
	}

	limit, err := taskPageLimit(c.Query("limit"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"erro": err.Error()})
		return
	}

	cursor, err := taskPageCursor(c.Query("cursor"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"erro": err.Error()})
		return
	}

	c.JSON(http.StatusOK, paginateTasks(filtrarTarefasVisiveis(tarefas, usuario), limit, cursor))
}

func GetTaskByID(c *gin.Context) {
	usuario, ok := middleware.CurrentUser(c)
	if !ok {
		c.JSON(http.StatusUnauthorized, gin.H{"erro": "Usuario autenticado nao foi identificado."})
		return
	}

	tarefas, err := carregarTarefas()
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"erro": "As tarefas nao puderam ser carregadas."})
		return
	}

	id, err := strconv.Atoi(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"erro": "O identificador da tarefa e invalido."})
		return
	}

	for _, tarefa := range tarefas {
		if tarefa.ID == id {
			if !podeVisualizarTarefa(tarefa, usuario) {
				c.JSON(http.StatusForbidden, gin.H{"erro": "Usuario sem permissao para acessar esta tarefa."})
				return
			}

			c.JSON(http.StatusOK, tarefa)
			return
		}
	}

	c.JSON(http.StatusNotFound, gin.H{"erro": "Tarefa nao encontrada."})
}

func CreateTask(c *gin.Context) {
	usuario, ok := middleware.CurrentUser(c)
	if !ok {
		c.JSON(http.StatusUnauthorized, gin.H{"erro": "Usuario autenticado nao foi identificado."})
		return
	}

	var novaTask models.Task
	if err := c.ShouldBindJSON(&novaTask); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"erro": "O corpo JSON e invalido."})
		return
	}

	novaTask.ProfessorID = usuario.ID
	if err := validarTask(novaTask); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"erro": err.Error()})
		return
	}

	tarefasMu.Lock()
	defer tarefasMu.Unlock()

	tarefas, err := carregarTarefasSemLock()
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"erro": "As tarefas nao puderam ser carregadas."})
		return
	}

	novaTask.ID = proximoID(tarefas)

	if googleCalendarService.Status().Connected && novaTask.DataLimite != "" {
		eventID, err := googleCalendarService.SyncTask(novaTask)
		if err != nil {
			c.JSON(http.StatusBadGateway, gin.H{
				"erro":    "A tarefa foi rejeitada porque o Google Calendar nao aceitou a sincronizacao.",
				"detalhe": err.Error(),
			})
			return
		}

		novaTask.GoogleEventID = eventID
		novaTask.SincronizadaGoogle = eventID != ""
	}

	tarefas = append(tarefas, novaTask)
	if err := salvarTarefasSemLock(tarefas); err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"erro": "A tarefa nao pôde ser salva."})
		return
	}

	c.JSON(http.StatusCreated, novaTask)
}

func UpdateTask(c *gin.Context) {
	usuario, ok := middleware.CurrentUser(c)
	if !ok {
		c.JSON(http.StatusUnauthorized, gin.H{"erro": "Usuario autenticado nao foi identificado."})
		return
	}

	id, err := strconv.Atoi(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"erro": "O identificador da tarefa e invalido."})
		return
	}

	var taskAtualizada models.Task
	if err := c.ShouldBindJSON(&taskAtualizada); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"erro": "O corpo JSON e invalido."})
		return
	}

	tarefasMu.Lock()
	defer tarefasMu.Unlock()

	tarefas, err := carregarTarefasSemLock()
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"erro": "As tarefas nao puderam ser carregadas."})
		return
	}

	for i := range tarefas {
		if tarefas[i].ID != id {
			continue
		}

		if !podeVisualizarTarefa(tarefas[i], usuario) {
			c.JSON(http.StatusForbidden, gin.H{"erro": "Usuario sem permissao para acessar esta tarefa."})
			return
		}

		if usuario.Role == models.RoleAluno {
			if err := validarStatus(taskAtualizada.Status); err != nil {
				c.JSON(http.StatusBadRequest, gin.H{"erro": err.Error()})
				return
			}

			tarefas[i].Status = taskAtualizada.Status
			if googleCalendarService.Status().Connected && tarefas[i].GoogleEventID != "" {
				eventID, err := googleCalendarService.SyncTask(tarefas[i])
				if err != nil {
					c.JSON(http.StatusBadGateway, gin.H{
						"erro":    "A tarefa nao pôde ser atualizada no Google Calendar.",
						"detalhe": err.Error(),
					})
					return
				}
				tarefas[i].GoogleEventID = eventID
				tarefas[i].SincronizadaGoogle = eventID != ""
			}

			if err := salvarTarefasSemLock(tarefas); err != nil {
				c.JSON(http.StatusInternalServerError, gin.H{"erro": "A tarefa nao pôde ser salva."})
				return
			}

			c.JSON(http.StatusOK, tarefas[i])
			return
		}

		if !podeGerenciarTarefa(tarefas[i], usuario) {
			c.JSON(http.StatusForbidden, gin.H{"erro": "Usuario sem permissao para alterar esta tarefa."})
			return
		}

		taskAtualizada.ID = id
		if tarefas[i].ProfessorID == 0 {
			taskAtualizada.ProfessorID = usuario.ID
		} else {
			taskAtualizada.ProfessorID = tarefas[i].ProfessorID
		}
		taskAtualizada.GoogleEventID = tarefas[i].GoogleEventID
		taskAtualizada.SincronizadaGoogle = tarefas[i].SincronizadaGoogle

		if err := validarTask(taskAtualizada); err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"erro": err.Error()})
			return
		}

		if googleCalendarService.Status().Connected {
			if taskAtualizada.DataLimite == "" && taskAtualizada.GoogleEventID != "" {
				if err := googleCalendarService.DeleteTaskEvent(taskAtualizada.GoogleEventID); err != nil {
					c.JSON(http.StatusBadGateway, gin.H{
						"erro":    "A tarefa nao pôde ser atualizada no Google Calendar.",
						"detalhe": err.Error(),
					})
					return
				}

				taskAtualizada.GoogleEventID = ""
				taskAtualizada.SincronizadaGoogle = false
			}

			if taskAtualizada.DataLimite != "" {
				eventID, err := googleCalendarService.SyncTask(taskAtualizada)
				if err != nil {
					c.JSON(http.StatusBadGateway, gin.H{
						"erro":    "A tarefa nao pôde ser atualizada no Google Calendar.",
						"detalhe": err.Error(),
					})
					return
				}

				taskAtualizada.GoogleEventID = eventID
				taskAtualizada.SincronizadaGoogle = eventID != ""
			}
		}

		tarefas[i] = taskAtualizada
		if err := salvarTarefasSemLock(tarefas); err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"erro": "A tarefa nao pôde ser salva."})
			return
		}

		c.JSON(http.StatusOK, taskAtualizada)
		return
	}

	c.JSON(http.StatusNotFound, gin.H{"erro": "Tarefa nao encontrada."})
}

func DeleteTask(c *gin.Context) {
	usuario, ok := middleware.CurrentUser(c)
	if !ok {
		c.JSON(http.StatusUnauthorized, gin.H{"erro": "Usuario autenticado nao foi identificado."})
		return
	}

	id, err := strconv.Atoi(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"erro": "O identificador da tarefa e invalido."})
		return
	}

	tarefasMu.Lock()
	defer tarefasMu.Unlock()

	tarefas, err := carregarTarefasSemLock()
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"erro": "As tarefas nao puderam ser carregadas."})
		return
	}

	for i := range tarefas {
		if tarefas[i].ID != id {
			continue
		}

		if !podeGerenciarTarefa(tarefas[i], usuario) {
			c.JSON(http.StatusForbidden, gin.H{"erro": "Usuario sem permissao para remover esta tarefa."})
			return
		}

		if googleCalendarService.Status().Connected && tarefas[i].GoogleEventID != "" {
			if err := googleCalendarService.DeleteTaskEvent(tarefas[i].GoogleEventID); err != nil {
				c.JSON(http.StatusBadGateway, gin.H{
					"erro":    "A tarefa nao pôde ser removida do Google Calendar.",
					"detalhe": err.Error(),
				})
				return
			}
		}

		tarefas = append(tarefas[:i], tarefas[i+1:]...)
		if err := salvarTarefasSemLock(tarefas); err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"erro": "A tarefa nao pôde ser removida."})
			return
		}

		c.JSON(http.StatusOK, gin.H{"mensagem": "A tarefa foi removida."})
		return
	}

	c.JSON(http.StatusNotFound, gin.H{"erro": "Tarefa nao encontrada."})
}

func SyncGoogleTasks(c *gin.Context) {
	usuario, ok := middleware.CurrentUser(c)
	if !ok {
		c.JSON(http.StatusUnauthorized, gin.H{"erro": "Usuario autenticado nao foi identificado."})
		return
	}

	if !googleCalendarService.Status().Connected {
		c.JSON(http.StatusBadRequest, gin.H{"erro": "A conta Google ainda nao foi conectada."})
		return
	}

	tarefasMu.Lock()
	defer tarefasMu.Unlock()

	tarefas, err := carregarTarefasSemLock()
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"erro": "As tarefas nao puderam ser carregadas."})
		return
	}

	sincronizadas := 0
	for i := range tarefas {
		if tarefas[i].DataLimite == "" || !podeGerenciarTarefa(tarefas[i], usuario) {
			continue
		}

		if tarefas[i].ProfessorID == 0 {
			tarefas[i].ProfessorID = usuario.ID
		}

		eventID, err := googleCalendarService.SyncTask(tarefas[i])
		if err != nil {
			c.JSON(http.StatusBadGateway, gin.H{
				"erro":    "As tarefas nao puderam ser sincronizadas com o Google Calendar.",
				"detalhe": err.Error(),
			})
			return
		}

		tarefas[i].GoogleEventID = eventID
		tarefas[i].SincronizadaGoogle = eventID != ""
		if eventID != "" {
			sincronizadas++
		}
	}

	if err := salvarTarefasSemLock(tarefas); err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"erro": "As tarefas sincronizadas nao puderam ser salvas."})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"mensagem":      "As tarefas com data limite foram sincronizadas.",
		"sincronizadas": sincronizadas,
	})
}

func validarTask(task models.Task) error {
	if task.Titulo == "" {
		return errors.New("O campo titulo deve ser informado")
	}

	if task.Descricao == "" {
		return errors.New("O campo descricao deve ser informado")
	}

	if err := validarStatus(task.Status); err != nil {
		return err
	}

	if !prioridadesPermitidas[task.Prioridade] {
		return errors.New("O campo prioridade deve ser Baixa, Media ou Alta")
	}

	if task.DataLimite == "" {
		return nil
	}

	_, _, err := services.EventDatesForValidation(task.DataLimite)
	return err
}

func validarStatus(status string) error {
	if !statusPermitidos[status] {
		return errors.New("O campo status deve ser Pendente, Em andamento ou Concluida")
	}
	return nil
}

func proximoID(tarefas []models.Task) int {
	if len(tarefas) == 0 {
		return 1
	}

	maiorID := tarefas[0].ID
	for _, tarefa := range tarefas {
		if tarefa.ID > maiorID {
			maiorID = tarefa.ID
		}
	}

	return maiorID + 1
}

func paginateTasks(tarefas []models.Task, limit int, cursor *int) taskPageResponse {
	ordered := append([]models.Task(nil), tarefas...)
	sort.Slice(ordered, func(i, j int) bool {
		return ordered[i].ID > ordered[j].ID
	})

	filtered := make([]models.Task, 0, len(ordered))
	for _, tarefa := range ordered {
		if cursor != nil && tarefa.ID >= *cursor {
			continue
		}
		filtered = append(filtered, tarefa)
	}

	if len(filtered) == 0 {
		return taskPageResponse{Items: []models.Task{}, HasMore: false}
	}

	if len(filtered) <= limit {
		return taskPageResponse{Items: filtered, HasMore: false}
	}

	nextCursor := filtered[limit-1].ID
	return taskPageResponse{
		Items:      filtered[:limit],
		NextCursor: &nextCursor,
		HasMore:    true,
	}
}

func taskPageLimit(rawLimit string) (int, error) {
	if rawLimit == "" {
		return defaultTaskPageLimit, nil
	}

	limit, err := strconv.Atoi(rawLimit)
	if err != nil || limit <= 0 {
		return 0, errors.New("O limite informado e invalido.")
	}

	if limit > maxTaskPageLimit {
		return maxTaskPageLimit, nil
	}

	return limit, nil
}

func taskPageCursor(rawCursor string) (*int, error) {
	if rawCursor == "" {
		return nil, nil
	}

	cursor, err := strconv.Atoi(rawCursor)
	if err != nil || cursor <= 0 {
		return nil, errors.New("O cursor informado e invalido.")
	}

	return &cursor, nil
}

func filtrarTarefasVisiveis(tarefas []models.Task, usuario models.User) []models.Task {
	filtradas := make([]models.Task, 0, len(tarefas))
	for _, tarefa := range tarefas {
		if podeVisualizarTarefa(tarefa, usuario) {
			filtradas = append(filtradas, tarefa)
		}
	}
	return filtradas
}

func podeVisualizarTarefa(tarefa models.Task, usuario models.User) bool {
	switch usuario.Role {
	case models.RoleProfessor:
		return tarefa.ProfessorID == 0 || tarefa.ProfessorID == usuario.ID
	case models.RoleAluno:
		return tarefa.AlunoID == 0 || tarefa.AlunoID == usuario.ID
	default:
		return false
	}
}

func podeGerenciarTarefa(tarefa models.Task, usuario models.User) bool {
	return usuario.Role == models.RoleProfessor && (tarefa.ProfessorID == 0 || tarefa.ProfessorID == usuario.ID)
}
