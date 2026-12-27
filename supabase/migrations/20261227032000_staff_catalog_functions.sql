-- الكتالوج: تعديل الخامات والمصنّعين بقى من دوال في القاعدة.
--
-- قبل كده التطبيق كان بيكتب على material_colors و manufacturers مباشرة،
-- وسياسة manage_catalog كانت بتسمح بالكتابة من غير فحص صريح في الدالة.
-- سجل التغييرات موجود بالفعل على الجدولين (trigger manufacturers_audit /
-- material_colors_audit بيسجل مين (actor_id) · إمتى (created_at) · إيه اللي
-- اتغير (old/new) في audit_logs)، والدوال دي بتعدي عليه فالسجل بيتكتب
-- لكل تعديل — من غير أي كتابة مكررة.

-- ---------------------------------------------------------------------------
-- ١) خامة: إنشاء أو تعديل
-- ---------------------------------------------------------------------------
create or replace function public.staff_catalog_save_color(
  p_color_id uuid,
  p_patch jsonb
) returns uuid
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_id uuid;
begin
  if auth.uid() is null then raise exception 'not_signed_in'; end if;
  if not public.is_staff() then raise exception 'forbidden'; end if;
  if not (public.has_permission('manage_catalog') or public.has_role('owner')) then
    raise exception 'forbidden: تعديل الكتالوج مش متاح لدورك'
      using errcode = '42501';
  end if;
  if p_patch is null or jsonb_typeof(p_patch) <> 'object' then
    raise exception 'patch_required' using errcode = '22023';
  end if;

  -- إنشاء
  if p_color_id is null then
    insert into public.material_colors (
      manufacturer_id, code, name_ar, swatch_image_path, hex, thickness_mm,
      sheet_size, finish, texture, tech_specs, approval_status, board_price,
      price_unit, is_active
    )
    select r.manufacturer_id, r.code, r.name_ar, r.swatch_image_path, r.hex,
           r.thickness_mm, r.sheet_size, r.finish, r.texture,
           coalesce(r.tech_specs, '{}'::jsonb),
           coalesce(r.approval_status, 'draft'), r.board_price, r.price_unit,
           coalesce(r.is_active, true)
      from jsonb_populate_record(null::public.material_colors, p_patch) r
    returning id into v_id;
    return v_id;
  end if;

  -- تعديل: كل حقل موجود في الـ patch بيتغير، وغيره بيفضل زي ما هو.
  update public.material_colors c set
    manufacturer_id = case when p_patch ? 'manufacturer_id'
      then (p_patch ->> 'manufacturer_id')::uuid else c.manufacturer_id end,
    code = case when p_patch ? 'code'
      then p_patch ->> 'code' else c.code end,
    name_ar = case when p_patch ? 'name_ar'
      then p_patch ->> 'name_ar' else c.name_ar end,
    swatch_image_path = case when p_patch ? 'swatch_image_path'
      then p_patch ->> 'swatch_image_path' else c.swatch_image_path end,
    hex = case when p_patch ? 'hex'
      then p_patch ->> 'hex' else c.hex end,
    thickness_mm = case when p_patch ? 'thickness_mm'
      then (p_patch ->> 'thickness_mm')::numeric else c.thickness_mm end,
    sheet_size = case when p_patch ? 'sheet_size'
      then p_patch ->> 'sheet_size' else c.sheet_size end,
    finish = case when p_patch ? 'finish'
      then p_patch ->> 'finish' else c.finish end,
    texture = case when p_patch ? 'texture'
      then p_patch ->> 'texture' else c.texture end,
    tech_specs = case when p_patch ? 'tech_specs'
      then p_patch -> 'tech_specs' else c.tech_specs end,
    approval_status = case when p_patch ? 'approval_status'
      then p_patch ->> 'approval_status' else c.approval_status end,
    board_price = case when p_patch ? 'board_price'
      then (p_patch ->> 'board_price')::numeric else c.board_price end,
    price_unit = case when p_patch ? 'price_unit'
      then p_patch ->> 'price_unit' else c.price_unit end,
    is_active = case when p_patch ? 'is_active'
      then (p_patch ->> 'is_active')::boolean else c.is_active end
  where c.id = p_color_id;

  if not found then raise exception 'not_found'; end if;
  return p_color_id;
end;
$function$;

-- ---------------------------------------------------------------------------
-- ٢) خامة: إيقاف / رجوع
-- ---------------------------------------------------------------------------
create or replace function public.staff_catalog_set_color_active(
  p_color_id uuid,
  p_active boolean
) returns void
language plpgsql
security definer
set search_path to 'public'
as $function$
begin
  if auth.uid() is null then raise exception 'not_signed_in'; end if;
  if not public.is_staff() then raise exception 'forbidden'; end if;
  if not (public.has_permission('manage_catalog') or public.has_role('owner')) then
    raise exception 'forbidden: تعديل الكتالوج مش متاح لدورك'
      using errcode = '42501';
  end if;
  if p_active is null then
    raise exception 'active_required' using errcode = '22023';
  end if;

  update public.material_colors
     set is_active = p_active
   where id = p_color_id;
  if not found then raise exception 'not_found'; end if;
end;
$function$;

-- ---------------------------------------------------------------------------
-- ٣) مصنّع: إنشاء أو تعديل
-- ---------------------------------------------------------------------------
create or replace function public.staff_catalog_save_manufacturer(
  p_id uuid,
  p_patch jsonb
) returns uuid
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_id uuid;
begin
  if auth.uid() is null then raise exception 'not_signed_in'; end if;
  if not public.is_staff() then raise exception 'forbidden'; end if;
  if not (public.has_permission('manage_catalog') or public.has_role('owner')) then
    raise exception 'forbidden: تعديل الكتالوج مش متاح لدورك'
      using errcode = '42501';
  end if;
  if p_patch is null or jsonb_typeof(p_patch) <> 'object' then
    raise exception 'patch_required' using errcode = '22023';
  end if;

  if p_id is null then
    insert into public.manufacturers (
      name, kind, logo_path, price_tier, catalog_year, status, is_active
    )
    select r.name, r.kind, r.logo_path, r.price_tier, r.catalog_year,
           coalesce(r.status, 'draft'), coalesce(r.is_active, true)
      from jsonb_populate_record(null::public.manufacturers, p_patch) r
    returning id into v_id;
    return v_id;
  end if;

  update public.manufacturers m set
    name = case when p_patch ? 'name'
      then p_patch ->> 'name' else m.name end,
    kind = case when p_patch ? 'kind'
      then p_patch ->> 'kind' else m.kind end,
    logo_path = case when p_patch ? 'logo_path'
      then p_patch ->> 'logo_path' else m.logo_path end,
    price_tier = case when p_patch ? 'price_tier'
      then (p_patch ->> 'price_tier')::smallint else m.price_tier end,
    catalog_year = case when p_patch ? 'catalog_year'
      then (p_patch ->> 'catalog_year')::int else m.catalog_year end,
    status = case when p_patch ? 'status'
      then p_patch ->> 'status' else m.status end,
    is_active = case when p_patch ? 'is_active'
      then (p_patch ->> 'is_active')::boolean else m.is_active end
  where m.id = p_id;

  if not found then raise exception 'not_found'; end if;
  return p_id;
end;
$function$;

-- ---------------------------------------------------------------------------
-- ٤) مصنّع: إيقاف / رجوع — ومعاه خاماته زي الأول
-- ---------------------------------------------------------------------------
create or replace function public.staff_catalog_set_manufacturer_active(
  p_id uuid,
  p_active boolean
) returns integer
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_colors int;
begin
  if auth.uid() is null then raise exception 'not_signed_in'; end if;
  if not public.is_staff() then raise exception 'forbidden'; end if;
  if not (public.has_permission('manage_catalog') or public.has_role('owner')) then
    raise exception 'forbidden: تعديل الكتالوج مش متاح لدورك'
      using errcode = '42501';
  end if;
  if p_active is null then
    raise exception 'active_required' using errcode = '22023';
  end if;

  update public.manufacturers
     set is_active = p_active
   where id = p_id;
  if not found then raise exception 'not_found'; end if;

  update public.material_colors
     set is_active = p_active
   where manufacturer_id = p_id;
  get diagnostics v_colors = row_count;

  return v_colors;
end;
$function$;

revoke all on function public.staff_catalog_save_color(uuid, jsonb) from public;
revoke all on function public.staff_catalog_set_color_active(uuid, boolean) from public;
revoke all on function public.staff_catalog_save_manufacturer(uuid, jsonb) from public;
revoke all on function public.staff_catalog_set_manufacturer_active(uuid, boolean) from public;
revoke all on function public.staff_catalog_save_color(uuid, jsonb) from anon;
revoke all on function public.staff_catalog_set_color_active(uuid, boolean) from anon;
revoke all on function public.staff_catalog_save_manufacturer(uuid, jsonb) from anon;
revoke all on function public.staff_catalog_set_manufacturer_active(uuid, boolean) from anon;
grant execute on function public.staff_catalog_save_color(uuid, jsonb) to authenticated;
grant execute on function public.staff_catalog_set_color_active(uuid, boolean) to authenticated;
grant execute on function public.staff_catalog_save_manufacturer(uuid, jsonb) to authenticated;
grant execute on function public.staff_catalog_set_manufacturer_active(uuid, boolean) to authenticated;

-- قفل الكتابة المباشرة: الكتالوج بيتعدّل من الدوال بس.
drop policy if exists catalog_no_direct_insert_colors on public.material_colors;
create policy catalog_no_direct_insert_colors on public.material_colors
  as restrictive for insert with check (false);
drop policy if exists catalog_no_direct_update_colors on public.material_colors;
create policy catalog_no_direct_update_colors on public.material_colors
  as restrictive for update using (false) with check (false);
drop policy if exists catalog_no_direct_insert_manufacturers on public.manufacturers;
create policy catalog_no_direct_insert_manufacturers on public.manufacturers
  as restrictive for insert with check (false);
drop policy if exists catalog_no_direct_update_manufacturers on public.manufacturers;
create policy catalog_no_direct_update_manufacturers on public.manufacturers
  as restrictive for update using (false) with check (false);
