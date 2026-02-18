<?php
require_once __DIR__ . "/api_bootstrap.php";

require_method("POST");
require_api_key_if_configured();
$payload = get_json_body();

$sideA = isset($payload["sideA"]) ? $payload["sideA"] : null;
$sideB = isset($payload["sideB"]) ? $payload["sideB"] : null;
$status = isset($payload["status"]) ? $payload["status"] : "submitted";
$approvalEmail = isset($payload["approvalEmail"]) ? $payload["approvalEmail"] : null;
$allowedStatus = ["draft", "submitted"];

if (!$sideA || !$sideB) {
    send_json(false, "Missing sideA or sideB data", null, 400);
}
if (!in_array($status, $allowedStatus, true)) {
    send_json(false, "New permits can only be draft or submitted", null, 400);
}
if (!is_valid_email_or_empty($approvalEmail)) {
    send_json(false, "approvalEmail must be a valid email", null, 400);
}

$workToPerform = isset($sideA["workToPerform"]) ? trim($sideA["workToPerform"]) : "";
$entrySupervisor = isset($sideA["entrySupervisor"]) ? trim($sideA["entrySupervisor"]) : "";
$entrant = isset($sideA["entrant"]) ? trim($sideA["entrant"]) : "";
$attendant = isset($sideA["attendant"]) ? trim($sideA["attendant"]) : "";

if ($workToPerform === "" || $entrySupervisor === "" || $entrant === "" || $attendant === "") {
    send_json(false, "Required Side A fields are missing", null, 400);
}

$conn = db_connect();
ensure_permits_table($conn);

$sideAJson = json_encode($sideA);
$sideBJson = json_encode($sideB);

$stmt = $conn->prepare(
    "INSERT INTO permits (status, approval_email, work_to_perform, side_a_json, side_b_json)
     VALUES (?, ?, ?, ?, ?)"
);
if (!$stmt) {
    $conn->close();
    send_json(false, "Failed to prepare insert", null, 500);
}

$stmt->bind_param("sssss", $status, $approvalEmail, $workToPerform, $sideAJson, $sideBJson);

if (!$stmt->execute()) {
    $error = $stmt->error;
    $stmt->close();
    $conn->close();
    send_json(false, "Insert failed: " . $error, null, 500);
}

$newId = $stmt->insert_id;
$stmt->close();

$select = $conn->prepare("SELECT id, status, approval_email, work_to_perform, side_a_json, side_b_json, created_at FROM permits WHERE id = ?");
$select->bind_param("i", $newId);
$select->execute();
$result = $select->get_result();
$row = $result ? $result->fetch_assoc() : null;
$select->close();
$conn->close();

if (!$row) {
    send_json(false, "Permit created but could not load record", null, 500);
}

$data = [
    "id" => intval($row["id"]),
    "status" => $row["status"],
    "approvalEmail" => $row["approval_email"],
    "createdAt" => $row["created_at"],
    "sideA" => json_decode($row["side_a_json"], true),
    "sideB" => json_decode($row["side_b_json"], true)
];

send_json(true, "Permit created successfully", $data, 201);
?>
