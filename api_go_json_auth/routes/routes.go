package routes

import (
	"trabalho_api/controllers"
	"trabalho_api/middleware"
	"trabalho_api/models"

	"github.com/gin-gonic/gin"
)

func SetupRoutes(router *gin.Engine) {
	router.POST("/auth/login", controllers.Login)

	router.GET("/google/auth/callback", controllers.HandleGoogleCallback)

	protected := router.Group("")
	protected.Use(middleware.AuthRequired())
	{
		protected.GET("/auth/me", controllers.Me)

		protected.GET("/tarefas", controllers.GetTasks)
		protected.GET("/tarefas/:id", controllers.GetTaskByID)
		protected.PUT("/tarefas/:id", controllers.UpdateTask)

		professor := protected.Group("")
		professor.Use(middleware.RequireRole(models.RoleProfessor))
		{
			professor.POST("/tarefas", controllers.CreateTask)
			professor.DELETE("/tarefas/:id", controllers.DeleteTask)
			professor.GET("/google/auth/url", controllers.GetGoogleAuthURL)
			professor.POST("/google/sync", controllers.SyncGoogleTasks)
		}

		protected.GET("/google/status", controllers.GetGoogleStatus)
		protected.GET("/google/events", controllers.GetGoogleEvents)
	}
}
