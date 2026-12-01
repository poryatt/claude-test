<?php /* TODO(skeleton): POST handling and page markup, filled in chunk by chunk */ ?>
<?php
declare(strict_types=1);
session_start();
require __DIR__ . '/includes/functions.php';

if ($_SERVER['REQUEST_METHOD'] === 'POST' && csrf_valid($_POST['csrf'] ?? null)) {
    $id = (string) ($_POST['id'] ?? '');
    switch ($_POST['action'] ?? '') {
        case 'add':    add_task((string) ($_POST['title'] ?? '')); break;
        case 'toggle': toggle_task($id); break;
        case 'delete': delete_task($id); break;
    }
    header('Location: index.php'); // Post/Redirect/Get: no resubmit on refresh
    exit;
}

$tasks = load_tasks();
$remaining = count(array_filter($tasks, fn($t) => !$t['done']));
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Todo App</title>
    <link rel="stylesheet" href="css/style.css">
</head>
<body>
<main class="card">
    <h1>Todo List</h1>
    <form method="post" class="add-form">
        <input type="hidden" name="csrf" value="<?= e(csrf_token()) ?>">
        <input type="hidden" name="action" value="add">
        <input type="text" name="title" maxlength="200" placeholder="New task..." required>
        <button type="submit">Add</button>
    </form>
