<?php
require_once __DIR__ . "/api_bootstrap.php";

require_method("POST");
require_api_key_if_configured();
$payload = get_json_body();

$id = isset($payload["id"]) ? intval($payload["id"]) : 0;
$status = isset($payload["status"]) ? $payload["status"] : null;
$approvalEmail = isset($payload["approvalEmail"]) ? $payload["approvalEmail"] : null;
$allowedStatus = ["draft", "submitted", "approved", "closed", "cancelled"];

if ($id <= 0) {
    send_json(false, "Missing permit id", null, 400);
}
if (!$status || !in_array($status, $allowedStatus, true)) {
    send_json(false, "Invalid status", null, 400);
}
if (($status === "submitted" || $status === "approved") && !is_valid_email_or_empty($approvalEmail)) {
    send_json(false, "Approver email is required and must be valid", null, 400);
}
if (($status === "submitted" || $status === "approved") && (!$approvalEmail || trim($approvalEmail) === "")) {
    send_json(false, "Approver email is required for submitted/approved status", null, 400);
}

$conn = db_connect();
ensure_permits_table($conn);

$currentStmt = $conn->prepare("SELECT status FROM permits WHERE id = ?");
if (!$currentStmt) {
    $conn->close();
    send_json(false, "Failed to prepare lookup", null, 500);
}
$currentStmt->bind_param("i", $id);
$currentStmt->execute();
$currentResult = $currentStmt->get_result();
$currentRow = $currentResult ? $currentResult->fetch_assoc() : null;
$currentStmt->close();

if (!$currentRow) {
    $conn->close();
    send_json(false, "Permit not found", null, 404);
}

$currentStatus = $currentRow["status"];
$allowedTransitions = [
    "draft" => ["submitted", "cancelled"],
    "submitted" => ["approved", "cancelled"],
    "approved" => ["closed"],
    "closed" => [],
    "cancelled" => []
];

if (!isset($allowedTransitions[$currentStatus]) || !in_array($status, $allowedTransitions[$currentStatus], true)) {
    $conn->close();
    send_json(false, "Invalid status transition from {$currentStatus} to {$status}", null, 409);
}

$stmt = $conn->prepare("UPDATE permits SET status = ?, approval_email = ? WHERE id = ?");
if (!$stmt) {
    $conn->close();
    send_json(false, "Failed to prepare update", null, 500);
}
$stmt->bind_param("ssi", $status, $approvalEmail, $id);
if (!$stmt->execute()) {
    $error = $stmt->error;
    $stmt->close();
    $conn->close();
    send_json(false, "Update failed: " . $error, null, 500);
}
$stmt->close();

$select = $conn->prepare("SELECT id, status, created_at, work_to_perform FROM permits WHERE id = ?");
$select->bind_param("i", $id);
$select->execute();
$result = $select->get_result();
$row = $result ? $result->fetch_assoc() : null;
$select->close();
$conn->close();

if (!$row) {
    send_json(false, "Permit not found", null, 404);
}

$data = [
    "id" => intval($row["id"]),
    "status" => $row["status"],
    "createdAt" => $row["created_at"],
    "workToPerform" => $row["work_to_perform"]
];
send_json(true, "Permit updated", $data);
?>
