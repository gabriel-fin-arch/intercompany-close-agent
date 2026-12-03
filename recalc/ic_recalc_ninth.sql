-- Orphan-entity control: conceived and written by Gabriel with AI assistance,
-- on 2 December 2026. AI-generated content; not evidence of human authorship.
-- Ninth control: IC ledger rows referring to entities absent from the master data.
create temp table orphan_ledger_source as
select entity_code, counterparty_code, reference,
       cast(amount as decimal(18,2)) as amount, currency,
       cast(transaction_date as date) as transaction_date, description
from read_csv_auto('data/synthetic/ic_ledger.csv');

create view entity_master_register as
select code as entity_code from read_csv_auto('data/synthetic/entities.csv');

create view orphan_entity_rows as
select l.*,
       not exists (select 1 from entity_master_register m where m.entity_code = l.entity_code) as missing_entity,
       not exists (select 1 from entity_master_register m where m.entity_code = l.counterparty_code) as missing_counterparty
from orphan_ledger_source l
where not exists (select 1 from entity_master_register m where m.entity_code = l.entity_code)
   or not exists (select 1 from entity_master_register m where m.entity_code = l.counterparty_code);

select count(*) as orphan_rows from orphan_entity_rows;
