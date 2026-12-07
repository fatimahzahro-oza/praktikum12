
<?php
require_once 'config.php';

header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type');

$method = $_SERVER['REQUEST_METHOD'];

if ($method === 'OPTIONS') {
    http_response_code(204);
    exit;
}

try {
    $pdo = database();

    switch ($method) {

        // Menampilkan data mahasiswa
        case 'GET':
            $stmt = $pdo->query(
                "SELECT * FROM mahasiswa ORDER BY id DESC"
            );
            echo json_encode($stmt->fetchAll());
            break;

        // Menambah dan mengedit data mahasiswa
        case 'POST':
        case 'PUT':
            $data = json_decode(
                file_get_contents('php://input'), true
            );

            $nim = trim($data['nim'] ?? '');
            $nama = trim($data['nama'] ?? '');
            $prodi = trim($data['prodi'] ?? '');
            $fakultas = trim($data['fakultas'] ?? '');
            $angkatan = $data['angkatan'] ?? '';
            $gambar = trim($data['gambar_url'] ?? '');

            if (
                $nim === '' || $nama === '' ||
                $prodi === '' || $fakultas === '' ||
                !preg_match('/^\d{4}$/', (string)$angkatan) ||
                $angkatan < 1901 || $angkatan > 2155
            ) {
                http_response_code(400);
                echo json_encode([
                    'message' => 'Data mahasiswa tidak valid'
                ]);
                break;
            }

            if ($method === 'POST') {
                $sql = "INSERT INTO mahasiswa
                    (nim, nama, prodi, fakultas, angkatan, gambar_url)
                    VALUES (?, ?, ?, ?, ?, ?)";

                $stmt = $pdo->prepare($sql);
                $stmt->execute([
                    $nim, $nama, $prodi,
                    $fakultas, $angkatan, $gambar
                ]);

                http_response_code(201);
                echo json_encode([
                    'message' => 'Mahasiswa berhasil ditambahkan'
                ]);

            } else {
                $id = (int)($_GET['id'] ?? $data['id'] ?? 0);

                if ($id <= 0) {
                    http_response_code(400);
                    echo json_encode([
                        'message' => 'ID tidak valid'
                    ]);
                    break;
                }

                $sql = "UPDATE mahasiswa SET
                    nim=?, nama=?, prodi=?, fakultas=?,
                    angkatan=?, gambar_url=?
                    WHERE id=?";

                $stmt = $pdo->prepare($sql);
                $stmt->execute([
                    $nim, $nama, $prodi,
                    $fakultas, $angkatan, $gambar, $id
                ]);

                echo json_encode([
                    'message' => 'Data mahasiswa diperbarui'
                ]);
            }
            break;

        // Menghapus data mahasiswa
        case 'DELETE':
            $id = (int)($_GET['id'] ?? 0);

            if ($id <= 0) {
                http_response_code(400);
                echo json_encode([
                    'message' => 'ID tidak valid'
                ]);
                break;
            }

            $stmt = $pdo->prepare(
                "DELETE FROM mahasiswa WHERE id=?"
            );
            $stmt->execute([$id]);

            if ($stmt->rowCount() === 0) {
                http_response_code(404);
                echo json_encode([
                    'message' => 'Mahasiswa tidak ditemukan'
                ]);
                break;
            }

            echo json_encode([
                'message' => 'Mahasiswa berhasil dihapus'
            ]);
            break;

        default:
            http_response_code(405);
            echo json_encode([
                'message' => 'Method tidak diizinkan'
            ]);
    }

} catch (PDOException $e) {
    if ($e->getCode() === '23000') {
        http_response_code(409);
        echo json_encode([
            'message' => 'NIM sudah digunakan atau data tidak valid'
        ]);
    } else {
        http_response_code(500);
        echo json_encode([
            'message' => 'Terjadi kesalahan database'
        ]);
    }
}
?>
