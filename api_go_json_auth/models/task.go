package models

type Task struct {
	ID                 int    `json:"id"`
	Titulo             string `json:"titulo"`
	Descricao          string `json:"descricao"`
	Status             string `json:"status"`
	Prioridade         string `json:"prioridade"`
	DataLimite         string `json:"data_limite,omitempty"`
	ProfessorID        int    `json:"professor_id,omitempty"`
	AlunoID            int    `json:"aluno_id,omitempty"`
	GoogleEventID      string `json:"google_event_id,omitempty"`
	SincronizadaGoogle bool   `json:"sincronizada_google"`
}
