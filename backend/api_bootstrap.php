<?php
header("Content-Type: application/json");

function send_json($success, $message, $data = null, $status_code = 200) {
    http_response_code($status_code);
    echo json_encode([
        "success" => $success,
        "message" => $message,
        "data" => $data
    ]);
    exit;
}

function require_method($method) {
    if ($_SERVER["REQUEST_METHOD"] !== $method) {
        send_json(false, "Method not allowed", null, 405);
    }
}

function get_json_body() {
    $raw = file_get_contents("php://input");
    $payload = json_decode($raw, true);
    if (!is_array($payload)) {
        send_json(false, "Invalid JSON payload", null, 400);
    }
    return $payload;
}

function require_env($key) {
    $value = getenv($key);
    if ($value === false || trim($value) === "") {
        send_json(false, "Server configuration missing: " . $key, null, 500);
    }
    return $value;
}

function get_header_value($name) {
    if (function_exists("getallheaders")) {
        $headers = getallheaders();
        foreach ($headers as $key => $value) {
            if (strtolower($key) === strtolower($name)) {
                return $value;
            }
        }
    }
    $serverKey = "HTTP_" . strtoupper(str_replace("-", "_", $name));
    return isset($_SERVER[$serverKey]) ? $_SERVER[$serverKey] : null;
}

function require_api_key_if_configured() {
    $expected = getenv("APP_API_KEY");
    if ($expected === false || trim($expected) === "") {
        return;
    }

    $provided = get_header_value("X-APP-API-KEY");
    if (!$provided || !hash_equals($expected, $provided)) {
        send_json(false, "Unauthorized", null, 401);
    }
}

function is_valid_email_or_empty($value) {
    if ($value === null || trim($value) === "") {
        return true;
    }
    return filter_var($value, FILTER_VALIDATE_EMAIL) !== false;
}

function db_connect() {
    $server = require_env("DB_HOST");
    $user = require_env("DB_USER");
    $pass = require_env("DB_PASS");
    $dbName = require_env("DB_NAME");

    $conn = new mysqli($server, $user, $pass, $dbName);
    if ($conn->connect_error) {
        send_json(false, "Database connection failed", null, 500);
    }
    return $conn;
}

function ensure_permits_table($conn) {
    $createSql = "CREATE TABLE IF NOT EXISTS permits (
        id INT AUTO_INCREMENT PRIMARY KEY,
        status VARCHAR(32) NOT NULL DEFAULT 'draft',
        approval_email VARCHAR(255) NULL,
        work_to_perform VARCHAR(255) NULL,
        side_a_json JSON NOT NULL,
        side_b_json JSON NOT NULL,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
    )";

    if (!$conn->query($createSql)) {
        $conn->close();
        send_json(false, "Failed to initialize permits table", null, 500);
    }
}
?>
