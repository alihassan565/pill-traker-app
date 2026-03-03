<?php
// backend/api/auth/login.php
header("Access-Control-Allow-Origin: *");
header("Content-Type: application/json; charset=UTF-8");
header("Access-Control-Allow-Methods: POST");
header("Access-Control-Max-Age: 3600");
header("Access-Control-Allow-Headers: Content-Type, Access-Control-Allow-Headers, Authorization, X-Requested-With");

include_once '../../config/database.php';

$database = new Database();
$db = $database->getConnection();

$data = json_decode(file_get_contents("php://input"));

// This is a simplified login. In Firestore apps, 'login' is often just fetching the user profile 
// by UID after Firebase Auth handles the actual credential verification on the client.
// Or if you are moving OFF Firebase Auth, you'd need password hashing verification here.
// Assuming we are just fetching the user by UID for now (Migration style):

if(!empty($data->uid)){
    $query = "SELECT * FROM users WHERE uid = ? LIMIT 0,1";
    $stmt = $db->prepare( $query );
    $stmt->bindParam(1, $data->uid);
    $stmt->execute();
    $num = $stmt->rowCount();

    if($num > 0){
        $row = $stmt->fetch(PDO::FETCH_ASSOC);
        http_response_code(200);
        echo json_encode($row);
    } else {
        http_response_code(404);
        echo json_encode(array("message" => "User not found."));
    }
} else {
    http_response_code(400);
    echo json_encode(array("message" => "Missing UID."));
}
?>
