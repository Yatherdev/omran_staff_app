-- رجوع: الكتالوج يرجع كتابة مباشرة زي الأول.
drop policy if exists catalog_no_direct_insert_colors on public.material_colors;
drop policy if exists catalog_no_direct_update_colors on public.material_colors;
drop policy if exists catalog_no_direct_insert_manufacturers on public.manufacturers;
drop policy if exists catalog_no_direct_update_manufacturers on public.manufacturers;
drop function if exists public.staff_catalog_save_color(uuid, jsonb);
drop function if exists public.staff_catalog_set_color_active(uuid, boolean);
drop function if exists public.staff_catalog_save_manufacturer(uuid, jsonb);
drop function if exists public.staff_catalog_set_manufacturer_active(uuid, boolean);
