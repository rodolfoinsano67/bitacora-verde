-- BITÁCORA VERDE · CBTA 197 · Script para Supabase (PostgreSQL)

create table perfiles (
  id uuid primary key references auth.users(id) on delete cascade,
  nombre varchar(100) not null,
  rol varchar(30) not null default 'Administrador'
);

create table zonas_plantel (
  id_zona serial primary key,
  nombre varchar(100) not null,
  descripcion text
);

create table especies_plantas (
  id_especie serial primary key,
  nombre_comun varchar(100) not null,
  nombre_cientifico varchar(120),
  tipo varchar(40) not null
);

create table plantas (
  id_planta serial primary key,
  id_especie int not null references especies_plantas(id_especie),
  id_zona int not null references zonas_plantel(id_zona),
  estado varchar(20) not null default 'Bueno',
  altura_m numeric(5,2),
  latitud double precision,
  longitud double precision,
  foto_url text,
  observaciones text,
  fecha_registro timestamptz not null default now()
);

create table mantenimiento_jardin (
  id_mant serial primary key,
  id_planta int not null references plantas(id_planta) on delete cascade,
  actividad varchar(40) not null,
  fecha date not null default current_date,
  cantidad int,
  participantes varchar(200),
  notas text,
  id_usuario uuid references perfiles(id)
);

create function public.crear_perfil() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.perfiles(id, nombre) values (new.id, new.email);
  return new;
end $$;
create trigger al_crear_usuario after insert on auth.users
  for each row execute function public.crear_perfil();

do $$
declare t text;
begin
  foreach t in array array['perfiles','zonas_plantel','especies_plantas','plantas','mantenimiento_jardin'] loop
    execute format('alter table %I enable row level security', t);
    execute format('create policy "lectura" on %I for select to anon, authenticated using (true)', t);
    execute format('create policy "escritura" on %I for all to authenticated using (true) with check (true)', t);
  end loop;
end $$;

grant usage on schema public to anon, authenticated;
grant select on all tables in schema public to anon, authenticated;
grant insert, update, delete on all tables in schema public to authenticated;
grant usage, select on all sequences in schema public to authenticated;

insert into storage.buckets (id, name, public) values ('fotos','fotos',true) on conflict do nothing;
create policy "fotos_lectura" on storage.objects for select using (bucket_id = 'fotos');
create policy "fotos_subir"   on storage.objects for insert to authenticated with check (bucket_id = 'fotos');
create policy "fotos_borrar"  on storage.objects for delete to authenticated using (bucket_id = 'fotos');

insert into zonas_plantel (nombre, descripcion) values
 ('Entrada principal','Jardineras y árboles junto al acceso'),
 ('Canchas deportivas','Árboles de sombra alrededor de las canchas'),
 ('Invernadero','Área de cultivo y vivero escolar');

insert into especies_plantas (nombre_comun, nombre_cientifico, tipo) values
 ('Mezquite','Prosopis juliflora','Árbol'),
 ('Palo verde','Parkinsonia aculeata','Árbol'),
 ('Nopal','Opuntia ficus-indica','Cactácea'),
 ('Bugambilia','Bougainvillea glabra','Arbusto');

insert into plantas (id_especie,id_zona,estado,altura_m,latitud,longitud,observaciones) values
 (1,1,'Bueno',4.5,27.4001,-109.9301,'Árbol adulto, buena sombra'),
 (2,2,'Regular',3.2,27.4005,-109.9296,'Requiere poda de formación'),
 (3,3,'Bueno',1.1,27.3997,-109.9306,'Plantado en jornada de reforestación');

insert into mantenimiento_jardin (id_planta,actividad,fecha,cantidad,participantes,notas) values
 (1,'Riego','2026-11-10',1,'Brigada 5A','Riego profundo por goteo'),
 (2,'Poda','2026-11-17',1,'Brigada 5A','Poda de ramas secas'),
 (3,'Reforestación','2026-11-24',5,'Equipo Bitácora Verde','Se sembraron 5 nopales');