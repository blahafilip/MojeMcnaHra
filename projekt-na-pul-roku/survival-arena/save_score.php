<?php
$servername = "localhost";
$username = "root";
$password = "";
$dbname = "cambal";

// Získání dat z POST požadavku
$jmeno = $_POST['jmeno'] ?? '';
$skore = filter_input(INPUT_POST, 'skore', FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
$rezim = $_POST['rezim'] ?? 'endless';

if (!is_string($jmeno) || trim($jmeno) === '' || $skore === null || $skore === false
    || !in_array($rezim, ['endless', 'campaign'], true)) {
    http_response_code(400);
    exit("Neplatná data.");
}

mysqli_report(MYSQLI_REPORT_ERROR | MYSQLI_REPORT_STRICT);
try {
    $conn = new mysqli($servername, $username, $password, $dbname);
    $stmt = $conn->prepare("INSERT INTO vysledky (jmeno, skore, rezim) VALUES (?, ?, ?)");
    $stmt->bind_param("sis", $jmeno, $skore, $rezim);
    $stmt->execute();
    $stmt->close();
    $conn->close();
    echo "Skóre úspěšně uloženo.";
} catch (mysqli_sql_exception $error) {
    error_log($error->getMessage());
    http_response_code(500);
    echo "Chyba při ukládání.";
}
