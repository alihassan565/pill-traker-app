<?php
// backend/config/database.php

class Database {
    private $host = "localhost";
    private $db_name = "chaudhar_Ali";
    private $username = "chaudhar_a";
    private $password = "qwertyuiop1234567890";
    public $conn;

    public function getConnection() {
        $this->conn = null;

        try {
            $this->conn = new PDO("mysql:host=" . $this->host . ";dbname=" . $this->db_name, $this->username, $this->password);
            $this->conn->exec("set names utf8mb4");
            $this->conn->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);
        } catch(PDOException $exception) {
            // For production, log this error instead of echoing
            echo "Connection error: " . $exception->getMessage();
        }

        return $this->conn;
    }
}
?>
