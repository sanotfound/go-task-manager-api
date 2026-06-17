package controllers

import (
	"testing"

	"trabalho_api/models"
)

func TestPaginateTasks(t *testing.T) {
	tarefas := []models.Task{
		{ID: 1, Titulo: "A"},
		{ID: 2, Titulo: "B"},
		{ID: 3, Titulo: "C"},
		{ID: 4, Titulo: "D"},
	}

	page := paginateTasks(tarefas, 2, nil)

	if len(page.Items) != 2 {
		t.Fatalf("quantidade inesperada: %d", len(page.Items))
	}

	if page.Items[0].ID != 4 || page.Items[1].ID != 3 {
		t.Fatalf("ordem inesperada: %#v", page.Items)
	}

	if !page.HasMore {
		t.Fatal("hasMore deveria ser true")
	}

	if page.NextCursor == nil || *page.NextCursor != 3 {
		t.Fatalf("cursor inesperado: %#v", page.NextCursor)
	}
}

func TestPaginateTasksWithCursor(t *testing.T) {
	tarefas := []models.Task{
		{ID: 1, Titulo: "A"},
		{ID: 2, Titulo: "B"},
		{ID: 3, Titulo: "C"},
		{ID: 4, Titulo: "D"},
	}

	cursor := 3
	page := paginateTasks(tarefas, 2, &cursor)

	if len(page.Items) != 2 {
		t.Fatalf("quantidade inesperada: %d", len(page.Items))
	}

	if page.Items[0].ID != 2 || page.Items[1].ID != 1 {
		t.Fatalf("ordem inesperada: %#v", page.Items)
	}

	if page.HasMore {
		t.Fatal("hasMore deveria ser false")
	}
}
