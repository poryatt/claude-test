<?php
// TODO(skeleton): storage + helpers, filled in chunk by chunk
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
