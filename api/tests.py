import json

from django.test import TestCase

from .models import Task


class TaskApiTests(TestCase):
    def setUp(self):
        self.task = Task.objects.create(title="Write tests", description="Cover the API")

    def test_list_tasks(self):
        response = self.client.get("/api/tasks/")
        self.assertEqual(response.status_code, 200)
        body = response.json()
        self.assertEqual(body["count"], 1)
        self.assertEqual(body["results"][0]["title"], "Write tests")

    def test_create_task(self):
        response = self.client.post(
            "/api/tasks/",
            data=json.dumps({"title": "  New task  ", "description": "Details"}),
            content_type="application/json",
        )
        self.assertEqual(response.status_code, 201)
        body = response.json()
        self.assertEqual(body["title"], "New task")
        self.assertFalse(body["completed"])
        self.assertEqual(Task.objects.count(), 2)

    def test_create_requires_title(self):
        response = self.client.post(
            "/api/tasks/",
            data=json.dumps({"description": "No title"}),
            content_type="application/json",
        )
        self.assertEqual(response.status_code, 400)
        self.assertIn("title", response.json()["errors"])

    def test_create_rejects_invalid_json(self):
        response = self.client.post("/api/tasks/", data="{bad", content_type="application/json")
        self.assertEqual(response.status_code, 400)

    def test_create_rejects_wrong_types(self):
        response = self.client.post(
            "/api/tasks/",
            data=json.dumps({"title": "X", "completed": "yes"}),
            content_type="application/json",
        )
        self.assertEqual(response.status_code, 400)
        self.assertIn("completed", response.json()["errors"])

    def test_get_task(self):
        response = self.client.get(f"/api/tasks/{self.task.id}/")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()["id"], self.task.id)

    def test_get_missing_task_returns_404(self):
        response = self.client.get("/api/tasks/9999/")
        self.assertEqual(response.status_code, 404)

    def test_patch_task(self):
        response = self.client.patch(
            f"/api/tasks/{self.task.id}/",
            data=json.dumps({"completed": True}),
            content_type="application/json",
        )
        self.assertEqual(response.status_code, 200)
        self.assertTrue(response.json()["completed"])
        self.task.refresh_from_db()
        self.assertTrue(self.task.completed)

    def test_put_task_requires_title(self):
        response = self.client.put(
            f"/api/tasks/{self.task.id}/",
            data=json.dumps({"completed": True}),
            content_type="application/json",
        )
        self.assertEqual(response.status_code, 400)
        self.assertIn("title", response.json()["errors"])

    def test_delete_task(self):
        response = self.client.delete(f"/api/tasks/{self.task.id}/")
        self.assertEqual(response.status_code, 204)
        self.assertFalse(Task.objects.filter(pk=self.task.id).exists())

    def test_method_not_allowed(self):
        response = self.client.delete("/api/tasks/")
        self.assertEqual(response.status_code, 405)
