# Rayuwa - deployment

Blood Bank & Donor Management System (JSP / Servlet / MySQL),
packaged for a Docker host.

## What is here

| File | What it is |
|---|---|
| `Dockerfile` | Tomcat 11 + Java 21, serves the WAR at `/` |
| `rayuwa.war` | the built application, with its three jars inside |
| `DBUtil-for-server.java.txt` | DBUtil that reads DB credentials from environment variables |
| `db/rayuwa_full_demo.sql` | creates the database, all tables and demo data (local use) |
| `db/rayuwa_server.sql` | same tables and data, for a database that already exists |

## Database

The application reads its connection details from environment variables,
and falls back to a local MySQL when they are not set:

| Variable | Default |
|---|---|
| `DB_HOST` | `localhost` |
| `DB_PORT` | `3306` |
| `DB_NAME` | `rayuwa` |
| `DB_USER` | `root` |
| `DB_PASSWORD` | *(empty)* |

On your own computer: load `db/rayuwa_full_demo.sql`.

On a server where the database is created for you: connect to it, then load
`db/rayuwa_server.sql`.

## Accounts

The password of every account is `password123`.

| Role | Login |
|---|---|
| Admin | `admin@rayuwa.ne` |
| Hospital (HNN) | `hnn@rayuwa.ne` |
| Hospital (Maternité) | `maternite@rayuwa.ne` |
| Donor (Aïchatou) | `aichatou@mail.ne` |
| Donor (Ibrahim) | `ibrahim@mail.ne` |

Phone login also works (see users table for phone numbers).
