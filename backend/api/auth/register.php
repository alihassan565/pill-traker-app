<?php
// backend/api/auth/register.php
header("Access-Control-Allow-Origin: *");
header("Content-Type: application/json; charset=UTF-8");
header("Access-Control-Allow-Methods: POST");
header("Access-Control-Max-Age: 3600");
header("Access-Control-Allow-Headers: Content-Type, Access-Control-Allow-Headers, Authorization, X-Requested-With");

include_once '../../config/database.php';

$database = new Database();
$db = $database->getConnection();

$data = json_decode(file_get_contents("php://input"));

if(
    !empty($data->uid) &&
    !empty($data->email)
){
    // In a real scenario, you would insert into the 'users' table here.
    // For now, this is a skeleton.
    
    $query = "INSERT INTO users SET uid=:uid, email=:email, first_name=:first_name, last_name=:last_name";
    
    $stmt = $db->prepare($query);
    
    // bind values
    $stmt->bindParam(":uid", $data->uid);
    $stmt->bindParam(":email", $data->email);
    $stmt->bindParam(":first_name", $data->firstName);
    $stmt->bindParam(":last_name", $data->lastName);
    
    if($stmt->execute()){
        http_response_code(201);
        echo json_encode(array("message" => "User was created."));
    } else{
        http_response_code(503);
        echo json_encode(array("message" => "Unable to create user."));
    }
} else {
    http_response_code(400);
    echo json_encode(array("message" => "Unable to create user. Data is incomplete."));
}
?>
