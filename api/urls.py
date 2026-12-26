from django.urls import path

from . import views

urlpatterns = [
    path("", views.index, name="api-index"),
    path("tasks/", views.task_list, name="task-list"),
    path("tasks/<int:pk>/", views.task_detail, name="task-detail"),
]
