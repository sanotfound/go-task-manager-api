package controllers

import (
	"net/http"

	"github.com/gin-gonic/gin"
)

func GetGoogleStatus(c *gin.Context) {
	c.JSON(http.StatusOK, googleCalendarService.Status())
}

func GetGoogleAuthURL(c *gin.Context) {
	url, err := googleCalendarService.CreateAuthURL()
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{
			"erro":    "A URL de autenticacao nao pôde ser criada.",
			"detalhe": err.Error(),
		})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"auth_url": url,
	})
}

func HandleGoogleCallback(c *gin.Context) {
	code := c.Query("code")
	state := c.Query("state")

	if code == "" || state == "" {
		c.Data(http.StatusBadRequest, "text/html; charset=utf-8", []byte(callbackPage(
			"Conexao nao concluida",
			"Os parametros do retorno OAuth nao foram recebidos corretamente.",
		)))
		return
	}

	if err := googleCalendarService.HandleCallback(code, state); err != nil {
		c.Data(http.StatusBadGateway, "text/html; charset=utf-8", []byte(callbackPage(
			"Conexao nao concluida",
			err.Error(),
		)))
		return
	}

	c.Data(http.StatusOK, "text/html; charset=utf-8", []byte(callbackPage(
		"Conta conectada",
		"A autorizacao foi concluida. A aba pode ser fechada e o painel Flutter pode ser atualizado.",
	)))
}

func GetGoogleEvents(c *gin.Context) {
	events, err := googleCalendarService.ListUpcomingEvents(10)
	if err != nil {
		c.JSON(http.StatusBadGateway, gin.H{
			"erro":    "Os eventos nao puderam ser carregados.",
			"detalhe": err.Error(),
		})
		return
	}

	c.JSON(http.StatusOK, events)
}

func callbackPage(title, message string) string {
	return `<!DOCTYPE html>
<html lang="pt-BR">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>` + title + `</title>
  <style>
    body {
      font-family: Roboto, Arial, sans-serif;
      background: linear-gradient(135deg, #f3e5f5, #ce93d8);
      color: #311b4f;
      margin: 0;
      min-height: 100vh;
      display: grid;
      place-items: center;
      padding: 24px;
    }
    main {
      background: white;
      width: min(560px, 100%);
      border-radius: 24px;
      padding: 32px;
      box-shadow: 0 18px 45px rgba(74, 20, 140, 0.15);
    }
    h1 {
      margin-top: 0;
    }
    p {
      line-height: 1.6;
    }
  </style>
</head>
<body>
  <main>
    <h1>` + title + `</h1>
    <p>` + message + `</p>
  </main>
</body>
</html>`
}
