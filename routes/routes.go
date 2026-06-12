package routes

import (
    "trabalho_api/controllers"

    "github.com/gin-gonic/gin"
)

func SetupRoutes(router *gin.Engine) {

	router.GET("/tarefas", controllers.GetTasks)

	router.GET("/tarefas/:id", controllers.GetTaskByID)

	router.POST("/tarefas", controllers.CreateTask)

	router.PUT("/tarefas/:id", controllers.UpdateTask)

	router.DELETE("/tarefas/:id", controllers.DeleteTask)

}