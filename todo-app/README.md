# Todo App

A tiny todo list in plain PHP and HTML. No database: tasks are stored in `data/tasks.json`.

## Structure

```
todo-app/
├── index.php             page + request handling
├── includes/functions.php  storage, escaping, CSRF helpers
├── css/style.css         styles
└── data/                 tasks.json is created here on first use
```

## Run

```
cd todo-app
php -S localhost:8000
```

Then open http://localhost:8000

## Notes

- Output is escaped with `htmlspecialchars` (XSS) and every POST needs a CSRF token.
- Forms use Post/Redirect/Get, so refreshing the page does not resubmit.
- `data/` must be writable by the web server.
