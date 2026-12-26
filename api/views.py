import json

from django.http import HttpResponse, JsonResponse
from django.views.decorators.csrf import csrf_exempt
from django.views.decorators.http import require_GET, require_http_methods

from .models import Task


@require_GET
def index(request):
    """Small landing endpoint describing the API."""
    return JsonResponse(
        {
            "name": "Tasks API",
            "endpoints": {
                "GET /api/tasks/": "List all tasks",
                "POST /api/tasks/": "Create a task",
                "GET /api/tasks/<id>/": "Get a task",
                "PUT /api/tasks/<id>/": "Replace a task",
                "PATCH /api/tasks/<id>/": "Update a task",
                "DELETE /api/tasks/<id>/": "Delete a task",
            },
        }
    )


def _parse_json(request):
    try:
        data = json.loads(request.body or b"{}")
    except (json.JSONDecodeError, UnicodeDecodeError):
        return None, JsonResponse({"error": "Invalid JSON body"}, status=400)
    if not isinstance(data, dict):
        return None, JsonResponse({"error": "JSON body must be an object"}, status=400)
    return data, None


def _validate_task_data(data, partial=False):
    errors = {}
    cleaned = {}

    if "title" in data:
        title = data["title"]
        if not isinstance(title, str) or not title.strip():
            errors["title"] = "title must be a non-empty string"
        elif len(title.strip()) > 200:
            errors["title"] = "title must be at most 200 characters"
        else:
            cleaned["title"] = title.strip()
    elif not partial:
        errors["title"] = "title is required"

    if "description" in data:
        description = data["description"]
        if not isinstance(description, str):
            errors["description"] = "description must be a string"
        else:
            cleaned["description"] = description

    if "completed" in data:
        completed = data["completed"]
        if not isinstance(completed, bool):
            errors["completed"] = "completed must be a boolean"
        else:
            cleaned["completed"] = completed

    return cleaned, errors


@csrf_exempt
@require_http_methods(["GET", "POST"])
def task_list(request):
    if request.method == "GET":
        tasks = [task.to_dict() for task in Task.objects.all()]
        return JsonResponse({"count": len(tasks), "results": tasks})

    data, error = _parse_json(request)
    if error:
        return error

    cleaned, errors = _validate_task_data(data)
    if errors:
        return JsonResponse({"errors": errors}, status=400)

    task = Task.objects.create(**cleaned)
    return JsonResponse(task.to_dict(), status=201)


@csrf_exempt
@require_http_methods(["GET", "PUT", "PATCH", "DELETE"])
def task_detail(request, pk):
    try:
        task = Task.objects.get(pk=pk)
    except Task.DoesNotExist:
        return JsonResponse({"error": "Task not found"}, status=404)

    if request.method == "GET":
        return JsonResponse(task.to_dict())

    if request.method == "DELETE":
        task.delete()
        return HttpResponse(status=204)

    data, error = _parse_json(request)
    if error:
        return error

    partial = request.method == "PATCH"
    cleaned, errors = _validate_task_data(data, partial=partial)
    if errors:
        return JsonResponse({"errors": errors}, status=400)

    for field, value in cleaned.items():
        setattr(task, field, value)
    task.save()
    return JsonResponse(task.to_dict())
