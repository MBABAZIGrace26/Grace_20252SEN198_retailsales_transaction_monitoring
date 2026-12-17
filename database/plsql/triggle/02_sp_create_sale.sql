-- ============================================================
-- Name       : Grace
-- Student ID : 20252SEN198
-- Group      : mon
-- Project    : Retail Sales and Transaction Manager
-- PDB        : mon_20252sen198_grace_rsm_db
-- Script     : 02_sp_create_sale.sql
-- Run as     : grace_admin (connected to the PDB)
-- ============================================================
-- Creates the sale header. OUT: new sale_id. Lines are added with sp_add_sale_item. No COMMIT.
CREATE OR REPLACE PROCEDURE sp_create_sale (
  p_receipt_no   IN  sale.receipt_no%TYPE,
  p_customer_id  IN  sale.customer_id%TYPE,
  p_employee_id  IN  sale.employee_id%TYPE,
  p_sale_date    IN  sale.sale_date%TYPE DEFAULT SYSDATE,
  p_sale_id      OUT sale.sale_id%TYPE
) IS
  v_count NUMBER;
BEGIN
  SAVEPOINT sv_create_sale;
  p_sale_id := NULL;
  IF p_receipt_no IS NULL OR TRIM(p_receipt_no) IS NULL THEN
    RAISE_APPLICATION_ERROR(-20017, 'Receipt number is required.');
  END IF;
  SELECT COUNT(*) INTO v_count FROM customer WHERE customer_id = p_customer_id;
  IF v_count = 0 THEN RAISE_APPLICATION_ERROR(-20014, 'Customer ' || p_customer_id || ' does not exist.'); END IF;
  SELECT COUNT(*) INTO v_count FROM employee WHERE employee_id = p_employee_id;
  IF v_count = 0 THEN RAISE_APPLICATION_ERROR(-20014, 'Employee ' || p_employee_id || ' does not exist.'); END IF;

  INSERT INTO sale (receipt_no, customer_id, employee_id, sale_date)
  VALUES (TRIM(p_receipt_no), p_customer_id, p_employee_id, NVL(p_sale_date, SYSDATE))
  RETURNING sale_id INTO p_sale_id;
EXCEPTION
  WHEN DUP_VAL_ON_INDEX THEN
    ROLLBACK TO sv_create_sale;
    p_sale_id := NULL;
    RAISE_APPLICATION_ERROR(-20005, 'Receipt ' || p_receipt_no || ' already exists.');
  WHEN OTHERS THEN
    ROLLBACK TO sv_create_sale;
    p_sale_id := NULL;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN
      RAISE;
    END IF;
    RAISE_APPLICATION_ERROR(-20099, 'sp_create_sale failed: ' || SQLERRM);
END sp_create_sale;
/
SHOW ERRORS
