select * from respondents;
select * from youth_profiles;
select * from children_profiles;
USE Accounts;

-- =========================================================
-- 1. RESPONDENTS TABLE
-- =========================================================
CREATE TABLE respondents (
    id INT AUTO_INCREMENT PRIMARY KEY,
    respondent_id VARCHAR(50) UNIQUE NOT NULL,
    resident_id VARCHAR(50) UNIQUE NOT NULL,

    -- Name
    last_name VARCHAR(100),
    first_name VARCHAR(100),
    middle_name VARCHAR(100),
    ext_name VARCHAR(20),

    dob DATE,
    age INT,
    sex ENUM('Male','Female','LGBTQ+') DEFAULT NULL,

    -- Address
    house_no VARCHAR(50),
    street_name VARCHAR(100),
    barangay VARCHAR(100),

    -- Religion
    religion VARCHAR(200),
    other_religion VARCHAR(200),

    -- Contact / Interview
    contact_no VARCHAR(50),
    date_of_interview DATE,
    interviewed_by_name VARCHAR(150),
    interviewed_by_position VARCHAR(150),

    -- Employment Information
    employment_status VARCHAR(50),
    occupation VARCHAR(100),
    employer VARCHAR(150),
    monthly_income DECIMAL(12,2),

    job_type varchar(255),
    

    contract_type varchar(255),
    

    work_place_luisiana BOOLEAN DEFAULT FALSE,
    work_place_other BOOLEAN DEFAULT FALSE,
    work_place_other_text VARCHAR(150),

    -- Underemployed Reasons
    underemployed_Reason varchar(255),
    

    -- Unemployed Reasons
    unemployed_reason varchar(255),
    unemployed_other VARCHAR(150),

    -- OFW Information
    ofw_current BOOLEAN DEFAULT FALSE,
    ofw_former BOOLEAN DEFAULT FALSE,
    ofw_country VARCHAR(100),
    ofw_occupation VARCHAR(150),
    ofw_contract_period VARCHAR(50),
    ofw_return_abroad ENUM('Yes','No') DEFAULT NULL,
    ofw_peso_interest ENUM('Yes','No') DEFAULT NULL,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- =========================================================
-- 2. YOUTH PROFILES TABLE
-- =========================================================
CREATE TABLE youth_profiles (
    id INT AUTO_INCREMENT PRIMARY KEY,
    respondent_id VARCHAR(50) NOT NULL,
    last_grade VARCHAR(50),
    reason_leaving_school VARCHAR(255),
    other_reason VARCHAR(255),
    als_interest ENUM('Yes','No') DEFAULT 'No',
    voter_status varchar(50),
    status ENUM('Active','Inactive') DEFAULT 'Inactive',
    member_org ENUM('Yes','No') DEFAULT 'No',
    org_name VARCHAR(100),
    org_interest VARCHAR(100),
    sk_suggestion VARCHAR(255),

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (respondent_id) REFERENCES respondents(respondent_id) ON DELETE CASCADE
);

-- =========================================================
-- 3. CHILDREN PROFILES TABLE
-- =========================================================
CREATE TABLE children_profiles (
    id INT AUTO_INCREMENT PRIMARY KEY,
    resident_id VARCHAR(50) UNIQUE NOT NULL,
    respondent_id VARCHAR(50) NOT NULL,
    last_name VARCHAR(100),
    first_name VARCHAR(100),
    middle_name VARCHAR(100),
    ext_name VARCHAR(20),
    age INT,
    sex ENUM('Male','Female') DEFAULT NULL,
    has_birth_cert BOOLEAN DEFAULT FALSE,
    immunization_status ENUM('Complete','Incomplete','None') DEFAULT 'None',
    attends_school BOOLEAN DEFAULT FALSE,
    school_name VARCHAR(150),
    grade_level VARCHAR(50),
    health_problems VARCHAR(255),

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (respondent_id) REFERENCES respondents(respondent_id) ON DELETE CASCADE
);

SHOW TABLES;
