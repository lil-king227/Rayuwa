-- ============================================================
-- Rayuwa FULL RESET + DEMO DATA
-- This drops and rebuilds the entire database with rich data.
-- All accounts use password: password123
-- Server version: connect to your database first, then run this file.
-- ============================================================

SET NAMES utf8mb4;


-- ==================== TABLES ====================

CREATE TABLE users (
  user_id        INT UNSIGNED NOT NULL AUTO_INCREMENT,
  email          VARCHAR(100) NULL,
  phone          VARCHAR(20)  NOT NULL,
  password_hash  VARCHAR(255) NOT NULL,
  role           VARCHAR(10)  NOT NULL,
  city           VARCHAR(50)  NOT NULL,
  account_status VARCHAR(10)  NOT NULL DEFAULT 'active',
  created_at     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (user_id),
  UNIQUE INDEX idx_phone (phone(20)),
  CONSTRAINT chk_users_role CHECK (role IN ('donor','hospital','admin')),
  CONSTRAINT chk_users_status CHECK (account_status IN ('active','suspended'))
);

CREATE TABLE donors (
  donor_id           INT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id            INT UNSIGNED NOT NULL,
  full_name          VARCHAR(100) NOT NULL,
  gender             CHAR(1)      NOT NULL,
  birth_date         DATE         NOT NULL,
  weight_kg          DECIMAL(5,1) NOT NULL,
  blood_type         VARCHAR(3)   NOT NULL,
  eligibility_status VARCHAR(15)  NOT NULL DEFAULT 'eligible',
  eligible_from      DATE         NULL,
  last_donation_date DATE         NULL,
  is_available       TINYINT(1)   NOT NULL DEFAULT 1,
  reliability_score  INT          NOT NULL DEFAULT 100,
  PRIMARY KEY (donor_id),
  CONSTRAINT uq_donors_user UNIQUE (user_id),
  CONSTRAINT chk_donors_gender CHECK (gender IN ('M','F')),
  CONSTRAINT chk_donors_weight CHECK (weight_kg BETWEEN 0 AND 250),
  CONSTRAINT chk_donors_type CHECK (blood_type IN ('O-','O+','A-','A+','B-','B+','AB-','AB+','UNK')),
  CONSTRAINT chk_donors_eligibility CHECK (eligibility_status IN ('eligible','waiting','temp_deferred','perm_deferred')),
  CONSTRAINT chk_donors_score CHECK (reliability_score BETWEEN 0 AND 100),
  CONSTRAINT fk_donors_user FOREIGN KEY (user_id) REFERENCES users (user_id) ON DELETE CASCADE
);

CREATE TABLE hospitals (
  hospital_id         INT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id             INT UNSIGNED NOT NULL,
  name                VARCHAR(150) NOT NULL,
  address             VARCHAR(255) NOT NULL,
  city                VARCHAR(50)  NOT NULL,
  license_number      VARCHAR(50)  NOT NULL,
  contact_phone       VARCHAR(20)  NOT NULL,
  verification_status VARCHAR(10)  NOT NULL DEFAULT 'pending',
  rejection_reason    VARCHAR(255) NULL,
  verified_by         INT UNSIGNED NULL,
  verified_at         DATETIME     NULL,
  PRIMARY KEY (hospital_id),
  CONSTRAINT uq_hospitals_user UNIQUE (user_id),
  CONSTRAINT uq_hospitals_license UNIQUE (license_number),
  CONSTRAINT chk_hospitals_status CHECK (verification_status IN ('pending','approved','rejected')),
  CONSTRAINT fk_hospitals_user FOREIGN KEY (user_id) REFERENCES users (user_id) ON DELETE CASCADE,
  CONSTRAINT fk_hospitals_admin FOREIGN KEY (verified_by) REFERENCES users (user_id) ON DELETE SET NULL
);

CREATE TABLE blood_requests (
  request_id       INT UNSIGNED NOT NULL AUTO_INCREMENT,
  hospital_id      INT UNSIGNED NOT NULL,
  blood_type       VARCHAR(3)   NOT NULL,
  units_needed     INT          NOT NULL,
  units_collected  INT          NOT NULL DEFAULT 0,
  urgency          VARCHAR(10)  NOT NULL DEFAULT 'normal',
  deadline         DATETIME     NOT NULL,
  status           VARCHAR(10)  NOT NULL DEFAULT 'open',
  created_at       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (request_id),
  CONSTRAINT chk_requests_type CHECK (blood_type IN ('O-','O+','A-','A+','B-','B+','AB-','AB+')),
  CONSTRAINT chk_requests_units CHECK (units_needed BETWEEN 1 AND 20),
  CONSTRAINT chk_requests_urgency CHECK (urgency IN ('critical','high','normal')),
  CONSTRAINT chk_requests_status CHECK (status IN ('open','fulfilled','expired','closed')),
  CONSTRAINT fk_requests_hospital FOREIGN KEY (hospital_id) REFERENCES hospitals (hospital_id)
);

CREATE TABLE request_responses (
  response_id  INT UNSIGNED NOT NULL AUTO_INCREMENT,
  request_id   INT UNSIGNED NOT NULL,
  donor_id     INT UNSIGNED NOT NULL,
  status       VARCHAR(10)  NOT NULL DEFAULT 'pending',
  responded_at DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  donated_at   DATETIME     NULL,
  note         VARCHAR(255) NULL,
  PRIMARY KEY (response_id),
  CONSTRAINT uq_responses UNIQUE (request_id, donor_id),
  CONSTRAINT chk_responses_status CHECK (status IN ('pending','accepted','declined','cancelled','donated','no_show','unfit')),
  CONSTRAINT fk_responses_request FOREIGN KEY (request_id) REFERENCES blood_requests (request_id) ON DELETE CASCADE,
  CONSTRAINT fk_responses_donor FOREIGN KEY (donor_id) REFERENCES donors (donor_id) ON DELETE CASCADE
);

CREATE TABLE blood_units (
  unit_id         INT UNSIGNED NOT NULL AUTO_INCREMENT,
  unit_code       VARCHAR(40)  NOT NULL,
  hospital_id     INT UNSIGNED NOT NULL,
  donor_id        INT UNSIGNED NULL,
  request_id      INT UNSIGNED NULL,
  blood_type      VARCHAR(3)   NOT NULL,
  bag_type        VARCHAR(5)   NOT NULL DEFAULT 'SAGM',
  source          VARCHAR(10)  NOT NULL DEFAULT 'donation',
  collection_date DATE         NOT NULL,
  expiry_date     DATE         NOT NULL,
  status          VARCHAR(10)  NOT NULL DEFAULT 'testing',
  PRIMARY KEY (unit_id),
  CONSTRAINT uq_units_code UNIQUE (unit_code),
  CONSTRAINT chk_units_type CHECK (blood_type IN ('O-','O+','A-','A+','B-','B+','AB-','AB+')),
  CONSTRAINT chk_units_bag CHECK (bag_type IN ('CPDA1','SAGM')),
  CONSTRAINT chk_units_source CHECK (source IN ('donation','cnts','walk_in')),
  CONSTRAINT chk_units_dates CHECK (expiry_date > collection_date),
  CONSTRAINT chk_units_status CHECK (status IN ('testing','available','used','expired','discarded')),
  CONSTRAINT fk_units_hospital FOREIGN KEY (hospital_id) REFERENCES hospitals (hospital_id),
  CONSTRAINT fk_units_donor FOREIGN KEY (donor_id) REFERENCES donors (donor_id) ON DELETE SET NULL,
  CONSTRAINT fk_units_request FOREIGN KEY (request_id) REFERENCES blood_requests (request_id) ON DELETE SET NULL
);

CREATE TABLE stock_movements (
  movement_id  INT UNSIGNED NOT NULL AUTO_INCREMENT,
  unit_id      INT UNSIGNED NOT NULL,
  action       VARCHAR(12)  NOT NULL,
  performed_by INT UNSIGNED NOT NULL,
  moved_at     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (movement_id),
  CONSTRAINT chk_movements_action CHECK (action IN ('in','test_passed','test_failed','issue','expire','discard')),
  CONSTRAINT fk_movements_unit FOREIGN KEY (unit_id) REFERENCES blood_units (unit_id) ON DELETE CASCADE,
  CONSTRAINT fk_movements_user FOREIGN KEY (performed_by) REFERENCES users (user_id)
);

CREATE TABLE stock_settings (
  hospital_id INT UNSIGNED NOT NULL,
  blood_type  VARCHAR(3)   NOT NULL,
  min_units   INT          NOT NULL DEFAULT 5,
  PRIMARY KEY (hospital_id, blood_type),
  CONSTRAINT chk_settings_min CHECK (min_units >= 0),
  CONSTRAINT fk_settings_hospital FOREIGN KEY (hospital_id) REFERENCES hospitals (hospital_id) ON DELETE CASCADE
);

CREATE TABLE messages (
  message_id     INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  response_id    INT UNSIGNED  NOT NULL,
  sender_user_id INT UNSIGNED  NOT NULL,
  content        VARCHAR(1000) NOT NULL,
  sent_at        DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (message_id),
  CONSTRAINT fk_messages_response FOREIGN KEY (response_id) REFERENCES request_responses (response_id) ON DELETE CASCADE,
  CONSTRAINT fk_messages_sender FOREIGN KEY (sender_user_id) REFERENCES users (user_id) ON DELETE CASCADE
);

CREATE TABLE notifications (
  notification_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id         INT UNSIGNED NOT NULL,
  badge           VARCHAR(10)  NOT NULL,
  message         VARCHAR(255) NOT NULL,
  message_fr      VARCHAR(255) NOT NULL,
  link            VARCHAR(120) NULL,
  is_read         TINYINT(1)   NOT NULL DEFAULT 0,
  created_at      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (notification_id),
  CONSTRAINT fk_notifications_user FOREIGN KEY (user_id) REFERENCES users (user_id) ON DELETE CASCADE
);

CREATE TABLE announcements (
  announcement_id INT UNSIGNED  NOT NULL AUTO_INCREMENT,
  created_by      INT UNSIGNED  NOT NULL,
  hospital_id     INT UNSIGNED  NULL,
  title           VARCHAR(150)  NOT NULL,
  body            VARCHAR(500)  NOT NULL,
  event_date      DATE          NOT NULL,
  city            VARCHAR(50)   NOT NULL,
  PRIMARY KEY (announcement_id),
  CONSTRAINT fk_announcements_admin FOREIGN KEY (created_by) REFERENCES users (user_id),
  CONSTRAINT fk_ann_hospital FOREIGN KEY (hospital_id) REFERENCES hospitals(hospital_id)
);

CREATE TABLE hospital_documents (
  document_id   INT UNSIGNED NOT NULL AUTO_INCREMENT,
  hospital_id   INT UNSIGNED NOT NULL,
  doc_type      VARCHAR(15)  NOT NULL,
  original_name VARCHAR(150) NOT NULL,
  stored_name   VARCHAR(100) NOT NULL,
  uploaded_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (document_id),
  CONSTRAINT uq_documents UNIQUE (hospital_id, doc_type),
  CONSTRAINT chk_documents_type CHECK (doc_type IN ('LICENSE','REGISTRATION','ID')),
  CONSTRAINT fk_documents_hospital FOREIGN KEY (hospital_id) REFERENCES hospitals (hospital_id) ON DELETE CASCADE
);

CREATE TABLE reports (
  report_id        INT UNSIGNED NOT NULL AUTO_INCREMENT,
  reporter_user_id INT UNSIGNED NOT NULL,
  request_id       INT UNSIGNED NOT NULL,
  reason           VARCHAR(100) NOT NULL,
  status           VARCHAR(10)  NOT NULL DEFAULT 'open',
  created_at       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (report_id),
  CONSTRAINT uq_reports UNIQUE (reporter_user_id, request_id),
  CONSTRAINT chk_reports_status CHECK (status IN ('open','done','dismissed')),
  CONSTRAINT fk_reports_user FOREIGN KEY (reporter_user_id) REFERENCES users (user_id) ON DELETE CASCADE,
  CONSTRAINT fk_reports_request FOREIGN KEY (request_id) REFERENCES blood_requests (request_id) ON DELETE CASCADE
);

CREATE TABLE blood_transfers (
  transfer_id      INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  from_hospital_id INT UNSIGNED NOT NULL,
  to_hospital_id   INT UNSIGNED NOT NULL,
  request_id       INT UNSIGNED NULL,
  blood_type       VARCHAR(5) NOT NULL,
  units            INT NOT NULL DEFAULT 1,
  status           ENUM('offered','accepted','completed','cancelled') NOT NULL DEFAULT 'offered',
  note             TEXT,
  created_at       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (from_hospital_id) REFERENCES hospitals(hospital_id),
  FOREIGN KEY (to_hospital_id) REFERENCES hospitals(hospital_id),
  FOREIGN KEY (request_id) REFERENCES blood_requests(request_id)
);

-- ==================== ALL DATA ====================

-- Password for all: password123
-- $2a hash = '$2a$10$38uYrlsk2dVMcnHgklfGdeIprjODeATWIRal2IY0MMlQEAyUIqTH6'

INSERT INTO users (user_id, email, phone, password_hash, role, city, created_at) VALUES
 -- Admin
 (1,  'admin@rayuwa.ne',      '+227 90 00 00 01', '$2a$10$38uYrlsk2dVMcnHgklfGdeIprjODeATWIRal2IY0MMlQEAyUIqTH6', 'admin',    'Niamey',    '2026-05-01 08:00:00'),
 -- Hospitals
 (2,  'hnn@rayuwa.ne',        '+227 20 72 22 53', '$2a$10$38uYrlsk2dVMcnHgklfGdeIprjODeATWIRal2IY0MMlQEAyUIqTH6', 'hospital', 'Niamey',    '2026-05-10 09:00:00'),
 (3,  'maternite@rayuwa.ne',  '+227 20 73 31 40', '$2a$10$38uYrlsk2dVMcnHgklfGdeIprjODeATWIRal2IY0MMlQEAyUIqTH6', 'hospital', 'Niamey',    '2026-05-12 10:00:00'),
 (4,  'chrmaradi@rayuwa.ne',  '+227 20 41 02 15', '$2a$10$38uYrlsk2dVMcnHgklfGdeIprjODeATWIRal2IY0MMlQEAyUIqTH6', 'hospital', 'Maradi',    '2026-05-15 11:00:00'),
 (5,  'gamkale@rayuwa.ne',    '+227 20 75 10 20', '$2a$10$38uYrlsk2dVMcnHgklfGdeIprjODeATWIRal2IY0MMlQEAyUIqTH6', 'hospital', 'Niamey',    '2026-06-01 14:00:00'),
 (6,  'chrzinder@rayuwa.ne',  '+227 20 51 03 22', '$2a$10$38uYrlsk2dVMcnHgklfGdeIprjODeATWIRal2IY0MMlQEAyUIqTH6', 'hospital', 'Zinder',    '2026-06-10 10:00:00'),
 -- Donors
 (7,  'aichatou@mail.ne',     '+227 96 77 05 31', '$2a$10$38uYrlsk2dVMcnHgklfGdeIprjODeATWIRal2IY0MMlQEAyUIqTH6', 'donor',    'Niamey',    '2026-06-15 08:00:00'),
 (8,  'ibrahim@mail.ne',      '+227 96 12 44 08', '$2a$10$38uYrlsk2dVMcnHgklfGdeIprjODeATWIRal2IY0MMlQEAyUIqTH6', 'donor',    'Niamey',    '2026-06-18 09:30:00'),
 (9,  'hadiza@mail.ne',       '+227 90 33 71 25', '$2a$10$38uYrlsk2dVMcnHgklfGdeIprjODeATWIRal2IY0MMlQEAyUIqTH6', 'donor',    'Niamey',    '2026-06-20 11:00:00'),
 (10, 'moussa@mail.ne',       '+227 98 02 16 63', '$2a$10$38uYrlsk2dVMcnHgklfGdeIprjODeATWIRal2IY0MMlQEAyUIqTH6', 'donor',    'Niamey',    '2026-06-22 14:00:00'),
 (11, 'fatouma@mail.ne',      '+227 97 81 30 52', '$2a$10$38uYrlsk2dVMcnHgklfGdeIprjODeATWIRal2IY0MMlQEAyUIqTH6', 'donor',    'Niamey',    '2026-07-01 08:00:00'),
 (12, 'mariama@mail.ne',      '+227 93 40 67 11', '$2a$10$38uYrlsk2dVMcnHgklfGdeIprjODeATWIRal2IY0MMlQEAyUIqTH6', 'donor',    'Maradi',    '2026-07-05 10:00:00'),
 (13, 'abdoul@mail.ne',       '+227 96 55 12 03', '$2a$10$38uYrlsk2dVMcnHgklfGdeIprjODeATWIRal2IY0MMlQEAyUIqTH6', 'donor',    'Zinder',    '2026-07-12 09:00:00'),
 (14, 'rabi@mail.ne',         '+227 97 44 08 71', '$2a$10$38uYrlsk2dVMcnHgklfGdeIprjODeATWIRal2IY0MMlQEAyUIqTH6', 'donor',    'Maradi',    '2026-07-20 14:30:00'),
 (15, 'sani@mail.ne',         '+227 90 11 65 29', '$2a$10$38uYrlsk2dVMcnHgklfGdeIprjODeATWIRal2IY0MMlQEAyUIqTH6', 'donor',    'Tahoua',    '2026-08-05 11:15:00'),
 (16, 'zara@mail.ne',         '+227 98 33 42 17', '$2a$10$38uYrlsk2dVMcnHgklfGdeIprjODeATWIRal2IY0MMlQEAyUIqTH6', 'donor',    'Niamey',    '2026-08-15 08:20:00'),
 (17, 'ousmane@mail.ne',      '+227 96 72 90 44', '$2a$10$38uYrlsk2dVMcnHgklfGdeIprjODeATWIRal2IY0MMlQEAyUIqTH6', 'donor',    'Dosso',     '2026-08-28 10:00:00'),
 (18, 'amina@mail.ne',        '+227 97 61 23 85', '$2a$10$38uYrlsk2dVMcnHgklfGdeIprjODeATWIRal2IY0MMlQEAyUIqTH6', 'donor',    'Niamey',    '2026-09-10 16:45:00'),
 (19, 'issoufou@mail.ne',     '+227 90 88 54 36', '$2a$10$38uYrlsk2dVMcnHgklfGdeIprjODeATWIRal2IY0MMlQEAyUIqTH6', 'donor',    'Agadez',    '2026-09-22 09:30:00'),
 (20, 'balkissa@mail.ne',     '+227 98 15 77 62', '$2a$10$38uYrlsk2dVMcnHgklfGdeIprjODeATWIRal2IY0MMlQEAyUIqTH6', 'donor',    'Niamey',    '2026-10-05 13:00:00'),
 (21, 'yacouba@mail.ne',      '+227 96 09 31 48', '$2a$10$38uYrlsk2dVMcnHgklfGdeIprjODeATWIRal2IY0MMlQEAyUIqTH6', 'donor',    'Tillabéri', '2026-10-18 07:45:00'),
 (22, 'salamatou@mail.ne',    '+227 97 82 46 19', '$2a$10$38uYrlsk2dVMcnHgklfGdeIprjODeATWIRal2IY0MMlQEAyUIqTH6', 'donor',    'Diffa',     '2026-10-30 15:20:00'),
 (23, 'maman@mail.ne',        '+227 90 27 63 54', '$2a$10$38uYrlsk2dVMcnHgklfGdeIprjODeATWIRal2IY0MMlQEAyUIqTH6', 'donor',    'Zinder',    '2026-11-08 11:00:00'),
 (24, 'hassane@mail.ne',      '+227 98 50 14 87', '$2a$10$38uYrlsk2dVMcnHgklfGdeIprjODeATWIRal2IY0MMlQEAyUIqTH6', 'donor',    'Niamey',    '2026-11-15 08:30:00'),
 (25, 'fati@mail.ne',         '+227 96 38 92 01', '$2a$10$38uYrlsk2dVMcnHgklfGdeIprjODeATWIRal2IY0MMlQEAyUIqTH6', 'donor',    'Maradi',    '2026-11-25 14:10:00');

-- ==================== HOSPITALS ====================

INSERT INTO hospitals (hospital_id, user_id, name, address, city, license_number, contact_phone, verification_status, verified_by, verified_at) VALUES
 (1, 2, 'Hôpital National de Niamey',  'Boulevard de la République',  'Niamey', 'MSP-2026-0101', '+227 20 72 22 53', 'approved', 1, '2026-05-15 10:00:00'),
 (2, 3, 'Maternité Issaka Gazobi',     'Rue de la Maternité',         'Niamey', 'MSP-2026-0102', '+227 20 73 31 40', 'approved', 1, '2026-05-18 14:00:00'),
 (3, 4, 'CHR de Maradi',               'Avenue du Gouverneur',        'Maradi', 'MSP-2026-0103', '+227 20 41 02 15', 'approved', 1, '2026-05-20 09:00:00'),
 (4, 5, 'Clinique Gamkalé',            'Quartier Gamkalé',            'Niamey', 'MSP-2026-0481', '+227 20 75 10 20', 'pending',  NULL, NULL),
 (5, 6, 'CHR de Zinder',               'Avenue de la République',     'Zinder', 'MSP-2026-0201', '+227 20 51 03 22', 'approved', 1, '2026-06-20 14:00:00');

-- ==================== DONORS ====================

INSERT INTO donors (donor_id, user_id, full_name, gender, birth_date, weight_kg, blood_type, eligibility_status, eligible_from, last_donation_date, reliability_score) VALUES
 (1,  7,  'Aïchatou Moussa',    'F', '2001-03-14', 62, 'O+',  'eligible', NULL, '2026-11-02', 96),
 (2,  8,  'Ibrahim Khalil',     'M', '1999-07-02', 70, 'A+',  'eligible', NULL, '2026-11-14', 98),
 (3,  9,  'Hadiza Oumarou',     'F', '2000-11-21', 58, 'O-',  'eligible', NULL, '2026-10-08', 91),
 (4,  10, 'Moussa Adamou',      'M', '1995-05-09', 75, 'O-',  'eligible', NULL, '2026-12-05', 88),
 (5,  11, 'Fatouma Garba',      'F', '2002-01-18', 55, 'B+',  'eligible', NULL, '2026-11-22', 100),
 (6,  12, 'Mariama Hamani',     'F', '1997-12-05', 60, 'A+',  'eligible', NULL, '2026-10-15', 100),
 (7,  13, 'Abdoul Razak',       'M', '1998-02-20', 72, 'A+',  'eligible', NULL, '2026-11-15', 95),
 (8,  14, 'Rabi Souley',        'F', '2000-09-13', 56, 'O+',  'eligible', NULL, '2026-10-20', 100),
 (9,  15, 'Sani Mahamadou',     'M', '1996-04-25', 80, 'B-',  'eligible', NULL, '2026-11-28', 92),
 (10, 16, 'Zara Abdou',         'F', '2001-08-07', 54, 'AB+', 'eligible', NULL, '2026-12-01', 97),
 (11, 17, 'Ousmane Boubacar',   'M', '1994-11-30', 78, 'O-',  'eligible', NULL, '2026-10-05', 88),
 (12, 18, 'Amina Djibo',        'F', '1999-06-14', 60, 'A-',  'eligible', NULL, '2026-11-10', 100),
 (13, 19, 'Issoufou Tahirou',   'M', '1997-01-09', 68, 'O+',  'eligible', NULL, '2026-09-22', 90),
 (14, 20, 'Balkissa Idi',       'F', '2002-12-01', 52, 'B+',  'eligible', NULL, '2026-12-05', 96),
 (15, 21, 'Yacouba Hama',       'M', '1995-03-18', 76, 'O+',  'eligible', NULL, '2026-11-20', 85),
 (16, 22, 'Salamatou Mato',     'F', '2000-07-22', 58, 'A+',  'eligible', NULL, NULL, 100),
 (17, 23, 'Maman Nouri',        'M', '1993-10-05', 82, 'O-',  'eligible', NULL, '2026-12-08', 93),
 (18, 24, 'Hassane Garba',      'M', '1998-05-11', 74, 'AB-', 'eligible', NULL, '2026-11-25', 91),
 (19, 25, 'Fati Laouali',       'F', '2001-02-28', 55, 'B+',  'waiting',  '2027-02-15', '2026-11-18', 100);

-- ==================== HOSPITAL DOCUMENTS ====================

INSERT INTO hospital_documents (hospital_id, doc_type, original_name, stored_name) VALUES
 (1, 'LICENSE',      'licence_hnn.pdf',       'doc_1_LICENSE.pdf'),
 (1, 'REGISTRATION', 'registration_hnn.pdf',  'doc_1_REGISTRATION.pdf'),
 (1, 'ID',           'directeur_id.pdf',      'doc_1_ID.pdf'),
 (2, 'LICENSE',      'licence_mig.pdf',       'doc_2_LICENSE.pdf'),
 (2, 'REGISTRATION', 'registration_mig.pdf',  'doc_2_REGISTRATION.pdf'),
 (2, 'ID',           'directeur_mig_id.pdf',  'doc_2_ID.pdf'),
 (3, 'LICENSE',      'licence_chr.pdf',       'doc_3_LICENSE.pdf'),
 (3, 'REGISTRATION', 'registration_chr.pdf',  'doc_3_REGISTRATION.pdf'),
 (3, 'ID',           'directeur_chr_id.pdf',  'doc_3_ID.pdf'),
 (4, 'LICENSE',      'licence_gamkale.pdf',   'doc_4_LICENSE.pdf'),
 (4, 'REGISTRATION', 'reg_gamkale.pdf',       'doc_4_REGISTRATION.pdf'),
 (5, 'LICENSE',      'licence_zinder.pdf',    'doc_5_LICENSE.pdf'),
 (5, 'REGISTRATION', 'registration_znd.pdf',  'doc_5_REGISTRATION.pdf'),
 (5, 'ID',           'directeur_znd_id.pdf',  'doc_5_ID.pdf');

-- ==================== BLOOD REQUESTS ====================

INSERT INTO blood_requests (request_id, hospital_id, blood_type, units_needed, units_collected, urgency, deadline, status, created_at) VALUES
 -- Fulfilled history (June - November)
 (1,  1, 'O+',  2, 2, 'high',     '2026-06-25 18:00:00', 'fulfilled', '2026-06-24 08:00:00'),
 (2,  1, 'A+',  2, 2, 'normal',   '2026-07-15 18:00:00', 'fulfilled', '2026-07-12 09:00:00'),
 (3,  2, 'O-',  3, 3, 'critical', '2026-07-28 10:00:00', 'fulfilled', '2026-07-27 06:00:00'),
 (4,  3, 'B+',  2, 2, 'normal',   '2026-08-10 18:00:00', 'fulfilled', '2026-08-07 10:00:00'),
 (5,  1, 'O-',  4, 4, 'critical', '2026-08-22 10:00:00', 'fulfilled', '2026-08-20 07:00:00'),
 (6,  5, 'A+',  2, 2, 'high',     '2026-09-05 16:00:00', 'fulfilled', '2026-09-02 11:00:00'),
 (7,  2, 'O+',  3, 3, 'critical', '2026-09-18 12:00:00', 'fulfilled', '2026-09-16 08:00:00'),
 (8,  1, 'B+',  2, 2, 'high',     '2026-10-05 14:00:00', 'fulfilled', '2026-10-02 09:00:00'),
 (9,  3, 'O+',  3, 3, 'critical', '2026-10-20 10:00:00', 'fulfilled', '2026-10-18 06:00:00'),
 (10, 5, 'O-',  2, 2, 'high',     '2026-10-30 16:00:00', 'fulfilled', '2026-10-28 11:00:00'),
 (11, 1, 'AB+', 1, 1, 'normal',   '2026-11-08 18:00:00', 'fulfilled', '2026-11-05 14:00:00'),
 (12, 2, 'A-',  2, 2, 'high',     '2026-11-15 12:00:00', 'fulfilled', '2026-11-12 08:00:00'),
 (13, 1, 'O+',  2, 2, 'normal',   '2026-11-25 18:00:00', 'fulfilled', '2026-11-22 10:00:00'),
 (14, 3, 'B-',  2, 2, 'high',     '2026-12-01 12:00:00', 'fulfilled', '2026-11-28 09:00:00'),
 (15, 5, 'A+',  1, 1, 'normal',   '2026-12-08 18:00:00', 'fulfilled', '2026-12-05 10:00:00'),
 -- Current OPEN requests
 (16, 1, 'O-',  3, 1, 'critical', NOW() + INTERVAL 8 HOUR,  'open', NOW() - INTERVAL 3 HOUR),
 (17, 2, 'A+',  2, 0, 'critical', NOW() + INTERVAL 10 HOUR, 'open', NOW() - INTERVAL 5 HOUR),
 (18, 3, 'B+',  4, 1, 'high',     NOW() + INTERVAL 1 DAY,   'open', NOW() - INTERVAL 12 HOUR),
 (19, 1, 'AB+', 2, 0, 'high',     NOW() + INTERVAL 30 HOUR, 'open', NOW() - INTERVAL 6 HOUR),
 (20, 5, 'O+',  2, 0, 'normal',   NOW() + INTERVAL 2 DAY,   'open', NOW() - INTERVAL 1 DAY),
 (21, 2, 'O-',  2, 0, 'critical', NOW() + INTERVAL 6 HOUR,  'open', NOW() - INTERVAL 2 HOUR);

-- ==================== RESPONSES & DONATIONS ====================

INSERT INTO request_responses (response_id, request_id, donor_id, status, responded_at, donated_at) VALUES
 -- Fulfilled history
 (1,  1,  1,  'donated',  '2026-06-24 10:00:00', '2026-06-24 14:00:00'),
 (2,  1,  8,  'donated',  '2026-06-24 10:30:00', '2026-06-24 15:00:00'),
 (3,  2,  2,  'donated',  '2026-07-13 08:00:00', '2026-07-13 11:00:00'),
 (4,  2,  6,  'donated',  '2026-07-13 09:00:00', '2026-07-13 14:00:00'),
 (5,  3,  3,  'donated',  '2026-07-27 07:00:00', '2026-07-27 10:00:00'),
 (6,  3,  4,  'donated',  '2026-07-27 08:00:00', '2026-07-27 11:00:00'),
 (7,  3,  11, 'donated',  '2026-07-27 09:00:00', '2026-07-27 14:00:00'),
 (8,  4,  5,  'donated',  '2026-08-08 10:00:00', '2026-08-08 14:00:00'),
 (9,  4,  14, 'donated',  '2026-08-08 11:00:00', '2026-08-08 15:00:00'),
 (10, 5,  3,  'donated',  '2026-08-20 08:00:00', '2026-08-20 10:00:00'),
 (11, 5,  4,  'donated',  '2026-08-20 08:30:00', '2026-08-20 11:00:00'),
 (12, 5,  11, 'donated',  '2026-08-20 09:00:00', '2026-08-20 14:00:00'),
 (13, 5,  17, 'donated',  '2026-08-20 10:00:00', '2026-08-20 15:00:00'),
 (14, 6,  7,  'donated',  '2026-09-03 09:00:00', '2026-09-03 11:00:00'),
 (15, 6,  16, 'donated',  '2026-09-03 10:00:00', '2026-09-03 13:00:00'),
 (16, 7,  1,  'donated',  '2026-09-16 09:00:00', '2026-09-16 11:00:00'),
 (17, 7,  13, 'donated',  '2026-09-17 08:00:00', '2026-09-17 10:00:00'),
 (18, 7,  8,  'donated',  '2026-09-17 09:00:00', '2026-09-17 14:00:00'),
 (19, 8,  5,  'donated',  '2026-10-03 09:00:00', '2026-10-03 11:00:00'),
 (20, 8,  14, 'donated',  '2026-10-03 10:00:00', '2026-10-03 14:00:00'),
 (21, 9,  1,  'donated',  '2026-10-18 07:00:00', '2026-10-18 10:00:00'),
 (22, 9,  8,  'donated',  '2026-10-19 08:00:00', '2026-10-19 11:00:00'),
 (23, 9,  15, 'donated',  '2026-10-19 09:00:00', '2026-10-19 14:00:00'),
 (24, 10, 11, 'donated',  '2026-10-28 10:00:00', '2026-10-28 14:00:00'),
 (25, 10, 17, 'donated',  '2026-10-28 11:00:00', '2026-10-28 16:00:00'),
 (26, 11, 10, 'donated',  '2026-11-06 09:00:00', '2026-11-06 11:00:00'),
 (27, 12, 12, 'donated',  '2026-11-13 08:00:00', '2026-11-13 10:00:00'),
 (28, 12, 18, 'donated',  '2026-11-13 09:00:00', '2026-11-13 14:00:00'),
 (29, 13, 1,  'donated',  '2026-11-22 10:00:00', '2026-11-22 14:00:00'),
 (30, 13, 5,  'donated',  '2026-11-22 11:00:00', '2026-11-22 15:00:00'),
 (31, 14, 9,  'donated',  '2026-11-28 09:00:00', '2026-11-28 11:00:00'),
 (32, 14, 19, 'donated',  '2026-11-29 08:00:00', '2026-11-29 10:00:00'),
 (33, 15, 7,  'donated',  '2026-12-06 10:00:00', '2026-12-06 13:00:00'),
 -- Current active responses
 (34, 16, 4,  'donated',  NOW() - INTERVAL 2 HOUR, NOW() - INTERVAL 1 HOUR),
 (35, 16, 3,  'accepted', NOW() - INTERVAL 1 HOUR, NULL),
 (36, 16, 17, 'pending',  NOW() - INTERVAL 30 MINUTE, NULL),
 (37, 17, 2,  'pending',  NOW() - INTERVAL 4 HOUR, NULL),
 (38, 17, 7,  'accepted', NOW() - INTERVAL 3 HOUR, NULL),
 (39, 18, 14, 'donated',  NOW() - INTERVAL 10 HOUR, NOW() - INTERVAL 8 HOUR),
 (40, 18, 9,  'pending',  NOW() - INTERVAL 6 HOUR, NULL),
 (41, 19, 10, 'pending',  NOW() - INTERVAL 4 HOUR, NULL),
 (42, 20, 15, 'accepted', NOW() - INTERVAL 20 HOUR, NULL),
 (43, 21, 3,  'accepted', NOW() - INTERVAL 1 HOUR, NULL),
 (44, 21, 4,  'pending',  NOW() - INTERVAL 30 MINUTE, NULL);

-- ==================== BLOOD UNITS (stock across all hospitals) ====================

INSERT INTO blood_units (unit_code, hospital_id, donor_id, request_id, blood_type, bag_type, source, collection_date, expiry_date, status) VALUES
 -- HNN (hospital 1) — available stock
 ('RY-1-00001', 1, NULL, NULL, 'O-',  'SAGM',  'cnts',     CURDATE() - INTERVAL 10 DAY, CURDATE() + INTERVAL 32 DAY, 'available'),
 ('RY-1-00002', 1, NULL, NULL, 'O-',  'SAGM',  'cnts',     CURDATE() - INTERVAL 20 DAY, CURDATE() + INTERVAL 22 DAY, 'available'),
 ('RY-1-00003', 1, NULL, NULL, 'O+',  'SAGM',  'cnts',     CURDATE() - INTERVAL 35 DAY, CURDATE() + INTERVAL 7 DAY,  'available'),
 ('RY-1-00004', 1, NULL, NULL, 'O+',  'SAGM',  'donation', CURDATE() - INTERVAL 15 DAY, CURDATE() + INTERVAL 27 DAY, 'available'),
 ('RY-1-00005', 1, NULL, NULL, 'O+',  'SAGM',  'donation', CURDATE() - INTERVAL 5 DAY,  CURDATE() + INTERVAL 37 DAY, 'available'),
 ('RY-1-00006', 1, NULL, NULL, 'O+',  'CPDA1', 'cnts',     CURDATE() - INTERVAL 12 DAY, CURDATE() + INTERVAL 23 DAY, 'available'),
 ('RY-1-00007', 1, NULL, NULL, 'A+',  'SAGM',  'cnts',     CURDATE() - INTERVAL 38 DAY, CURDATE() + INTERVAL 4 DAY,  'available'),
 ('RY-1-00008', 1, NULL, NULL, 'A+',  'SAGM',  'donation', CURDATE() - INTERVAL 15 DAY, CURDATE() + INTERVAL 27 DAY, 'available'),
 ('RY-1-00009', 1, NULL, NULL, 'A+',  'SAGM',  'donation', CURDATE() - INTERVAL 8 DAY,  CURDATE() + INTERVAL 34 DAY, 'available'),
 ('RY-1-00010', 1, NULL, NULL, 'A-',  'SAGM',  'cnts',     CURDATE() - INTERVAL 9 DAY,  CURDATE() + INTERVAL 33 DAY, 'available'),
 ('RY-1-00011', 1, NULL, NULL, 'B+',  'SAGM',  'cnts',     CURDATE() - INTERVAL 3 DAY,  CURDATE() + INTERVAL 39 DAY, 'available'),
 ('RY-1-00012', 1, NULL, NULL, 'B+',  'SAGM',  'donation', CURDATE() - INTERVAL 18 DAY, CURDATE() + INTERVAL 24 DAY, 'available'),
 ('RY-1-00013', 1, NULL, NULL, 'AB+', 'SAGM',  'cnts',     CURDATE() - INTERVAL 6 DAY,  CURDATE() + INTERVAL 36 DAY, 'available'),
 ('RY-1-00014', 1, NULL, NULL, 'B-',  'SAGM',  'cnts',     CURDATE() - INTERVAL 5 DAY,  CURDATE() + INTERVAL 37 DAY, 'available'),
 ('RY-1-00015', 1, NULL, NULL, 'AB-', 'SAGM',  'cnts',     CURDATE() - INTERVAL 8 DAY,  CURDATE() + INTERVAL 34 DAY, 'available'),
 ('RY-1-00016', 1, NULL, NULL, 'O-',  'SAGM',  'walk_in',  CURDATE(),                    CURDATE() + INTERVAL 42 DAY, 'testing'),
 ('RY-1-00017', 1, NULL, NULL, 'B+',  'SAGM',  'walk_in',  CURDATE() - INTERVAL 1 DAY,  CURDATE() + INTERVAL 41 DAY, 'testing'),
 -- HNN used units (history)
 ('RY-1-00018', 1, 1,  1,  'O+', 'SAGM', 'donation', '2026-06-24', '2026-08-24', 'used'),
 ('RY-1-00019', 1, 2,  2,  'A+', 'SAGM', 'donation', '2026-07-13', '2026-09-13', 'used'),
 ('RY-1-00020', 1, 3,  5,  'O-', 'SAGM', 'donation', '2026-08-20', '2026-10-20', 'used'),
 ('RY-1-00021', 1, 4,  16, 'O-', 'SAGM', 'donation', CURDATE(),    CURDATE() + INTERVAL 42 DAY, 'available'),
 -- Maternité (hospital 2)
 ('RY-2-00001', 2, NULL, NULL, 'O+',  'SAGM', 'cnts',     CURDATE() - INTERVAL 7 DAY,  CURDATE() + INTERVAL 35 DAY, 'available'),
 ('RY-2-00002', 2, NULL, NULL, 'O-',  'SAGM', 'cnts',     CURDATE() - INTERVAL 15 DAY, CURDATE() + INTERVAL 27 DAY, 'available'),
 ('RY-2-00003', 2, NULL, NULL, 'A+',  'SAGM', 'cnts',     CURDATE() - INTERVAL 3 DAY,  CURDATE() + INTERVAL 39 DAY, 'available'),
 ('RY-2-00004', 2, NULL, NULL, 'B+',  'SAGM', 'walk_in',  CURDATE() - INTERVAL 10 DAY, CURDATE() + INTERVAL 32 DAY, 'available'),
 ('RY-2-00005', 2, NULL, NULL, 'AB+', 'SAGM', 'cnts',     CURDATE() - INTERVAL 20 DAY, CURDATE() + INTERVAL 22 DAY, 'available'),
 ('RY-2-00006', 2, NULL, NULL, 'O+',  'CPDA1','cnts',     CURDATE() - INTERVAL 25 DAY, CURDATE() + INTERVAL 10 DAY, 'available'),
 ('RY-2-00007', 2, NULL, NULL, 'A-',  'SAGM', 'donation', CURDATE() - INTERVAL 4 DAY,  CURDATE() + INTERVAL 38 DAY, 'available'),
 -- CHR Maradi (hospital 3)
 ('RY-3-00001', 3, NULL, NULL, 'O+',  'SAGM', 'cnts',     CURDATE() - INTERVAL 4 DAY,  CURDATE() + INTERVAL 38 DAY, 'available'),
 ('RY-3-00002', 3, NULL, NULL, 'O-',  'SAGM', 'cnts',     CURDATE() - INTERVAL 12 DAY, CURDATE() + INTERVAL 30 DAY, 'available'),
 ('RY-3-00003', 3, NULL, NULL, 'A+',  'SAGM', 'cnts',     CURDATE() - INTERVAL 6 DAY,  CURDATE() + INTERVAL 36 DAY, 'available'),
 ('RY-3-00004', 3, NULL, NULL, 'B+',  'SAGM', 'walk_in',  CURDATE() - INTERVAL 2 DAY,  CURDATE() + INTERVAL 40 DAY, 'available'),
 ('RY-3-00005', 3, NULL, NULL, 'B-',  'SAGM', 'cnts',     CURDATE() - INTERVAL 18 DAY, CURDATE() + INTERVAL 24 DAY, 'available'),
 ('RY-3-00006', 3, 14,  18, 'B+', 'SAGM', 'donation', CURDATE() - INTERVAL 1 DAY, CURDATE() + INTERVAL 41 DAY, 'available'),
 -- CHR Zinder (hospital 5)
 ('RY-5-00001', 5, NULL, NULL, 'O+',  'SAGM', 'cnts',     CURDATE() - INTERVAL 9 DAY,  CURDATE() + INTERVAL 33 DAY, 'available'),
 ('RY-5-00002', 5, NULL, NULL, 'A+',  'SAGM', 'cnts',     CURDATE() - INTERVAL 5 DAY,  CURDATE() + INTERVAL 37 DAY, 'available'),
 ('RY-5-00003', 5, NULL, NULL, 'O-',  'SAGM', 'cnts',     CURDATE() - INTERVAL 14 DAY, CURDATE() + INTERVAL 28 DAY, 'available'),
 ('RY-5-00004', 5, NULL, NULL, 'B+',  'SAGM', 'walk_in',  CURDATE() - INTERVAL 1 DAY,  CURDATE() + INTERVAL 41 DAY, 'available'),
 ('RY-5-00005', 5, 7,   15, 'A+', 'SAGM', 'donation', '2026-12-06', '2027-02-06', 'available');

-- ==================== STOCK SETTINGS ====================

INSERT INTO stock_settings (hospital_id, blood_type, min_units) VALUES
 (1,'O-',4),(1,'O+',3),(1,'A-',1),(1,'A+',2),(1,'B-',1),(1,'B+',2),(1,'AB-',1),(1,'AB+',1),
 (2,'O-',3),(2,'O+',3),(2,'A-',1),(2,'A+',2),(2,'B-',1),(2,'B+',2),(2,'AB-',1),(2,'AB+',1),
 (3,'O-',3),(3,'O+',2),(3,'A-',1),(3,'A+',2),(3,'B-',1),(3,'B+',2),(3,'AB-',1),(3,'AB+',1),
 (5,'O-',2),(5,'O+',2),(5,'A-',1),(5,'A+',1),(5,'B-',1),(5,'B+',1),(5,'AB-',1),(5,'AB+',1);

-- ==================== TRANSFERS ====================

INSERT INTO blood_transfers (from_hospital_id, to_hospital_id, request_id, blood_type, units, status, note, created_at, updated_at) VALUES
 (1, 3, NULL, 'O+', 2, 'completed', 'Surplus O+ shared after blood drive at Université', '2026-10-20 11:00:00', '2026-10-21 08:00:00'),
 (3, 5, NULL, 'A+', 3, 'completed', 'Monthly stock rebalancing between regional hospitals', '2026-11-10 09:00:00', '2026-11-11 14:00:00'),
 (1, 2, 21, 'O-', 2, 'completed', 'Emergency transfer for maternity ward surgery', '2026-12-13 08:00:00', '2026-12-13 10:30:00'),
 (5, 1, NULL, 'B+', 1, 'accepted', 'B+ unit needed at HNN for upcoming surgery', NOW() - INTERVAL 3 HOUR, NOW() - INTERVAL 1 HOUR),
 (2, 3, NULL, 'O-', 1, 'offered', 'Available O- unit, Maradi CHR running low', NOW() - INTERVAL 30 MINUTE, NOW() - INTERVAL 30 MINUTE);

-- ==================== CAMPAIGNS / BLOOD DRIVES ====================

INSERT INTO announcements (created_by, hospital_id, title, body, event_date, city) VALUES
 (1,  NULL, 'Blood Drive at Université Abdou Moumouni', 'Mobile collection unit from 8:00 to 15:00. Bring an ID and have breakfast before you come.', CURDATE() + INTERVAL 9 DAY, 'Niamey'),
 (1,  NULL, 'National Blood Donation Day', 'Join us at Place de la Concertation from 8:00 to 17:00. Free health check for all donors. Refreshments provided.', CURDATE() + INTERVAL 15 DAY, 'Niamey'),
 (2,  1,    'Emergency O- Drive at HNN', 'Critical shortage of O- blood. All O- donors urgently needed. Walk-ins welcome from 7:00 to 20:00.', CURDATE() + INTERVAL 3 DAY, 'Niamey'),
 (6,  5,    'Blood Drive at Université de Zinder', 'Student blood donation campaign. Health screening included. Snacks and certificates for all donors.', CURDATE() + INTERVAL 20 DAY, 'Zinder');

-- ==================== NOTIFICATIONS ====================

INSERT INTO notifications (user_id, badge, message, message_fr, link, is_read, created_at) VALUES
 -- Donor notifications
 (7,  'O+', 'Hôpital National de Niamey needs O+ in Niamey. You are compatible.', 'Hôpital National de Niamey a besoin de O+ à Niamey. Vous êtes compatible.', '/donor/home', 1, '2026-11-22 08:00:00'),
 (7,  'info', 'Your donation saved a life! Thank you for your generosity.', 'Votre don a sauvé une vie ! Merci pour votre générosité.', '/donor/home', 1, '2026-11-23 10:00:00'),
 (8,  'A+',  'Maternité Issaka Gazobi needs A+ in Niamey.', 'Maternité Issaka Gazobi a besoin de A+ à Niamey.', '/donor/home', 0, NOW() - INTERVAL 5 HOUR),
 (9,  'O-',  'Maternité Issaka Gazobi needs O- urgently.', 'Maternité Issaka Gazobi a besoin de O- en urgence.', '/donor/home', 0, NOW() - INTERVAL 2 HOUR),
 (10, 'O-',  'Hôpital National de Niamey needs O- urgently in Niamey.', 'Hôpital National de Niamey a besoin de O- en urgence à Niamey.', '/donor/home', 0, NOW() - INTERVAL 3 HOUR),
 (13, 'A+',  'CHR de Zinder needs A+ in Zinder. You are compatible.', 'CHR de Zinder a besoin de A+ à Zinder. Vous êtes compatible.', '/donor/home', 0, '2026-12-13 10:00:00'),
 (16, 'AB+', 'Hôpital National de Niamey needs AB+ in Niamey.', 'Hôpital National de Niamey a besoin de AB+ à Niamey.', '/donor/home', 0, NOW() - INTERVAL 6 HOUR),
 (20, 'B+',  'CHR de Maradi needs B+ in Maradi.', 'CHR de Maradi a besoin de B+ à Maradi.', '/donor/home', 0, NOW() - INTERVAL 12 HOUR),
 (25, 'B+',  'CHR de Maradi needs B+ in Maradi. You are compatible.', 'CHR de Maradi a besoin de B+ à Maradi. Vous êtes compatible.', '/donor/home', 0, NOW() - INTERVAL 11 HOUR),
 -- Hospital notifications
 (2,  'O-', 'Hadiza Oumarou responded to your O- request.', 'Hadiza Oumarou a répondu à votre demande de O-.', '/hospital/home?id=16', 0, NOW() - INTERVAL 1 HOUR),
 (2,  'O-', 'Moussa Adamou donated O- for your request!', 'Moussa Adamou a donné du O- pour votre demande !', '/hospital/home?id=16', 0, NOW() - INTERVAL 1 HOUR),
 (3,  'O-', 'Transfer of 2 O- units from HNN completed.', 'Transfert de 2 unités O- depuis HNN terminé.', '/hospital/stock', 1, '2026-12-13 10:30:00'),
 (6,  'A+', 'Abdoul Razak responded to your A+ request.', 'Abdoul Razak a répondu à votre demande de A+.', '/hospital/home?id=15', 0, '2026-12-06 11:00:00'),
 (4,  'O+', 'Transfer offer: 1 O- unit from Maternité Issaka Gazobi.', 'Offre de transfert : 1 unité O- de Maternité Issaka Gazobi.', '/hospital/stock', 0, NOW() - INTERVAL 30 MINUTE),
 -- Admin notifications
 (1,  'H',  'Clinique Gamkalé registered and is waiting for verification.', 'Clinique Gamkalé s''est inscrite et attend la vérification.', '/admin/home', 0, '2026-12-10 09:00:00'),
 (1,  'info', 'Monthly report: 24 donations, 3 transfers completed in November.', 'Rapport mensuel : 24 dons, 3 transferts terminés en novembre.', '/admin/home', 1, '2026-12-01 08:00:00');

-- ==================== MESSAGES ====================

INSERT INTO messages (response_id, sender_user_id, content, sent_at) VALUES
 -- Conversation on current O- request at HNN
 (35, 2,  'Hello Hadiza, we urgently need O- blood. Can you come today?', NOW() - INTERVAL 55 MINUTE),
 (35, 9,  'Yes, I am on my way. Will be there in 30 minutes.', NOW() - INTERVAL 45 MINUTE),
 (35, 2,  'Thank you so much! Please come to the blood bank on the 2nd floor.', NOW() - INTERVAL 40 MINUTE),
 -- Conversation on A+ request at Maternité
 (38, 3,  'Bonjour Abdoul, we need A+ donors. Are you available today?', NOW() - INTERVAL 2 HOUR),
 (38, 13, 'I can come this afternoon around 14:00.', NOW() - INTERVAL 1 HOUR),
 (38, 3,  'Perfect. Please eat well before coming. Thank you!', NOW() - INTERVAL 50 MINUTE),
 -- Older conversation
 (29, 2,  'Hello Aïchatou, your donation at HNN helped save a patient. Thank you so much!', '2026-11-23 09:00:00'),
 (29, 7,  'That makes me very happy! I will come again next time.', '2026-11-23 10:30:00');

-- ==================== REPORTS ====================

INSERT INTO reports (reporter_user_id, request_id, reason, status, created_at) VALUES
 (9, 18, 'Fake or duplicate request', 'open', '2026-12-13 16:00:00');

-- ==================== STOCK MOVEMENTS ====================

INSERT INTO stock_movements (unit_id, action, performed_by, moved_at) VALUES
 ((SELECT unit_id FROM blood_units WHERE unit_code = 'RY-1-00001'), 'in', 2, CURDATE() - INTERVAL 10 DAY),
 ((SELECT unit_id FROM blood_units WHERE unit_code = 'RY-1-00001'), 'test_passed', 2, CURDATE() - INTERVAL 9 DAY),
 ((SELECT unit_id FROM blood_units WHERE unit_code = 'RY-1-00005'), 'in', 2, CURDATE() - INTERVAL 5 DAY),
 ((SELECT unit_id FROM blood_units WHERE unit_code = 'RY-1-00005'), 'test_passed', 2, CURDATE() - INTERVAL 4 DAY),
 ((SELECT unit_id FROM blood_units WHERE unit_code = 'RY-1-00016'), 'in', 2, CURDATE()),
 ((SELECT unit_id FROM blood_units WHERE unit_code = 'RY-2-00001'), 'in', 3, CURDATE() - INTERVAL 7 DAY),
 ((SELECT unit_id FROM blood_units WHERE unit_code = 'RY-2-00001'), 'test_passed', 3, CURDATE() - INTERVAL 6 DAY),
 ((SELECT unit_id FROM blood_units WHERE unit_code = 'RY-3-00001'), 'in', 4, CURDATE() - INTERVAL 4 DAY),
 ((SELECT unit_id FROM blood_units WHERE unit_code = 'RY-3-00001'), 'test_passed', 4, CURDATE() - INTERVAL 3 DAY),
 ((SELECT unit_id FROM blood_units WHERE unit_code = 'RY-5-00001'), 'in', 6, CURDATE() - INTERVAL 9 DAY),
 ((SELECT unit_id FROM blood_units WHERE unit_code = 'RY-5-00001'), 'test_passed', 6, CURDATE() - INTERVAL 8 DAY);

-- ============================================================
-- DONE! Your Rayuwa demo database is ready.
--
-- Summary:
--   25 users (1 admin, 5 hospitals, 19 donors)
--   5 hospitals (4 verified + 1 pending: Clinique Gamkalé)
--   19 donors from 7 cities across Niger
--   21 blood requests (15 fulfilled + 6 open with active responses)
--   44 donation responses with realistic history
--   ~40 blood units across 4 hospitals
--   5 blood transfers (3 completed, 1 accepted, 1 offered)
--   4 blood drive campaigns
--   16 notifications, 8 messages, 11 stock movements, 1 report
--
-- Login examples:
--   Admin:    admin@rayuwa.ne    / password123
--   Hospital: hnn@rayuwa.ne      / password123
--   Donor:    aichatou@mail.ne   / password123
-- ============================================================
