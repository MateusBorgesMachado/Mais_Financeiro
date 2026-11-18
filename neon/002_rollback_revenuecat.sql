drop table if exists private.revenuecat_events;

alter table private.entitlements
  drop column if exists last_event_at;
