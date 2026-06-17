package middleware

import (
	"crypto/hmac"
	"crypto/sha256"
	"encoding/base64"
	"encoding/json"
	"errors"
	"net/http"
	"os"
	"strings"
	"time"

	"trabalho_api/models"

	"github.com/gin-gonic/gin"
)

const currentUserKey = "current_user"

type tokenClaims struct {
	Sub   int    `json:"sub"`
	Nome  string `json:"nome"`
	Email string `json:"email"`
	Role  string `json:"role"`
	Exp   int64  `json:"exp"`
}

func GenerateToken(user models.User) (string, error) {
	header := map[string]string{
		"alg": "HS256",
		"typ": "JWT",
	}

	claims := tokenClaims{
		Sub:   user.ID,
		Nome:  user.Nome,
		Email: user.Email,
		Role:  user.Role,
		Exp:   time.Now().Add(8 * time.Hour).Unix(),
	}

	headerJSON, err := json.Marshal(header)
	if err != nil {
		return "", err
	}

	claimsJSON, err := json.Marshal(claims)
	if err != nil {
		return "", err
	}

	encodedHeader := base64.RawURLEncoding.EncodeToString(headerJSON)
	encodedClaims := base64.RawURLEncoding.EncodeToString(claimsJSON)
	unsignedToken := encodedHeader + "." + encodedClaims

	signature := sign(unsignedToken)
	return unsignedToken + "." + signature, nil
}

func AuthRequired() gin.HandlerFunc {
	return func(c *gin.Context) {
		token := bearerToken(c.GetHeader("Authorization"))
		if token == "" {
			c.JSON(http.StatusUnauthorized, gin.H{"erro": "Token de autenticacao nao foi informado."})
			c.Abort()
			return
		}

		user, err := ParseToken(token)
		if err != nil {
			c.JSON(http.StatusUnauthorized, gin.H{"erro": "Token de autenticacao invalido ou expirado."})
			c.Abort()
			return
		}

		c.Set(currentUserKey, user)
		c.Next()
	}
}

func RequireRole(allowedRoles ...string) gin.HandlerFunc {
	return func(c *gin.Context) {
		user, ok := CurrentUser(c)
		if !ok {
			c.JSON(http.StatusUnauthorized, gin.H{"erro": "Usuario autenticado nao foi identificado."})
			c.Abort()
			return
		}

		for _, role := range allowedRoles {
			if user.Role == role {
				c.Next()
				return
			}
		}

		c.JSON(http.StatusForbidden, gin.H{"erro": "Usuario sem permissao para esta operacao."})
		c.Abort()
	}
}

func CurrentUser(c *gin.Context) (models.User, bool) {
	value, exists := c.Get(currentUserKey)
	if !exists {
		return models.User{}, false
	}

	user, ok := value.(models.User)
	return user, ok
}

func ParseToken(rawToken string) (models.User, error) {
	parts := strings.Split(rawToken, ".")
	if len(parts) != 3 {
		return models.User{}, errors.New("token malformado")
	}

	unsignedToken := parts[0] + "." + parts[1]
	expectedSignature := sign(unsignedToken)
	if !hmac.Equal([]byte(expectedSignature), []byte(parts[2])) {
		return models.User{}, errors.New("assinatura invalida")
	}

	payload, err := base64.RawURLEncoding.DecodeString(parts[1])
	if err != nil {
		return models.User{}, err
	}

	var claims tokenClaims
	if err := json.Unmarshal(payload, &claims); err != nil {
		return models.User{}, err
	}

	if claims.Exp < time.Now().Unix() {
		return models.User{}, errors.New("token expirado")
	}

	if claims.Sub <= 0 || claims.Email == "" || claims.Role == "" {
		return models.User{}, errors.New("claims invalidas")
	}

	return models.User{
		ID:    claims.Sub,
		Nome:  claims.Nome,
		Email: claims.Email,
		Role:  claims.Role,
	}, nil
}

func bearerToken(header string) string {
	if header == "" {
		return ""
	}

	parts := strings.SplitN(header, " ", 2)
	if len(parts) != 2 || !strings.EqualFold(parts[0], "Bearer") {
		return ""
	}

	return strings.TrimSpace(parts[1])
}

func sign(value string) string {
	mac := hmac.New(sha256.New, []byte(jwtSecret()))
	mac.Write([]byte(value))
	return base64.RawURLEncoding.EncodeToString(mac.Sum(nil))
}

func jwtSecret() string {
	secret := os.Getenv("JWT_SECRET")
	if secret != "" {
		return secret
	}

	return "dev-secret-change-me"
}
