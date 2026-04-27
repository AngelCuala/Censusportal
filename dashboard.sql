CREATE DATABASE DashboardDB;
Use Dashboard;

CREATE TABLE residents (
    id INT AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(200) NOT NULL,
    age INT,
    gender ENUM('Male', 'Female') DEFAULT NULL,
    address VARCHAR(255),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
