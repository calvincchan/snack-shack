-- The treasurer email lists claims in claim number order: each volunteer's card
-- comes in order of their oldest To pay claim, not by name. Within a card the
-- claims were already in claim number order.
create or replace function public.claims_report()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  v_since timestamptz;
  v_report jsonb;
begin
  perform public.require_coordinator();
  select max(sent_at) into v_since from public.claim_sends;

  with dep as (
    select c.sale_date, c.deposit_cents, c.revenue_cents,
           coalesce(c.closed_by_name, '') as volunteers
      from public.sale_day_cash c
     where c.phase = 'closed' and (v_since is null or c.closed_at > v_since)
  ), owed as (
    select c.buyer_id, c.buyer_name, c.buyer_full_name,
           min(c.claim_no) as first_claim_no,
           sum(c.net_cents)::int as total_cents,
           jsonb_agg(jsonb_build_object(
             'id', c.id, 'label', c.claim_label, 'purchased_on', c.purchased_on,
             'store', c.store, 'total_cents', c.net_cents, 'refunded_cents', c.refunded_cents,
             'receipt_path', c.receipt_path) order by c.claim_no) as claims
      from public.claims c
     where c.status = 'to_pay' and c.net_cents > 0
     group by c.buyer_id, c.buyer_name, c.buyer_full_name
  )
  select jsonb_build_object(
    'since', v_since,
    'deposits', coalesce((select jsonb_agg(to_jsonb(dep) order by dep.sale_date) from dep), '[]'),
    'deposited_cents', coalesce((select sum(deposit_cents) from dep), 0)::int,
    'to_reimburse', coalesce((select jsonb_agg(to_jsonb(owed) - 'first_claim_no' order by owed.first_claim_no) from owed), '[]'),
    'to_reimburse_cents', coalesce((select sum(total_cents) from owed), 0)::int,
    'ledger', coalesce((
      select jsonb_agg(jsonb_build_object(
        'label', c.claim_label, 'purchased_on', c.purchased_on, 'store', c.store,
        'buyer_name', c.buyer_name, 'buyer_full_name', c.buyer_full_name,
        'total_cents', c.net_cents, 'refunded_cents', c.refunded_cents,
        'status', case when c.status = 'to_pay' and c.net_cents = 0 then 'refunded' else c.status::text end,
        'paid_at', c.paid_at, 'payment_note', c.payment_note) order by c.claim_no)
      from public.claims c), '[]')
  ) into v_report;
  return v_report;
end $$;
