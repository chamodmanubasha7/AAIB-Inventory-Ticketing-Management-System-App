<?php

namespace App\Database\Migrations;

use CodeIgniter\Database\Migration;

/** Mobile application: one row for each phone that is signed in, and the delivery state of push messages. */
class AddMobileAccess extends Migration
{
    public function up()
    {
        $this->db->query("CREATE TABLE mobile_devices (
            id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
            user_id INT UNSIGNED NOT NULL,
            selector CHAR(24) NOT NULL UNIQUE COMMENT 'Finds the row',
            token_hash CHAR(64) NOT NULL COMMENT 'SHA-256 of the secret part; the secret itself is only on the phone',
            device_name VARCHAR(100) NOT NULL,
            platform ENUM('android','ios') NOT NULL,
            app_version VARCHAR(30) NULL,
            push_token VARCHAR(512) CHARACTER SET ascii COLLATE ascii_bin NULL UNIQUE COMMENT 'Address of the phone at Firebase Cloud Messaging',
            last_used_at DATETIME NOT NULL,
            last_ip VARCHAR(45) NULL,
            expires_at DATETIME NOT NULL COMMENT 'Moves forward while the phone is used',
            created_at DATETIME NOT NULL,
            KEY idx_md_expires (expires_at),
            CONSTRAINT fk_md_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4");
        $this->db->query("ALTER TABLE notifications
            ADD push_status ENUM('none','queued','sent','failed') NOT NULL DEFAULT 'none',
            ADD push_attempts TINYINT UNSIGNED NOT NULL DEFAULT 0,
            ADD push_next_at DATETIME NULL COMMENT 'Next attempt after a failure',
            ADD KEY idx_notif_push (push_status, push_next_at)");
    }

    public function down()
    {
        $this->db->query('ALTER TABLE notifications DROP KEY idx_notif_push, DROP push_status, DROP push_attempts, DROP push_next_at');
        $this->db->query('DROP TABLE IF EXISTS mobile_devices');
    }
}
