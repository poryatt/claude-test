<?php
declare(strict_types=1);

const TASKS_FILE = __DIR__ . '/../data/tasks.json';

function load_tasks(): array
{
    if (!is_file(TASKS_FILE)) {
        return [];
    }
    $data = json_decode((string) file_get_contents(TASKS_FILE), true);
    return is_array($data) ? $data : [];
}

function save_tasks(array $tasks): void
{
    file_put_contents(
        TASKS_FILE,
        json_encode(array_values($tasks), JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE),
        LOCK_EX
    );
}

function add_task(string $title): bool
{
    $title = trim($title);
    // strlen counts bytes (no mbstring needed); 800 bytes covers 200 chars of any script
    if ($title === '' || strlen($title) > 800) {
        return false;
    }
    $tasks = load_tasks();
    $tasks[] = [
        'id'      => bin2hex(random_bytes(4)),
        'title'   => $title,
        'done'    => false,
        'created' => date('Y-m-d H:i'),
    ];
    save_tasks($tasks);
    return true;
}

function toggle_task(string $id): void
{
    $tasks = load_tasks();
    foreach ($tasks as &$task) {
        if ($task['id'] === $id) {
            $task['done'] = !$task['done'];
        }
    }
    unset($task);
    save_tasks($tasks);
}

function delete_task(string $id): void
{
    save_tasks(array_filter(load_tasks(), fn($t) => $t['id'] !== $id));
}

// Escape output to prevent XSS
function e(string $text): string
{
    return htmlspecialchars($text, ENT_QUOTES, 'UTF-8');
}

// CSRF protection: one random token per session, checked on every POST
function csrf_token(): string
{
    if (empty($_SESSION['csrf'])) {
        $_SESSION['csrf'] = bin2hex(random_bytes(16));
    }
    return $_SESSION['csrf'];
}

function csrf_valid(?string $token): bool
{
    return is_string($token) && hash_equals($_SESSION['csrf'] ?? '', $token);
}
