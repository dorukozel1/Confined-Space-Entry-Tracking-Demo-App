<?php
require_once __DIR__ . "/api_bootstrap.php";

require_method("GET");
require_api_key_if_configured();

$conn = db_connect();
if (!$conn->query("SHOW TABLES LIKE 'permits'")) {
    $conn->close();
    send_json(false, "Unable to verify permits table", null, 500);
}

$checkResult = $conn->query("SHOW TABLES LIKE 'permits'");
if (!$checkResult || $checkResult->num_rows === 0) {
    $conn->close();
    send_json(true, "No permits table found yet", []);
}

$sql = "SELECT id, status, created_at, work_to_perform FROM permits ORDER BY created_at DESC";
$result = $conn->query($sql);
if (!$result) {
    $error = $conn->error;
    $conn->close();
    send_json(false, "Query failed: " . $error, null, 500);
}

$rows = [];
while ($row = $result->fetch_assoc()) {
    $rows[] = [
        "id" => intval($row["id"]),
        "status" => $row["status"],
        "createdAt" => $row["created_at"],
        "workToPerform" => $row["work_to_perform"]
    ];
}

$conn->close();
send_json(true, "Permits loaded", $rows);
?>
