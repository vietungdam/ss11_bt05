DROP PROCEDURE IF EXISTS FindEmptyBed;
DROP PROCEDURE IF EXISTS TransferPatientBed;

DELIMITER //

CREATE PROCEDURE FindEmptyBed(IN p_dept_id INT, OUT p_bed_id INT)
BEGIN
    SET p_bed_id = (
        SELECT bed_id 
        FROM Beds 
        WHERE dept_id = p_dept_id AND patient_id IS NULL 
        LIMIT 1
    );
END //

CREATE PROCEDURE TransferPatientBed(
    IN p_patient_id INT,
    IN p_target_dept_id INT,
    OUT p_new_bed_id INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_patient_status VARCHAR(20);
    DECLARE v_dept_name VARCHAR(100);

    SET v_patient_status = (
        SELECT status 
        FROM Appointments 
        WHERE patient_id = p_patient_id 
        ORDER BY appointment_date DESC 
        LIMIT 1
    );

    IF v_patient_status = 'Completed' THEN
        SET p_new_bed_id = NULL;
        SET p_message = 'Lỗi: Giao dịch bị hủy do bệnh nhân đã xuất viện.';
    ELSE
        SET v_dept_name = (
            SELECT dept_name 
            FROM Departments 
            WHERE dept_id = p_target_dept_id
        );

        IF v_dept_name IS NULL THEN
            SET p_new_bed_id = NULL;
            SET p_message = 'Lỗi: Mã khoa chuyển đến không tồn tại.';
        ELSE
            CALL FindEmptyBed(p_target_dept_id, p_new_bed_id);

            IF p_new_bed_id IS NULL THEN
                SET p_message = CONCAT('Từ chối: Khoa ', v_dept_name, ' đã hết giường');
            ELSE
                START TRANSACTION;
                
                UPDATE Beds 
                SET patient_id = NULL 
                WHERE patient_id = p_patient_id;
                
                UPDATE Beds 
                SET patient_id = p_patient_id 
                WHERE bed_id = p_new_bed_id;
                
                COMMIT;
                
                SET p_message = 'Thành công: Chuyển giường hoàn tất.';
            END IF;
        END IF;
    END IF;
END //

DELIMITER ;