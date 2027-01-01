-- Reconcile all 105 current CMS F2F/WOPD list entries to their item-specific implementation dates.
-- Keep the 46 PMD codes separately marked as statutory. L1833 has two distinct periods:
-- initial selection in 2022, removal in 2024, and re-addition in 2026.
create table if not exists private.dme_hcpcs_requirement_periods (
 id uuid primary key default gen_random_uuid(),
 requirement_id uuid not null references private.dme_hcpcs_requirements(id) on delete cascade,
 effective_from date not null,
 effective_through date,
 statutory boolean not null default false,
 source_reference text not null,
 source_url text not null,
 source_version text not null,
 period_metadata jsonb not null default '{}'::jsonb,
 created_at timestamptz not null default now(),
 constraint dme_hcpcs_requirement_periods_valid_dates check(effective_through is null or effective_through>=effective_from),
 constraint dme_hcpcs_requirement_periods_unique unique(requirement_id,effective_from)
);
create index if not exists dme_hcpcs_requirement_periods_lookup_idx on private.dme_hcpcs_requirement_periods(requirement_id,effective_from,effective_through);
alter table private.dme_hcpcs_requirement_periods enable row level security;
revoke all on private.dme_hcpcs_requirement_periods from public,anon,authenticated;
grant select,insert,update,delete on private.dme_hcpcs_requirement_periods to service_role;

with code_dates(code,dt,notice) as (values
 ('E0748','2022-04-13','87 FR 2051'),('L0648','2022-04-13','87 FR 2051'),('L0650','2022-04-13','87 FR 2051'),('L1832','2022-04-13','87 FR 2051'),('L1851','2022-04-13','87 FR 2051'),('L3960','2022-04-13','87 FR 2051'),
 ('L0631','2023-04-17','88 FR 2546'),('L0637','2023-04-17','88 FR 2546'),('L1843','2023-04-17','88 FR 2546'),('L1932','2023-04-17','88 FR 2546'),('L1940','2023-04-17','88 FR 2546'),('L1951','2023-04-17','88 FR 2546'),('L1960','2023-04-17','88 FR 2546'),('L1970','2023-04-17','88 FR 2546'),('L2005','2023-04-17','88 FR 2546'),('L2036','2023-04-17','88 FR 2546'),
 ('E0290','2024-08-12','89 FR 41324'),('E0301','2024-08-12','89 FR 41324'),('E0304','2024-08-12','89 FR 41324'),('E0760','2024-08-12','89 FR 41324'),('E0747','2024-08-12','89 FR 41324'),('L0635','2024-08-12','89 FR 41324'),('L0636','2024-08-12','89 FR 41324'),('L0638','2024-08-12','89 FR 41324'),('L0639','2024-08-12','89 FR 41324'),('L0640','2024-08-12','89 FR 41324'),('L0651','2024-08-12','89 FR 41324'),('L1845','2024-08-12','89 FR 41324'),('L1852','2024-08-12','89 FR 41324'),
 ('E0424','2026-04-13','91 FR 1250'),('E0431','2026-04-13','91 FR 1250'),('E0433','2026-04-13','91 FR 1250'),('E0434','2026-04-13','91 FR 1250'),('E0439','2026-04-13','91 FR 1250'),('E1390','2026-04-13','91 FR 1250'),('E1391','2026-04-13','91 FR 1250'),('E1392','2026-04-13','91 FR 1250'),
 ('E0194','2026-10-28','91 FR 47972'),('E0466','2026-10-28','91 FR 47972'),('E0467','2026-10-28','91 FR 47972'),('E0468','2026-10-28','91 FR 47972'),('E1161','2026-10-28','91 FR 47972'),('K0002','2026-10-28','91 FR 47972'),('K0003','2026-10-28','91 FR 47972'),('K0004','2026-10-28','91 FR 47972'),('K0005','2026-10-28','91 FR 47972'),('K0006','2026-10-28','91 FR 47972'),('K0007','2026-10-28','91 FR 47972'),('K0738','2026-10-28','91 FR 47972'),('K0831','2026-10-28','91 FR 47972'),('L0486','2026-10-28','91 FR 47972'),('L0456','2026-10-28','91 FR 47972'),('L0457','2026-10-28','91 FR 47972'),('L1833','2026-10-28','91 FR 47972'),('L1906','2026-10-28','91 FR 47972'),('L1933','2026-10-28','91 FR 47972'),('L1952','2026-10-28','91 FR 47972'),('L3761','2026-10-28','91 FR 47972'),('L3916','2026-10-28','91 FR 47972')
)
update private.dme_hcpcs_requirements h
set effective_from=d.dt::date,
 phase_metadata=h.phase_metadata || jsonb_build_object('individual_effective_date',d.dt,'effective_date_basis',d.notice,'statutory_pmd_requirement',false,'date_reconciled_from_federal_register',true)
from code_dates d,private.dme_rule_releases r
where h.release_id=r.id and r.release_version='CMS-F2F-WOPD-LIST-2026-10-28' and h.hcpcs_code=d.code;

-- The 46 PMD K-codes are statutory; exclude the six manual wheelchair codes and
-- the two other new K-coded items added in 2026.
update private.dme_hcpcs_requirements h
set effective_from=date '2022-04-13',
 phase_metadata=h.phase_metadata || jsonb_build_object('individual_effective_date','2022-04-13','effective_date_basis','87 FR 2051; Social Security Act §1834(a)(1)(E)(iv)','statutory_pmd_requirement',true,'date_reconciled_from_federal_register',true)
from private.dme_rule_releases r
where h.release_id=r.id and r.release_version='CMS-F2F-WOPD-LIST-2026-10-28'
and h.hcpcs_code like 'K%' and h.hcpcs_code not in ('K0002','K0003','K0004','K0005','K0006','K0007','K0738','K0831');

-- Persist one active period per current list item, retaining all notice provenance.
insert into private.dme_hcpcs_requirement_periods(requirement_id,effective_from,effective_through,statutory,source_reference,source_url,source_version,period_metadata)
select h.id,h.effective_from,null,coalesce((h.phase_metadata->>'statutory_pmd_requirement')::boolean,false),
 h.phase_metadata->>'effective_date_basis',
 case when h.phase_metadata->>'effective_date_basis' like '87 FR%' then 'https://www.cms.gov/files/document/required-face-face-encounter-written-order-prior-delivery-list.pdf'
 when h.phase_metadata->>'effective_date_basis' like '88 FR%' then 'https://www.govinfo.gov/content/pkg/FR-2023-01-17/html/2023-00718.htm'
 when h.phase_metadata->>'effective_date_basis' like '89 FR%' then 'https://www.govinfo.gov/content/pkg/FR-2024-05-13/html/2024-10356.htm'
 when h.phase_metadata->>'effective_date_basis' like '91 FR 1250%' then 'https://www.govinfo.gov/content/pkg/FR-2026-01-13/html/2026-00487.htm'
 else 'https://www.govinfo.gov/content/pkg/FR-2026-07-30/html/2026-15446.htm' end,
 'CMS-F2F-WOPD-LIST-2026-10-28',jsonb_build_object('current_list_member',true,'requirement_status','unknown')
from private.dme_hcpcs_requirements h join private.dme_rule_releases r on r.id=h.release_id
where r.release_version='CMS-F2F-WOPD-LIST-2026-10-28' and h.effective_from is not null
on conflict(requirement_id,effective_from) do update set statutory=excluded.statutory,source_reference=excluded.source_reference,source_url=excluded.source_url,period_metadata=excluded.period_metadata;

-- L1833 was initially selected in 2022, removed effective 2024-08-12,
-- and re-added effective 2026-10-28. Keep both temporal periods.
insert into private.dme_hcpcs_requirement_periods(requirement_id,effective_from,effective_through,statutory,source_reference,source_url,source_version,period_metadata)
select h.id,date '2022-04-13',date '2024-08-11',false,'87 FR 2051; initial selection; removed under 89 FR 41324',
 'https://www.govinfo.gov/content/pkg/FR-2024-05-13/html/2024-10356.htm',
 'CMS-F2F-WOPD-HISTORY-2022-2024',jsonb_build_object('historical_list_member',true,'removed_effective','2024-08-12','readded_effective','2026-10-28','requirement_status','unknown')
from private.dme_hcpcs_requirements h join private.dme_rule_releases r on r.id=h.release_id
where r.release_version='CMS-F2F-WOPD-LIST-2026-10-28' and h.hcpcs_code='L1833'
on conflict(requirement_id,effective_from) do update set effective_through=excluded.effective_through,source_reference=excluded.source_reference,source_url=excluded.source_url,period_metadata=excluded.period_metadata;
