<?php
require_once __DIR__ . "/api_bootstrap.php";

require_method("GET");
require_api_key_if_configured();

$id = isset($_GET["id"]) ? intval($_GET["id"]) : 0;
if ($id <= 0) {
    send_json(false, "Missing permit id", null, 400);
}

$conn = db_connect();
ensure_permits_table($conn);

$stmt = $conn->prepare(
    "SELECT id, status, approval_email, work_to_perform, side_a_json, side_b_json, created_at
     FROM permits
     WHERE id = ?"
);
if (!$stmt) {
    $conn->close();
    send_json(false, "Failed to prepare query", null, 500);
}

$stmt->bind_param("i", $id);
$stmt->execute();
$result = $stmt->get_result();
$row = $result ? $result->fetch_assoc() : null;
$stmt->close();
$conn->close();

if (!$row) {
    send_json(false, "Permit not found", null, 404);
}

$data = [
    "id" => intval($row["id"]),
    "status" => $row["status"],
    "approvalEmail" => $row["approval_email"],
    "createdAt" => $row["created_at"],
    "sideA" => json_decode($row["side_a_json"], true),
    "sideB" => json_decode($row["side_b_json"], true)
];

send_json(true, "Permit loaded", $data);
?>
