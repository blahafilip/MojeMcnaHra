<?php
$servername = "localhost";
$username = "root";
$password = "";
$dbname = "cambal";

$conn = new mysqli($servername, $username, $password, $dbname);
$result = $conn->query("SELECT jmeno, skore, rezim, vytvoreno FROM vysledky ORDER BY skore DESC LIMIT 10");
?>
<!DOCTYPE html>
<html lang="cs">
<head>
    <meta charset="UTF-8">
    <title>Survival Arena - Žebříček</title>
    <style>
        body { font-family: Arial, sans-serif; background: #21252b; color: #abb2bf; text-align: center; padding: 50px; }
        table { margin: 0 auto; border-collapse: collapse; width: 600px; background: #282c34; }
        th, td { padding: 12px; border: 1px solid #3e4451; }
        th { background: #61afef; color: #21252b; }
    </style>
</head>
<body>
    <h1>Top 10 hráčů - Survival Arena</h1>
    <table>
        <tr>
            <th>Jméno</th>
            <th>Skóre</th>
            <th>Režim</th>
            <th>Datum</th>
        </tr>
        <?php while($row = $result->fetch_assoc()): ?>
        <tr>
            <td><?= htmlspecialchars($row['jmeno']) ?></td>
            <td><?= $row['skore'] ?></td>
            <td><?= htmlspecialchars($row['rezim']) ?></td>
            <td><?= $row['vytvoreno'] ?></td>
        </tr>
        <?php endwhile; ?>
    </table>
</body>
</html>
<?php $conn->close(); ?>