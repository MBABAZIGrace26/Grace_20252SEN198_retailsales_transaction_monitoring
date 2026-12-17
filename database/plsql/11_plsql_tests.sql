
SET SERVEROUTPUT ON SIZE UNLIMITED
DELETE FROM test_result;
COMMIT;

DECLARE
  v_cat category.category_id%TYPE;  v_emp employee.employee_id%TYPE;
  v_p1 product.product_id%TYPE;     v_p2 product.product_id%TYPE;   v_p3 product.product_id%TYPE;
  v_cust customer.customer_id%TYPE;
  v_s1 sale.sale_id%TYPE;  v_s2 sale.sale_id%TYPE;  v_s_empty sale.sale_id%TYPE;  v_s3 sale.sale_id%TYPE;
  v_line NUMBER;  v_amt payment.amount%TYPE;  v_n NUMBER;  v_txt VARCHAR2(300);  v_stock NUMBER;  v_err VARCHAR2(20);

  PROCEDURE rec (p_id VARCHAR2, p_sub VARCHAR2, p_desc VARCHAR2, p_exp VARCHAR2, p_act VARCHAR2) IS
  BEGIN tst_record(p_id, p_sub, p_desc, p_exp, p_act); END;

  -- error test: runs a PL/SQL block text, records the SQLCODE (or 'no error')
  PROCEDURE chk (p_id VARCHAR2, p_sub VARCHAR2, p_desc VARCHAR2, p_exp VARCHAR2, p_block VARCHAR2) IS
  BEGIN
    EXECUTE IMMEDIATE p_block;
    tst_record(p_id, p_sub, p_desc, p_exp, 'no error');
  EXCEPTION WHEN OTHERS THEN
    tst_record(p_id, p_sub, p_desc, p_exp, TO_CHAR(SQLCODE));
  END;

  FUNCTION stock_of (p_pid NUMBER) RETURN NUMBER IS v NUMBER;
  BEGIN SELECT stock_qty INTO v FROM product WHERE product_id = p_pid; RETURN v; END;
BEGIN
  ---------------------------------------------------------------- settings the tests need (only missing keys are added; rolled back at the end)
  INSERT INTO app_setting (setting_key, setting_value, description)
  SELECT k, v, d FROM (
    SELECT 'LOW_STOCK_THRESHOLD' AS k, '10'     AS v, 'Low-stock threshold' AS d FROM dual UNION ALL
    SELECT 'MAX_PRICE_CHANGE_PCT',      '50',          'Max price change percent' FROM dual UNION ALL
    SELECT 'TIER_SILVER_MIN',           '100000',      'SILVER tier minimum'      FROM dual UNION ALL
    SELECT 'TIER_GOLD_MIN',             '500000',      'GOLD tier minimum'        FROM dual)
  WHERE k NOT IN (SELECT setting_key FROM app_setting);
  
 
  ---------------------------------------------------------------- test data
  INSERT INTO category (category_name) VALUES ('ZZ Test Category') RETURNING category_id INTO v_cat;
  INSERT INTO employee (full_name) VALUES ('Zz Test Cashier') RETURNING employee_id INTO v_emp;
  INSERT INTO product (product_name, category_id, unit_price, stock_qty) VALUES ('ZZ Test Product 1', v_cat, 100, 5) RETURNING product_id INTO v_p1;
  INSERT INTO product (product_name, category_id, unit_price, stock_qty) VALUES ('ZZ Test Product 2', v_cat,  50, 2) RETURNING product_id INTO v_p2;
  INSERT INTO product (product_name, category_id, unit_price, stock_qty, status) VALUES ('ZZ Test Product 3', v_cat, 10, 5, 'DISCONTINUED') RETURNING product_id INTO v_p3;

  ---------------------------------------------------------------- fn_normalize_phone
  rec('NP-01','fn_normalize_phone','spaces/dashes removed, +250 becomes 0','0788123456', fn_normalize_phone('+250 788-123-456'));
  rec('NP-02','fn_normalize_phone','10 digits local number','0788123456', fn_normalize_phone('0788123456'));
  rec('NP-03','fn_normalize_phone','boundary: exactly 9 digits','078812345', fn_normalize_phone('078812345'));
  chk('NP-04','fn_normalize_phone','boundary: 8 digits rejected','-20011','DECLARE v VARCHAR2(50); BEGIN v := fn_normalize_phone(''07881234''); END;');
  chk('NP-05','fn_normalize_phone','boundary: 16 digits rejected','-20011','DECLARE v VARCHAR2(50); BEGIN v := fn_normalize_phone(''1234567890123456''); END;');
  chk('NP-06','fn_normalize_phone','letters only rejected','-20011','DECLARE v VARCHAR2(50); BEGIN v := fn_normalize_phone(''abc''); END;');
  chk('NP-07','fn_normalize_phone','NULL rejected','-20011','DECLARE v VARCHAR2(50); BEGIN v := fn_normalize_phone(NULL); END;');
  rec('NP-08','fn_normalize_phone','250 without + becomes 0 form','0788123456', fn_normalize_phone('250788123456'));

  ---------------------------------------------------------------- fn_check_stock (product 1 has 5)
  rec('CS-01','fn_check_stock','quantity below stock (2 of 5)','Y', fn_check_stock(v_p1, 2));
  rec('CS-02','fn_check_stock','boundary: quantity = stock (5 of 5)','Y', fn_check_stock(v_p1, 5));
  rec('CS-03','fn_check_stock','boundary: stock + 1 (6 of 5)','N', fn_check_stock(v_p1, 6));
  rec('CS-04','fn_check_stock','quantity 0','N', fn_check_stock(v_p1, 0));
  rec('CS-05','fn_check_stock','unknown product','N', fn_check_stock(-1, 1));

  ---------------------------------------------------------------- fn_get_setting
  SELECT setting_value INTO v_txt FROM app_setting WHERE setting_key = 'LOW_STOCK_THRESHOLD';
  rec('GS-01','fn_get_setting','existing setting (key given in lower case)', v_txt, fn_get_setting('low_stock_threshold'));
  rec('GS-02','fn_get_setting','missing setting with default','7', fn_get_setting('NO_SUCH_KEY', '7'));
  chk('GS-03','fn_get_setting','missing setting, no default','-20010','DECLARE v VARCHAR2(50); BEGIN v := fn_get_setting(''NO_SUCH_KEY''); END;');

  ---------------------------------------------------------------- sp_add_customer
  sp_add_customer('  zz test customer ', '+250 700-000-001', 'ZZ.Test@Mail.com', 'Kigali', v_cust);
  SELECT full_name || '|' || phone || '|' || email INTO v_txt FROM customer WHERE customer_id = v_cust;
  rec('AC-01','sp_add_customer','valid customer cleaned and stored (+250 form converted)','Zz Test Customer|0700000001|zz.test@mail.com', v_txt);
  chk('AC-02','sp_add_customer','duplicate phone rejected','-20005','DECLARE i NUMBER; BEGIN sp_add_customer(''Other'',''+250700000001'',NULL,NULL,i); END;');
  chk('AC-03','sp_add_customer','invalid phone rejected','-20011','DECLARE i NUMBER; BEGIN sp_add_customer(''Other'',''12'',NULL,NULL,i); END;');
  chk('AC-04','sp_add_customer','empty name rejected','-20017','DECLARE i NUMBER; BEGIN sp_add_customer(''  '',''+250700000002'',NULL,NULL,i); END;');

  ---------------------------------------------------------------- sp_create_sale
  sp_create_sale('ZZ-T-001', v_cust, v_emp, SYSDATE, v_s1);
  sp_create_sale('ZZ-T-002', v_cust, v_emp, SYSDATE, v_s2);
  sp_create_sale('ZZ-T-003', v_cust, v_emp, SYSDATE, v_s_empty);
  SELECT status INTO v_txt FROM sale WHERE sale_id = v_s1;
  rec('SC-01','sp_create_sale','valid sale gets default status','COMPLETED', v_txt);
  chk('SC-02','sp_create_sale','duplicate receipt rejected','-20005','DECLARE i NUMBER; BEGIN sp_create_sale(''ZZ-T-001'','||v_cust||','||v_emp||',SYSDATE,i); END;');
  chk('SC-03','sp_create_sale','unknown customer rejected','-20014','DECLARE i NUMBER; BEGIN sp_create_sale(''ZZ-T-X1'',-1,'||v_emp||',SYSDATE,i); END;');
  chk('SC-04','sp_create_sale','unknown employee rejected','-20014','DECLARE i NUMBER; BEGIN sp_create_sale(''ZZ-T-X2'','||v_cust||',-1,SYSDATE,i); END;');
  chk('SC-05','sp_create_sale','empty receipt rejected','-20017','DECLARE i NUMBER; BEGIN sp_create_sale(NULL,'||v_cust||','||v_emp||',SYSDATE,i); END;');

  ---------------------------------------------------------------- sp_add_sale_item (product 1: stock 5, price 100)
  sp_add_sale_item(v_s1, v_p1, 2, v_line);
  rec('AI-01','sp_add_sale_item','normal: 2 units -> line total and stock','200|3', v_line || '|' || stock_of(v_p1));
  sp_add_sale_item(v_s1, v_p1, 3, v_line);
  rec('AI-02','sp_add_sale_item','boundary: quantity = remaining stock','300|0', v_line || '|' || stock_of(v_p1));
  chk('AI-03','sp_add_sale_item','stock exhausted: one more rejected','-20003','DECLARE l NUMBER; BEGIN sp_add_sale_item('||v_s1||','||v_p1||',1,l); END;');
  rec('AI-04','sp_add_sale_item','failed call leaves stock unchanged','0', TO_CHAR(stock_of(v_p1)));
  chk('AI-05','sp_add_sale_item','quantity 0 rejected','-20001','DECLARE l NUMBER; BEGIN sp_add_sale_item('||v_s1||','||v_p2||',0,l); END;');
  chk('AI-06','sp_add_sale_item','negative quantity rejected','-20001','DECLARE l NUMBER; BEGIN sp_add_sale_item('||v_s1||','||v_p2||',-1,l); END;');
  chk('AI-07','sp_add_sale_item','discontinued product rejected','-20007','DECLARE l NUMBER; BEGIN sp_add_sale_item('||v_s1||','||v_p3||',1,l); END;');
  chk('AI-08','sp_add_sale_item','unknown product rejected','-20002','DECLARE l NUMBER; BEGIN sp_add_sale_item('||v_s1||',-1,1,l); END;');
  chk('AI-09','sp_add_sale_item','unknown sale rejected','-20004','DECLARE l NUMBER; BEGIN sp_add_sale_item(-1,'||v_p2||',1,l); END;');
  SELECT COUNT(*) || '|' || MAX(quantity) INTO v_txt FROM sale_item WHERE sale_id = v_s1;
  rec('AI-10','sp_add_sale_item','same product twice is merged into one line','1|5', v_txt);

  ---------------------------------------------------------------- fn_get_sale_total
  rec('ST-01','fn_get_sale_total','5 x 100','500', TO_CHAR(fn_get_sale_total(v_s1)));
  rec('ST-02','fn_get_sale_total','sale without items','0', TO_CHAR(fn_get_sale_total(v_s_empty)));
  chk('ST-03','fn_get_sale_total','unknown sale','-20004','DECLARE t NUMBER; BEGIN t := fn_get_sale_total(-1); END;');

  ---------------------------------------------------------------- sp_record_payment
  sp_add_sale_item(v_s2, v_p2, 1, v_line);
  v_amt := NULL;
  sp_record_payment(v_s1, 'cash', v_amt);
  SELECT COUNT(*) INTO v_n FROM payment WHERE sale_id = v_s1;
  rec('PY-01','sp_record_payment','NULL amount is filled with the total (IN OUT)','500|1', v_amt || '|' || v_n);
  chk('PY-02','sp_record_payment','second payment for same sale rejected','-20005','DECLARE a NUMBER; BEGIN sp_record_payment('||v_s1||',''CASH'',a); END;');
  chk('PY-03','sp_record_payment','amount 40 vs total 50 rejected','-20009','DECLARE a NUMBER := 40; BEGIN sp_record_payment('||v_s2||',''CASH'',a); END;');
  chk('PY-04','sp_record_payment','invalid method BARTER rejected','-20015','DECLARE a NUMBER; BEGIN sp_record_payment('||v_s2||',''BARTER'',a); END;');
  chk('PY-05','sp_record_payment','sale without items rejected','-20008','DECLARE a NUMBER; BEGIN sp_record_payment('||v_s_empty||',''CASH'',a); END;');
  chk('PY-06','sp_record_payment','unknown sale rejected','-20004','DECLARE a NUMBER; BEGIN sp_record_payment(-1,''CASH'',a); END;');
  chk('PY-08','sp_record_payment','NULL method rejected','-20016','DECLARE a NUMBER; BEGIN sp_record_payment('||v_s2||',NULL,a); END;');
  v_amt := 50;
  sp_record_payment(v_s2, 'mobile_money', v_amt);
  SELECT method INTO v_txt FROM payment WHERE sale_id = v_s2;
  rec('PY-07','sp_record_payment','exact amount accepted, method upper-cased','50|MOBILE_MONEY', v_amt || '|' || v_txt);

  ---------------------------------------------------------------- pkg_retail_ops.customer_tier (customer has completed sale s2 = 50 and s1 = 500 => 550)
  UPDATE app_setting SET setting_value = '10000' WHERE setting_key = 'TIER_GOLD_MIN';
  UPDATE app_setting SET setting_value = '550'   WHERE setting_key = 'TIER_SILVER_MIN';
  rec('CT-01','customer_tier','boundary: spent = SILVER minimum (550)','SILVER', pkg_retail_ops.customer_tier(v_cust));
  UPDATE app_setting SET setting_value = '551'   WHERE setting_key = 'TIER_SILVER_MIN';
  rec('CT-02','customer_tier','boundary: spent = minimum - 1','BRONZE', pkg_retail_ops.customer_tier(v_cust));
  UPDATE app_setting SET setting_value = '550'   WHERE setting_key = 'TIER_GOLD_MIN';
  rec('CT-03','customer_tier','boundary: spent = GOLD minimum','GOLD', pkg_retail_ops.customer_tier(v_cust));
  chk('CT-04','customer_tier','unknown customer','-20014','DECLARE t VARCHAR2(20); BEGIN t := pkg_retail_ops.customer_tier(-1); END;');

  ---------------------------------------------------------------- sp_cancel_sale
  sp_cancel_sale(v_s1, v_n);
  SELECT status INTO v_txt FROM sale WHERE sale_id = v_s1;
  rec('CN-01','sp_cancel_sale','cancel restores stock and status','1|CANCELLED|5', v_n || '|' || v_txt || '|' || stock_of(v_p1));
  chk('CN-02','sp_cancel_sale','cancel an already cancelled sale','-20006','DECLARE n NUMBER; BEGIN sp_cancel_sale('||v_s1||',n); END;');
  chk('CN-03','sp_cancel_sale','unknown sale','-20004','DECLARE n NUMBER; BEGIN sp_cancel_sale(-1,n); END;');
  UPDATE app_setting SET setting_value = '500000' WHERE setting_key = 'TIER_GOLD_MIN';
  UPDATE app_setting SET setting_value = '100000' WHERE setting_key = 'TIER_SILVER_MIN';

  ---------------------------------------------------------------- pkg_retail_ops.restock_product / adjust prices / report
  pkg_retail_ops.restock_product(v_p1, 10);
  rec('RS-01','restock_product','+10 on stock 5','15', TO_CHAR(stock_of(v_p1)));
  chk('RS-02','restock_product','quantity 0 rejected','-20001','BEGIN pkg_retail_ops.restock_product('||v_p1||',0); END;');
  chk('RS-03','restock_product','unknown product','-20002','BEGIN pkg_retail_ops.restock_product(-1,5); END;');

  pkg_retail_ops.adjust_category_prices(v_cat, 10, v_n);
  SELECT unit_price INTO v_line FROM product WHERE product_id = v_p1;
  rec('PR-01','adjust_category_prices','+10%: 2 active products, 100 -> 110','2|110', v_n || '|' || v_line);
  SELECT unit_price INTO v_line FROM product WHERE product_id = v_p3;
  rec('PR-02','adjust_category_prices','discontinued product price untouched','10', TO_CHAR(v_line));
  pkg_retail_ops.adjust_category_prices(v_cat, -50, v_n);
  SELECT unit_price INTO v_line FROM product WHERE product_id = v_p1;
  rec('PR-03','adjust_category_prices','boundary: -50% (maximum) accepted, 110 -> 55','2|55', v_n || '|' || v_line);
  chk('PR-04','adjust_category_prices','boundary: 50.01% rejected','-20012','DECLARE n NUMBER; BEGIN pkg_retail_ops.adjust_category_prices('||v_cat||',50.01,n); END;');
  chk('PR-05','adjust_category_prices','0% rejected','-20012','DECLARE n NUMBER; BEGIN pkg_retail_ops.adjust_category_prices('||v_cat||',0,n); END;');
  chk('PR-06','adjust_category_prices','unknown category','-20013','DECLARE n NUMBER; BEGIN pkg_retail_ops.adjust_category_prices(-1,10,n); END;');
  chk('LR-01','low_stock_report','report runs without error','no error','BEGIN pkg_retail_ops.low_stock_report(5); END;');

  ---------------------------------------------------------------- TRANSACTION: failure part-way leaves data unchanged
  v_stock := stock_of(v_p2);                          -- stock before the multi-step operation (1)
  BEGIN
    SAVEPOINT sv_test_atomic;
    sp_create_sale('ZZ-T-ATOM', v_cust, v_emp, SYSDATE, v_s3);          -- step 1 succeeds
    sp_add_sale_item(v_s3, v_p2, 1, v_line);                            -- step 2 succeeds (stock 1 -> 0)
    sp_add_sale_item(v_s3, v_p2, 5, v_line);                            -- step 3 FAILS (-20003)
  EXCEPTION WHEN OTHERS THEN
    v_err := TO_CHAR(SQLCODE);
    ROLLBACK TO sv_test_atomic;                                         -- undo steps 1 and 2
  END;
  SELECT COUNT(*) INTO v_n FROM sale WHERE receipt_no = 'ZZ-T-ATOM';
  rec('TX-01','transaction','failure at step 3 rolls back steps 1-2 (error | sales left | stock)', '-20003|0|' || v_stock,
      v_err || '|' || v_n || '|' || stock_of(v_p2));

  ROLLBACK;  
EXCEPTION WHEN OTHERS THEN
  ROLLBACK;   
  DBMS_OUTPUT.PUT_LINE('Test run aborted: ' || SQLERRM);
  RAISE;
END;
/


SELECT object_type, object_name, status FROM user_objects
WHERE  object_type IN ('PROCEDURE','FUNCTION','PACKAGE','PACKAGE BODY')
AND    object_name NOT IN ('FN_CHECK_STOCK','FN_GET_SALE_TOTAL','FN_GET_SETTING','FN_NORMALIZE_PHONE',
                           'PKG_RETAIL_OPS','SP_ADD_CUSTOMER','SP_ADD_SALE_ITEM','SP_CANCEL_SALE',
                           'SP_CREATE_SALE','SP_RECORD_PAYMENT','TST_RECORD');
                           
                           
                           
SELECT 'fn_normalize_phone' AS fix, TO_CHAR(COUNT(*)) AS found FROM user_source
WHERE  name = 'FN_NORMALIZE_PHONE' AND UPPER(text) LIKE '%ELSIF%250%'
UNION ALL
SELECT 'sp_record_payment', TO_CHAR(COUNT(*)) FROM user_source
WHERE  name = 'SP_RECORD_PAYMENT' AND text LIKE '%-20016%'
UNION ALL
SELECT 'sp_add_sale_item', TO_CHAR(COUNT(*)) FROM user_source
WHERE  name = 'SP_ADD_SALE_ITEM' AND UPPER(text) LIKE '%SELECT UNIT_PRICE INTO V_PRICE FROM SALE_ITEM%'
UNION ALL
SELECT 'pkg body (low_stock)', TO_CHAR(COUNT(*)) FROM user_source
WHERE  name = 'PKG_RETAIL_OPS' AND type = 'PACKAGE BODY' AND text LIKE '%v_threshold := NVL(p_threshold%';
       

SELECT TO_CHAR(COUNT(*)) AS total FROM test_result;