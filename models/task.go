package models

type Task struct {
	ID          int    `json:"id"`
	Titulo      string `json:"titulo"`
	Descricao   string `json:"descricao"`
	Status      string `json:"status"`
	Prioridade  string `json:"prioridade"`
}