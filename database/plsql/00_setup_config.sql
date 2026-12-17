-- ============================================================
-- Name       : Grace
-- Student ID : 20252SEN198
-- Group      : mon
-- Project    : Retail Sales and Transaction Manager
-- PDB        : mon_20252sen198_grace_rsm_db
-- Script     : 00_setup_config.sql
-- Run as     : grace_admin (connected to the PDB)
-- ============================================================
-- Business settings that may change are stored in a table, not written in the code.
CREATE TABLE app_setting (
  setting_key    VARCHAR2(40)  CONSTRAINT nn_app_setting_key   NOT NULL,
  setting_value  VARCHAR2(100) CONSTRAINT nn_app_setting_value NOT NULL,
  description    VARCHAR2(200)
) TABLESPACE retail_data;

ALTER TABLE app_setting ADD CONSTRAINT pk_app_setting PRIMARY KEY (setting_key) USING INDEX TABLESPACE retail_idx;

-- !! Adjust the money thresholds to the scale of YOUR data (check: SELECT * FROM vw_customer_spending) !!
INSERT INTO app_setting VALUES ('LOW_STOCK_THRESHOLD',  '10',     'Products at or below this stock level appear in the low-stock report');
INSERT INTO app_setting VALUES ('MAX_PRICE_CHANGE_PCT', '50',     'Largest allowed price change (percent, up or down) in one operation');
INSERT INTO app_setting VALUES ('TIER_SILVER_MIN',      '100000', 'Total completed spending needed for SILVER tier');
INSERT INTO app_setting VALUES ('TIER_GOLD_MIN',        '500000', 'Total completed spending needed for GOLD tier');
COMMIT;

SELECT * FROM app_setting;
