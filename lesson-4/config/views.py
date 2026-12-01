from django.db import connection
from django.http import HttpResponse


def home(request):
    with connection.cursor() as cursor:
        cursor.execute("SELECT 1")
        cursor.fetchone()

    return HttpResponse(
        "<!doctype html><html lang='uk'><meta charset='utf-8'>"
        "<title>Docker Homework</title>"
        "<h1>Django + PostgreSQL + Nginx</h1>"
        "<p>Django працює. Підключення до PostgreSQL успішне.</p></html>"
    )
