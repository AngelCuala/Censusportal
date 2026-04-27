INSERT INTO admin_accounts (full_name, email, password)
VALUES ('Test Admin', 'admin@example.com', 'admin123');

INSERT INTO staff_accounts (full_name, email, password, role)
VALUES ('Test Staff', 'staff@example.com', 'staff123', 'staff');

INSERT INTO staff_accounts (full_name, email, password, role)
VALUES ('Test Brgy Staff', 'brgy@example.com', 'brgy123', 'brgy_staff');

SELECT * FROM admin_accounts;
