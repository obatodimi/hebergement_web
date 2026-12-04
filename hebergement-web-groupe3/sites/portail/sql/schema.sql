-- =====================================================================
--  Portail étudiant — schéma de la base portail_db (MariaDB 10.11)
--  Toutes les données sont FICTIVES (loi camerounaise n° 2024/017 sur les données personnelles)
--  Import : sudo mariadb portail_db < schema.sql
-- =====================================================================
SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS etudiants (
    id          INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    matricule   VARCHAR(20)  NOT NULL UNIQUE,
    nom         VARCHAR(80)  NOT NULL,
    prenom      VARCHAR(80)  NOT NULL,
    filiere     VARCHAR(80)  NOT NULL,
    niveau      VARCHAR(10)  NOT NULL,
    mdp_hash    VARCHAR(255) NOT NULL,          -- password_hash() : jamais le mot de passe en clair
    actif       TINYINT(1)   NOT NULL DEFAULT 1,
    cree_le     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS matieres (
    id          INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    code        VARCHAR(12)  NOT NULL UNIQUE,
    intitule    VARCHAR(120) NOT NULL,
    coefficient TINYINT UNSIGNED NOT NULL DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS notes (
    id          INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    etudiant_id INT UNSIGNED NOT NULL,
    matiere_id  INT UNSIGNED NOT NULL,
    semestre    VARCHAR(10)  NOT NULL,
    note        DECIMAL(4,2) NOT NULL CHECK (note BETWEEN 0 AND 20),
    publiee_le  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_note (etudiant_id, matiere_id, semestre),
    CONSTRAINT fk_note_etudiant FOREIGN KEY (etudiant_id) REFERENCES etudiants(id) ON DELETE CASCADE,
    CONSTRAINT fk_note_matiere  FOREIGN KEY (matiere_id)  REFERENCES matieres(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS documents (
    id            INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    etudiant_id   INT UNSIGNED NOT NULL,
    nom_original  VARCHAR(255) NOT NULL,         -- affiché (échappé), jamais utilisé comme chemin
    nom_stockage  CHAR(36)     NOT NULL UNIQUE,  -- nom aléatoire généré : 32 hex + .pdf
    taille        INT UNSIGNED NOT NULL,
    sha256        CHAR(64)     NOT NULL,
    depose_le     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_doc_etudiant FOREIGN KEY (etudiant_id) REFERENCES etudiants(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Limitation des tentatives de connexion (anti force brute côté application)
CREATE TABLE IF NOT EXISTS tentatives_connexion (
    id          BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    ip          VARCHAR(45)  NOT NULL,
    matricule   VARCHAR(20)  NOT NULL,
    succes      TINYINT(1)   NOT NULL,
    tente_le    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_ip_date (ip, tente_le)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
