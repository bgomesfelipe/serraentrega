-- criacao das tabelas (ddl)
create database serraentrega;

create table if not exists restaurantes (
	id serial primary key,
	nome varchar(80) not null,
	endereco varchar(160) not null,
	telefone varchar(13) not null check(
		telefone ~ '^(55)?[1-9][0-9]([2-8][0-9]{7}|9[0-9]{8})$'
	)
);

create table if not exists categorias (
	id serial primary key,
	nome varchar(80) not null
);

create table if not exists pratos (
	id serial primary key,
	nome varchar(80) not null,
	categoria_id integer not null,
	preco_atual decimal(10, 2) not null check (preco_atual > 0),
	restaurante_id integer not null,
	
	constraint fk_categorias_pratos
		foreign key(categoria_id)
		references categorias(id)
		on delete restrict,
	
	constraint fk_restaurantes_pratos
		foreign key(restaurante_id)
		references restaurantes(id)
		on delete cascade
);

create table if not exists entregadores (
	id serial primary key,
	nome varchar(160),
	telefone varchar(13) not null unique check(
		telefone ~ '^(55)?[1-9][0-9]([2-8][0-9]{7}|9[0-9]{8})$'
	),
	disponivel boolean not null
);

create table if not exists clientes (
	id serial primary key,
	nome varchar(50),
	telefone varchar(13) not null unique check(
		telefone ~ '^(55)?[1-9][0-9]([2-8][0-9]{7}|9[0-9]{8})$'
	),
	email varchar(160) not null unique
);

drop table if exists enderecos;

create table if not exists enderecos (
	id serial primary key,
	bairro varchar(80) not null,
	rua varchar(80) not null,
	numero varchar(5) not null,
	complemento varchar(10),
	cliente_id integer not null,
	
	constraint fk_clientes_enderecos
		foreign key(cliente_id)
		references clientes(id)
		on delete cascade
);


create table if not exists pedidos (
	id serial primary key,
	entregador_id integer,
	endereco_id integer not null,
	restaurante_id integer not null,
	tarifa decimal(10, 2) not null,
	
	constraint fk_entregadores_pedidos
		foreign key (entregador_id)
		references entregadores(id)
		on delete restrict,
	
	constraint fk_clientes_pedidos
		foreign key (cliente_id)
		references clientes(id)
		on delete restrict,
		
	constraint fk_enderecos_pedidos
		foreign key (endereco_id)
		references enderecos(id)
		on delete restrict,
		
	constraint fk_restaurantes_pedidos
		foreign key (restaurante_id)
		references restaurantes(id)
		on delete restrict
);

-- adicionando soft delete em entregadores, clientes, pedidos e endereços para impedir a remoção de um pedido registrado
alter table entregadores add column if not exists ativo bool not null default true;
alter table clientes add column if not exists ativo bool not null default true;
alter table pedidos add column if not exists ativo bool not null default true;
alter table enderecos add column if not exists ativo bool not null default true;


create table pratos_pedidos (
	prato_id integer not null,
	pedido_id integer not null,
	preco_unitario decimal(10, 2) not null check (preco_unitario > 0),
	quantidade integer not null default 1,
	
	constraint pk_pratos_pedidos
		primary key(prato_id, pedido_id)
);

create table if not exists avaliacoes (
	id serial primary key,
	pedido_id integer not null,
	cliente_id integer not null,
	valor integer check (valor >= 0 and valor <= 5),
	
	constraint fk_pedidos_avaliacoes
		foreign key(pedido_id)
		references pedidos(id)
		on delete restrict,
		
	constraint fk_cliente_avaliacoes
		foreign key(cliente_id)
		references clientes(id)
		on delete restrict
);

create table if not exists historicos (
	id serial primary key,
	pedido_id integer not null,
	preco_atual decimal(10, 2) not null,
	tarifa decimal(10, 2) not null,
	status varchar(80) not null,
	atualizado_em timestamp not null default now(),
	
	constraint fk_pedidos_historicos
		foreign key (pedido_id)
		references pedidos(id)
		on delete restrict
);

-- esquecemos de definir as fk's em pratos_pedidos. tambem foi adicionada verficiacao da quantidade de pratos
alter table pratos_pedidos
	add constraint fk_pratos_pratos_pedidos
		foreign key (prato_id) references pratos(id) on delete restrict,
	add constraint fk_pedidos_pratos_pedidos
		foreign key (pedido_id) references pedidos(id) on delete cascade,
	add constraint chk_pratos_pedidos_quantidade
		check (quantidade > 0);

-- verifica se o valor da tarifca é maior que 0
alter table pedidos
	add constraint chk_pedidos_tarifa
		check (tarifa >= 0);

-- conserta a regra de negocio (antes permitia nota 0) e altera a relaçao avaliaçao - pedido pra 1:1
alter table avaliacoes
	drop column valor,
	add column valor integer not null check (valor >= 1 and valor <= 5),
	add constraint uq_avaliacoes_pedido unique (pedido_id);

-- adiciona restricoes a tabela de historicos
alter table historicos
	add constraint chk_historicos_valores
		check (preco_atual > 0 and tarifa >= 0),
	add constraint chk_historicos_status
		check (status in ('recebido', 'em preparo', 'a caminho', 'entregue', 'cancelado'));

-- adiciona a coluna de status à tabela pedidos
alter table pedidos
	add column status varchar(80) not null default 'recebido',
	add constraint chk_pedidos_status
		check (status in ('recebido', 'em preparo', 'a caminho', 'entregue', 'cancelado'));


-- insercao de dados (dml)

-- apagando todos os dados existentes para testar a inserção
truncate table
	avaliacoes,
	historicos,
	pratos_pedidos,
	pedidos,
	enderecos,
	clientes,
	entregadores,
	pratos,
	categorias,
	restaurantes
restart identity cascade;

-- consultas (c1 a c8 + view + indice)

-- desafio final