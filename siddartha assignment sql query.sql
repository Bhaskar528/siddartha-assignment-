DROP TABLE IF EXISTS fact_trade_shipments;

CREATE TABLE fact_trade_shipments (
    PORT_CODE VARCHAR(50),
    DATE VARCHAR(50),
    IEC VARCHAR(50),
    HS_CODE VARCHAR(50),
    GOODS_DESCRIPTION TEXT,
    Master_category VARCHAR(100),
    Model_Name VARCHAR(150),
    Model_Number VARCHAR(150),
    Capacity VARCHAR(50),
    Qty VARCHAR(50),
    Unit_of_measure VARCHAR(50),
    Price VARCHAR(50),
    Unit VARCHAR(50),
    Unit_Price_INR VARCHAR(50),
    TOTAL_VALUE_INR VARCHAR(50),
    Unit_Price_USD VARCHAR(50),
    TOTAL_VALUE_USD VARCHAR(50),
    DUTY_PAID_INR VARCHAR(50),
    embedded_qty VARCHAR(50),
    embedded_qty_unit_raw VARCHAR(50),
    embedded_currency VARCHAR(50),
    embedded_unit_price_usd VARCHAR(50),
    material_type VARCHAR(50),
    capacity_spec VARCHAR(50),
    model_name_parsed VARCHAR(150),
    model_number_parsed VARCHAR(150),
    unit_main_std VARCHAR(50),
    embedded_qty_unit_std VARCHAR(50),
    Grand_Total_INR VARCHAR(50),
    Landed_Cost_Per_Unit_INR VARCHAR(50),
    Category VARCHAR(100),
    shipment_date VARCHAR(50),
    shipment_year VARCHAR(10)
);


LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/output_clean.csv'
INTO TABLE fact_trade_shipments
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

ALTER TABLE fact_trade_shipments MODIFY unit_main_std VARCHAR(200);

ALTER TABLE fact_trade_shipments MODIFY Unit VARCHAR(100);
ALTER TABLE fact_trade_shipments MODIFY material_type VARCHAR(200);
ALTER TABLE fact_trade_shipments MODIFY capacity_spec VARCHAR(200);
ALTER TABLE fact_trade_shipments MODIFY Model_Name VARCHAR(200);
ALTER TABLE fact_trade_shipments MODIFY Model_Number VARCHAR(200);

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/output_clean.csv'
INTO TABLE fact_trade_shipments
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

ALTER TABLE fact_trade_shipments MODIFY shipment_year VARCHAR(50);

TRUNCATE TABLE fact_trade_shipments;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/output_clean.csv'
INTO TABLE fact_trade_shipments
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

CREATE TABLE fact_trade_shipments LIKE output_clean;




TRUNCATE TABLE fact_trade_shipments;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/output_clean.csv'
INTO TABLE fact_trade_shipments
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

DROP TABLE IF EXISTS fact_trade_shipments;

CREATE TABLE fact_trade_shipments LIKE output_clean;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/output_clean.csv'
INTO TABLE fact_trade_shipments
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

ALTER TABLE fact_trade_shipments MODIFY embedded_qty VARCHAR(50);

ALTER TABLE fact_trade_shipments MODIFY Qty VARCHAR(50);
ALTER TABLE fact_trade_shipments MODIFY QUANTITY VARCHAR(50);
ALTER TABLE fact_trade_shipments MODIFY UNIT_PRICE_INR VARCHAR(50);
ALTER TABLE fact_trade_shipments MODIFY TOTAL_VALUE_INR VARCHAR(50);
ALTER TABLE fact_trade_shipments MODIFY DUTY_PAID_INR VARCHAR(50);
ALTER TABLE fact_trade_shipments MODIFY Grand_Total_INR VARCHAR(50);
ALTER TABLE fact_trade_shipments MODIFY Landed_Cost_Per_Unit_INR VARCHAR(50);

TRUNCATE TABLE fact_trade_shipments;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/output_clean.csv'
INTO TABLE fact_trade_shipments
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

SELECT * FROM fact_trade_shipments;

SELECT CURRENT_USER();

ALTER USER 'root'@'localhost' IDENTIFIED WITH mysql_native_password BY 'Bhaskarc2468';
FLUSH PRIVILEGES;

SELECT host, user, plugin FROM mysql.user;

ALTER USER 'root'@'localhost' IDENTIFIED WITH mysql_native_password BY 'Bhaskarc2468';
FLUSH PRIVILEGES;




ALTER USER 'root'@'localhost'
IDENTIFIED WITH mysql_native_password BY 'Bhaskarc2468@';
FLUSH PRIVILEGES;

SELECT CURRENT_USER();








