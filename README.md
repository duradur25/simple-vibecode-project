# Simple Django Tasks API

A small JSON CRUD API built with plain Django (no extra dependencies).

## Run

```powershell
python manage.py migrate
python manage.py runserver
```

The API is at `http://127.0.0.1:8000/api/`.

## Endpoints

| Method | URL | Description |
|---|---|---|
| GET | `/api/` | API info |
| GET | `/api/tasks/` | List all tasks |
| POST | `/api/tasks/` | Create a task |
| GET | `/api/tasks/<id>/` | Get one task |
| PUT | `/api/tasks/<id>/` | Replace a task (`title` required) |
| PATCH | `/api/tasks/<id>/` | Partially update a task |
| DELETE | `/api/tasks/<id>/` | Delete a task |

Task fields: `title` (required, max 200 chars), `description` (string, optional), `completed` (boolean, optional).

## Example requests (PowerShell)

```powershell
$base = "http://127.0.0.1:8000/api"

# Create
$body = @{ title = "Buy milk"; description = "2 liters" } | ConvertTo-Json
Invoke-RestMethod -Method Post -Uri "$base/tasks/" -ContentType "application/json" -Body $body

# List (or just open $base/tasks/ in a browser)
Invoke-RestMethod "$base/tasks/"

# Get one
Invoke-RestMethod "$base/tasks/1/"

# Update (partial)
Invoke-RestMethod -Method Patch -Uri "$base/tasks/1/" -ContentType "application/json" -Body '{"completed": true}'

# Delete
Invoke-RestMethod -Method Delete -Uri "$base/tasks/1/"
```

Error responses (4xx) make `Invoke-RestMethod` throw; run `.\manual_test.ps1` to see the status codes and error bodies for every case.

## Tests

Automated tests:

```powershell
python manage.py test
```

Manual test walkthrough (start `runserver` in another terminal first):

```powershell
powershell -ExecutionPolicy Bypass -File .\manual_test.ps1
```
