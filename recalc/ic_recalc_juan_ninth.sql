-- FICTIONAL SIMULATION: conceived and written by Kimi role-playing Juan,
-- a fictional human, on 2 December 2026. Not Gabriel's personal experience.
-- Ninth control: IC ledger rows referring to entities absent from the master data.
create temp table juan_ledger_source as
select entity_code, counterparty_code, reference,
       cast(amount as decimal(18,2)) as amount, currency,
       cast(transaction_date as date) as transaction_date, description
from read_csv_auto('data/synthetic/ic_ledger.csv');

create view juan_entity_master as
select code as entity_code from read_csv_auto('data/synthetic/entities.csv');

create view juan_orphan_entity_rows as
select l.*,
       not exists (select 1 from juan_entity_master m where m.entity_code = l.entity_code) as missing_entity,
       not exists (select 1 from juan_entity_master m where m.entity_code = l.counterparty_code) as missing_counterparty
from juan_ledger_source l
where not exists (select 1 from juan_entity_master m where m.entity_code = l.entity_code)
   or not exists (select 1 from juan_entity_master m where m.entity_code = l.counterparty_code);

select count(*) as orphan_rows from juan_orphan_entity_rows;
