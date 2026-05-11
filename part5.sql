CREATE TABLE Medicines (
    medicine_id INT PRIMARY KEY,
    name        VARCHAR(100),
    price       DECIMAL(10,2),
    stock       INT
);

CREATE TABLE Patient_Invoices (
    patient_id INT PRIMARY KEY,
    total_due  DECIMAL(10,2) DEFAULT 0
);

INSERT INTO Medicines VALUES
    (1, 'Paracetamol', 5000.00,  100),
    (2, 'Amoxicillin', 15000.00, 5),
    (3, 'Ibuprofen',   8000.00,  50);

INSERT INTO Patient_Invoices VALUES
    (101, 0),
    (102, 0),
    (103, 0);


DELIMITER //

CREATE PROCEDURE ProcessPrescription(
    IN  p_patient_id   INT,
    IN  p_medicine_id  INT,
    IN  p_quantity     INT,
    IN  p_discount_code VARCHAR(50),
    OUT p_status_msg   VARCHAR(255)
)
BEGIN
    DECLARE v_price  DECIMAL(10,2);
    DECLARE v_stock  INT;
    DECLARE v_amount DECIMAL(10,2);
    DECLARE v_final  DECIMAL(10,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_status_msg = 'Thất bại: Lỗi hệ thống, giao dịch đã bị hủy.';
    END;

    -- Chặn số lượng âm hoặc bằng 0 để tránh sai lệch tồn kho
    IF p_quantity IS NULL OR p_quantity <= 0 THEN
        SET p_status_msg = 'Thất bại: Số lượng không hợp lệ.';
        LEAVE ProcessPrescription;
    END IF;

    SELECT price, stock
    INTO   v_price, v_stock
    FROM   Medicines
    WHERE  medicine_id = p_medicine_id;

    IF v_stock < p_quantity THEN
        SET p_status_msg = 'Thất bại: Kho không đủ thuốc.';
        LEAVE ProcessPrescription;
    END IF;

    SET v_amount = p_quantity * v_price;

    IF p_discount_code = 'NV-RIKKEI' THEN
        SET v_final = v_amount * 0.5;
    ELSE
        SET v_final = v_amount;
    END IF;

    START TRANSACTION;

        UPDATE Medicines
        SET    stock = stock - p_quantity
        WHERE  medicine_id = p_medicine_id;

        UPDATE Patient_Invoices
        SET    total_due = total_due + v_final
        WHERE  patient_id = p_patient_id;

    COMMIT;

    SET p_status_msg = 'Thành công: Đã xử lý đơn thuốc.';

END //

DELIMITER ;


CALL ProcessPrescription(101, 1, 10, NULL, @msg);
SELECT @msg AS Status;
SELECT stock FROM Medicines WHERE medicine_id = 1;
SELECT total_due FROM Patient_Invoices WHERE patient_id = 101;

CALL ProcessPrescription(102, 3, 4, 'NV-RIKKEI', @msg);
SELECT @msg AS Status;
SELECT stock FROM Medicines WHERE medicine_id = 3;
SELECT total_due FROM Patient_Invoices WHERE patient_id = 102;


CALL ProcessPrescription(103, 2, 10, NULL, @msg);
SELECT @msg AS Status;
SELECT stock FROM Medicines WHERE medicine_id = 2;
SELECT total_due FROM Patient_Invoices WHERE patient_id = 103;