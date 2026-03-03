<?php
// backend/api/medicines/read.php
header("Access-Control-Allow-Origin: *");
header("Content-Type: application/json; charset=UTF-8");

include_once '../../config/database.php';

$database = new Database();
$db = $database->getConnection();

// Expecting userId as a query parameter: ?userId=xyz
$userId = isset($_GET['userId']) ? $_GET['userId'] : die();

$query = "SELECT * FROM medicines WHERE user_id = ?";
$stmt = $db->prepare($query);
$stmt->bindParam(1, $userId);
$stmt->execute();
$num = $stmt->rowCount();

if($num > 0){
    $medicines_arr = array();
    $medicines_arr["records"] = array();

    while ($row = $stmt->fetch(PDO::FETCH_ASSOC)){
        extract($row);
        
        // Decode JSON fields for the response
        $times_decoded = json_decode($times);
        $days_decoded = json_decode($days_of_week);

        $medicine_item = array(
            "id" => $id,
            "userId" => $user_id,
            "name" => $name,
            "dosage" => $dosage,
            "times" => $times_decoded,
            "daysOfWeek" => $days_decoded,
            "isSerious" => (bool)$is_serious,
            "instructions" => $instructions,
            "preReminderMinutes" => $pre_reminder_minutes, // mapped from DB column to JSON key
            "currentInventory" => $current_inventory,
            "refillThreshold" => $refill_threshold
        );

        array_push($medicines_arr["records"], $medicine_item);
    }

    http_response_code(200);
    echo json_encode($medicines_arr);
} else {
    http_response_code(404);
    echo json_encode(array("message" => "No medicines found."));
}
?>
