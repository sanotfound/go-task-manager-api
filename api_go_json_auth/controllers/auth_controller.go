package controllers

import (
	"net/http"
	"strings"

	"trabalho_api/middleware"
	"trabalho_api/models"

	"github.com/gin-gonic/gin"
	"golang.org/x/crypto/bcrypt"
)

func Login(c *gin.Context) {
	var request models.LoginRequest
	if err := c.ShouldBindJSON(&request); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"erro": "O corpo JSON e invalido."})
		return
	}

	request.Email = strings.TrimSpace(strings.ToLower(request.Email))
	if request.Email == "" || request.Senha == "" {
		c.JSON(http.StatusBadRequest, gin.H{"erro": "Email e senha devem ser informados."})
		return
	}

	usuario, encontrado, err := buscarUsuarioPorEmail(request.Email)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"erro": "Os usuarios nao puderam ser carregados."})
		return
	}

	if !encontrado || bcrypt.CompareHashAndPassword([]byte(usuario.SenhaHash), []byte(request.Senha)) != nil {
		c.JSON(http.StatusUnauthorized, gin.H{"erro": "Email ou senha invalidos."})
		return
	}

	token, err := middleware.GenerateToken(usuario)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"erro": "O token de autenticacao nao pôde ser gerado."})
		return
	}

	c.JSON(http.StatusOK, models.LoginResponse{
		Token: token,
		User:  usuario.Public(),
	})
}

func Me(c *gin.Context) {
	usuario, ok := middleware.CurrentUser(c)
	if !ok {
		c.JSON(http.StatusUnauthorized, gin.H{"erro": "Usuario autenticado nao foi identificado."})
		return
	}

	c.JSON(http.StatusOK, usuario.Public())
}
