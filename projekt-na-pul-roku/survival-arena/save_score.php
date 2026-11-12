<?php
$servername = "localhost";
$username = "root";
$password = "";
$dbname = "cambal";

// Připojení k databázi
$conn = new mysqli($servername, $username, $password, $dbname);
if ($conn->connect_error) {
    die("Chybné připojení: " . $conn->connect_error);
}

// Získání dat z POST požadavku
$jmeno = $_POST['jmeno'] ?? '';
$skore = $_POST['skore'] ?? 0;
$rezim = $_POST['rezim'] ?? 'endless';

if (!empty($jmeno) && $skore > 0) {
    $stmt = $conn->prepare("INSERT INTO vysledky (jmeno, skore, rezim) VALUES (?, ?, ?)");
    $stmt->bind_param("sis", $jmeno, $skore, $rezim);
    
    if ($stmt->execute()) {
        echo "Skóre úspěšně uloženo.";
    } else {
        echo "Chyba při ukládání: " . $stmt->error;
    }
    $stmt->close();
} else {
    echo "Neplatná data.";
}

$conn->close();
?>