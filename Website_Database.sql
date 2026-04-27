CREATE DATABASE Accounts;
USE Accounts;

CREATE TABLE admin_accounts (
    id INT AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(255),
    email VARCHAR(255) UNIQUE,
    password VARCHAR(255)
);

CREATE TABLE staff_accounts (
    id INT AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(255),
    email VARCHAR(255) UNIQUE,
    password VARCHAR(255),
    role ENUM('staff', 'brgy_staff') NOT NULL
);

CREATE TABLE users_acc (
    id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(100) NOT NULL,
    middle_name VARCHAR(100),
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    role VARCHAR(50)
);

DROP TABLE IF EXISTS users;
CREATE TABLE users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(100),
    middle_name VARCHAR(100),
    last_name VARCHAR(100),
    email VARCHAR(100) UNIQUE,
    password VARCHAR(255),
    role ENUM('admin','staff','brgy_staff'),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

ALTER TABLE users
ADD COLUMN status ENUM('pending','approved', 'deleted', 'active') DEFAULT 'pending',
ADD COLUMN approved_at DATETIME DEFAULT NULL;
ALTER TABLE users 
ADD COLUMN created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP;

ALTER TABLE users
  ADD COLUMN otp_code VARCHAR(10) DEFAULT NULL,
  ADD COLUMN otp_expires_at DATETIME DEFAULT NULL;

INSERT INTO users (first_name, last_name, email, password, role)
VALUES ('Angel', 'Cuala', 'angelcuala9009@gmail.com', 
'scrypt:32768:8:1$xYtCBQcgMnAW5C77$6028640745439805a5265c5df2c21771d4d3bb629113cd320e5e11cf4825d5bf0a35a373f84951245ac01b0121c28eeba0b6392aced4daf5a1d7a602b6091aa7', 
'admin');

ALTER TABLE users ADD COLUMN team VARCHAR(255) DEFAULT NULL;
ALTER TABLE users ADD COLUMN team_role VARCHAR(20) DEFAULT 'member';
ALTER TABLE users 
  ALGORITHM=INPLACE, 
  ADD COLUMN status VARCHAR(20) DEFAULT 'active';
  
SELECT * FROM users;


-- Password -----
CREATE TABLE admin_otp (
    id INT AUTO_INCREMENT PRIMARY KEY,
    admin_id INT NOT NULL,
    otp_code VARCHAR(6) NOT NULL,
    expires_at DATETIME NOT NULL,
    is_used BOOLEAN DEFAULT FALSE,
    FOREIGN KEY (admin_id) REFERENCES users(id) ON DELETE CASCADE
);

-- ------ User List ---------

CREATE TABLE user_list (
    id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(100) NOT NULL,
    middle_name VARCHAR(100),
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    role VARCHAR(50)
);

CREATE TABLE user_log (
    id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(100),
    middle_name VARCHAR(100),
    last_name VARCHAR(100),
    email VARCHAR(255) UNIQUE,
    password VARCHAR(255),
    role ENUM('admin', 'staff', 'brgy_staff') DEFAULT 'staff',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- --------Teams -----
CREATE TABLE users_team (
    id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(100) NOT NULL,
    middle_name VARCHAR(100),
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    role VARCHAR(50)
);
ALTER TABLE users_team
ADD COLUMN team_id VARCHAR(10);


CREATE TABLE teams (
    id INT AUTO_INCREMENT PRIMARY KEY,
    team_id VARCHAR(10) NOT NULL UNIQUE,
    team_name VARCHAR(100) NOT NULL
);

ALTER TABLE teams ADD COLUMN leader_id INT NULL;
INSERT INTO teams (team_id, team_name)
VALUES ('T03', 'Team 3');

CREATE TABLE team_members (
    id INT AUTO_INCREMENT PRIMARY KEY,
    team_id INT NOT NULL,
    user_id INT NOT NULL,
	INDEX (team_id),
	INDEX (user_id),
    FOREIGN KEY (team_id) REFERENCES teams(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    UNIQUE(team_id, user_id)  -- prevent duplicate assignments
);

SHOW CREATE TABLE respondents;

ALTER TABLE team_members
ADD COLUMN team_role VARCHAR(20) DEFAULT 'member';

ALTER TABLE team_members
ADD UNIQUE KEY uk_team_user (team_id, user_id);

CREATE TABLE team_activities (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    action VARCHAR(255) NOT NULL,
    item_type ENUM('form','user') NOT NULL,
    item_name VARCHAR(255),
    timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

-- ------ Forms ------
CREATE TABLE users_form (
    id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(100),
    last_name VARCHAR(100),
    email VARCHAR(100) UNIQUE,
    password VARCHAR(255) NOT NULL,
    role ENUM('admin', 'staff', 'brgy_staff') DEFAULT 'staff',
	created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

DROP TABLE IF EXISTS forms;
CREATE TABLE forms (
    id INT AUTO_INCREMENT PRIMARY KEY,
    title VARCHAR(255) NOT NULL,
    description TEXT,
    created_by INT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE CASCADE
);

ALTER TABLE forms
ADD COLUMN status ENUM('active', 'archived', 'deleted') DEFAULT 'active';

CREATE TABLE submitted_forms (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    form_title VARCHAR(255) NOT NULL,
    status ENUM('pending', 'completed') DEFAULT 'pending',
    date_submitted DATETIME DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);


CREATE TABLE form_responses (
    id INT AUTO_INCREMENT PRIMARY KEY,
    form_id INT NOT NULL,
    submitted_by INT NOT NULL,
    submitted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (form_id) REFERENCES forms(id),
    FOREIGN KEY (submitted_by) REFERENCES users(id)
);

-- Trash bin------
DROP TABLE IF EXISTS trash;
CREATE TABLE trash (
    id INT AUTO_INCREMENT PRIMARY KEY,
    item_id INT NOT NULL,
    type VARCHAR(50) NOT NULL, -- 'user' or 'form'
    name VARCHAR(255),
    description TEXT,
    deleted_by VARCHAR(255),
    deleted_date DATETIME DEFAULT CURRENT_TIMESTAMP
);

ALTER TABLE trash
ADD COLUMN type VARCHAR(50) NOT NULL AFTER item_id;

ALTER TABLE trash MODIFY deleted_by INT NOT NULL;
ALTER TABLE trash
MODIFY COLUMN deleted_by INT NOT NULL;

ALTER TABLE trash ADD COLUMN item_id INT NOT NULL AFTER id;





