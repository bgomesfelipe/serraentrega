-- criacao das tabelas (ddl)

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

alter table if exists pedidos drop column if exists cliente_id; 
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


create table if not exists pratos_pedidos (
	prato_id integer not null,
	pedido_id integer not null,
	preco_unitario decimal(10, 2) not null check (preco_unitario > 0),
	quantidade integer not null default 1,
	
	constraint pk_pratos_pedidos
		primary key(prato_id, pedido_id)
);

alter table if exists avaliacoes  drop column if exists cliente_id; 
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

insert into restaurantes (nome, endereco, telefone) values
	('Sabor da Massa', 'Rua das Flores, 125 - Centro, Petrópolis - RJ', '2422331001'),
	('Burger House', 'Av. Dom Pedro II, 450 - Centro, Petrópolis - RJ', '2422331002'),
	('Temaki Oriental', 'Rua Teresa, 320 - Alto da Serra, Petrópolis - RJ', '2422331003'),
	('Churrascaria Boi Nobre', 'Estrada União e Indústria, 1500 - Itaipava, Petrópolis - RJ', '2422331004'),
	('Veggie Life', 'Rua do Imperador, 210 - Centro, Petrópolis - RJ', '2422331005'),
	('Pizzaria Bella Napoli', 'Rua 16 de Março, 85 - Centro, Petrópolis - RJ', '2422331006'),
	('Cantinho Mineiro', 'Rua Paulo Barbosa, 90 - Centro, Petrópolis - RJ', '2422331007'),
	('Frango Crocante', 'Av. Koeler, 175 - Centro, Petrópolis - RJ', '2422331008'),
	('Maré Alta Frutos do Mar', 'Estrada de Itaipava, 2200 - Itaipava, Petrópolis - RJ', '2422331009'),
	('Taco Loco', 'Rua Mosela, 340 - Mosela, Petrópolis - RJ', '2422331010');

insert into categorias (nome) values
	('Massas'),
	('Hamburgueria'),
	('Comida Japonesa'),
	('Churrascaria'),
	('Comida Vegana'),
	('Pizzaria'),
	('Comida Mineira'),
	('Frango e Frituras'),
	('Frutos do Mar'),
	('Comida Mexicana');

insert into pratos (nome, categoria_id, preco_atual, restaurante_id) values
	-- restaurante 1: Sabor da Massa
	('Espaguete à Bolonhesa', 1, 32.90, 1),
	('Lasanha à Quatro Queijos', 1, 39.90, 1),
	('Fettuccine ao Molho Branco', 1, 35.00, 1),
	('Nhoque ao Sugo', 1, 34.90, 1),
	('Ravioli de Ricota', 1, 42.90, 1),

	-- restaurante 2: Burger House
	('Classic Burger', 2, 29.90, 2),
	('Cheddar Bacon Burger', 2, 36.90, 2),
	('Double Smash Burger', 2, 39.90, 2),
	('Chicken Burger', 2, 31.90, 2),
	('Veggie Burger', 2, 33.90, 2),

	-- restaurante 3: Temaki Oriental
	('Temaki de Salmão', 3, 28.90, 3),
	('Combo Sushi 20 Peças', 3, 59.90, 3),
	('Hot Roll', 3, 32.90, 3),
	('Sashimi de Salmão', 3, 39.90, 3),
	('Yakisoba de Frango', 3, 34.90, 3),

	-- restaurante 4: Churrascaria Boi Nobre
	('Picanha na Brasa', 4, 69.90, 4),
	('Costela Bovina', 4, 59.90, 4),
	('Fraldinha Grelhada', 4, 54.90, 4),
	('Espetinho de Alcatra', 4, 29.90, 4),
	('Contra-filé com Fritas', 4, 49.90, 4),

	-- restaurante 5: Veggie Life
	('Hambúrguer de Grão-de-Bico', 5, 29.90, 5),
	('Risoto de Cogumelos', 5, 39.90, 5),
	('Lasanha de Berinjela', 5, 34.90, 5),
	('Bowl de Quinoa', 5, 32.90, 5),
	('Strogonoff de Palmito', 5, 31.90, 5),

	-- restaurante 6: Pizzaria Bella Napoli
	('Pizza Margherita', 6, 45.00, 6),
	('Pizza Calabresa', 6, 49.90, 6),
	('Pizza Quatro Queijos', 6, 54.90, 6),
	('Pizza Portuguesa', 6, 52.90, 6),
	('Pizza Frango com Catupiry', 6, 53.90, 6),

	-- restaurante 7: Cantinho Mineiro
	('Feijão Tropeiro', 7, 34.90, 7),
	('Frango com Quiabo', 7, 36.90, 7),
	('Tutu à Mineira', 7, 32.90, 7),
	('Costelinha com Mandioca', 7, 42.90, 7),
	('Vaca Atolada', 7, 39.90, 7),

	-- restaurante 8: Frango Crocante
	('Frango Frito Tradicional', 8, 29.90, 8),
	('Combo de Frango Crocante', 8, 39.90, 8),
	('Asinhas Apimentadas', 8, 27.90, 8),
	('Filé de Frango Empanado', 8, 31.90, 8),
	('Frango com Batata Frita', 8, 35.90, 8),

	-- restaurante 9: Maré Alta Frutos do Mar
	('Moqueca de Peixe', 9, 59.90, 9),
	('Camarão ao Alho e Óleo', 9, 64.90, 9),
	('Risoto de Camarão', 9, 57.90, 9),
	('Filé de Peixe Grelhado', 9, 45.90, 9),
	('Lula à Dorê', 9, 42.90, 9),

	-- restaurante 10: Taco Loco
	('Taco de Carne', 10, 24.90, 10),
	('Burrito de Frango', 10, 32.90, 10),
	('Quesadilla de Queijo', 10, 27.90, 10),
	('Nachos com Guacamole', 10, 29.90, 10),
	('Chili com Carne', 10, 34.90, 10);

insert into entregadores (nome, telefone, disponivel) values
	('Carlos Eduardo Silva', '24999110001', true),
	('Marcos Vinícius Lopes', '24999110002', true),
	('Rafael Almeida', '24999110003', true),
	('Thiago Monteiro', '24999110004', true),
	('Lucas Ferreira', '24999110005', true),
	('Pedro Henrique Costa', '24999110006', true),
	('André Luiz Ramos', '24999110007', true),
	('Felipe Araujo', '24999110008', true),
	('Gustavo Cardoso', '24999110009', true),
	('Rodrigo Batista', '24999110010', true);

insert into clientes (nome, telefone, email) values
	('Ana Costa', '24998220001', 'ana@example.com'),
	('Bruno Rocha', '24998220002', 'bruno@example.com'),
	('Clara Dias', '24998220003', 'clara@example.com'),
	('Diego Melo', '24998220004', 'diego@example.com'),
	('Elisa Nunes', '24998220005', 'elisa@example.com'),
	('Fábio Teixeira', '24998220006', 'fabio@example.com'),
	('Gabriela Pires', '24998220007', 'gabriela@example.com'),
	('Henrique Moura', '24998220008', 'henrique@example.com'),
	('Isabela Freitas', '24998220009', 'isabela@example.com'),
	('João Barros', '24998220010', 'joao@example.com');

insert into enderecos (bairro, rua, numero, complemento, cliente_id) values
	('Centro', 'Rua do Imperador', '500', 'ap 201', 1),
	('Quitandinha', 'Rua General Rondon', '45', NULL, 2),
	('Valparaíso', 'Rua Teresa', '900', 'casa 2', 3),
	('Itaipava', 'Estrada União e Indústria', '1200', NULL, 4),
	('Mosela', 'Rua Mosela', '80', NULL, 5),
	('Centro', 'Rua Paulo Barbosa', '150', 'ap 302', 6),
	('Alto da Serra', 'Rua Teresa', '1500', NULL, 7),
	('Centro', 'Rua 16 de Março', '200', 'sala 4', 8),
	('Quitandinha', 'Rua General Rondon', '310', NULL, 9),
	('Valparaíso', 'Rua Teresa', '610', 'ap 101', 10);

insert into pedidos (entregador_id, endereco_id, restaurante_id, tarifa, status) values
	-- entregues (ids 1 a 24)
	(1, 1, 4, 5.00, 'entregue'),
	(2, 2, 7, 7.00, 'entregue'),
	(3, 3, 10, 8.00, 'entregue'),
	(4, 4, 3, 12.00, 'entregue'),
	(5, 5, 6, 6.00, 'entregue'),
	(1, 6, 9, 5.00, 'entregue'),
	(2, 7, 2, 9.00, 'entregue'),
	(3, 8, 5, 5.00, 'entregue'),
	(4, 9, 8, 7.00, 'entregue'),
	(5, 10, 1, 8.00, 'entregue'),
	(1, 1, 5, 5.00, 'entregue'),
	(2, 2, 8, 7.00, 'entregue'),
	(3, 3, 1, 8.00, 'entregue'),
	(4, 4, 4, 12.00, 'entregue'),
	(5, 5, 7, 6.00, 'entregue'),
	(1, 6, 10, 5.00, 'entregue'),
	(2, 7, 3, 9.00, 'entregue'),
	(3, 8, 6, 5.00, 'entregue'),
	(4, 9, 9, 7.00, 'entregue'),
	(5, 10, 2, 8.00, 'entregue'),
	(1, 1, 1, 5.00, 'entregue'),
	(2, 2, 2, 7.00, 'entregue'),
	(3, 3, 3, 8.00, 'entregue'),
	(4, 4, 9, 12.00, 'entregue'),

	-- cancelados (25 a 27)
	(NULL, 5, 5, 6.00, 'cancelado'),
	(NULL, 6, 6, 5.00, 'cancelado'),
	(1, 7, 7, 9.00, 'cancelado'),

	-- a caminho (28 a 30)
	(6, 8, 8, 5.00, 'a caminho'),
	(7, 9, 9, 7.00, 'a caminho'),
	(8, 10, 10, 8.00, 'a caminho'),

	-- em preparo (31 a 33)
	(9, 1, 1, 5.00, 'em preparo'),
	(10, 2, 2, 7.00, 'em preparo'),
	(NULL, 3, 4, 8.00, 'em preparo'),

	-- recebidos, ainda sem entregador (34 e 35)
	(NULL, 4, 6, 12.00, 'recebido'),
	(NULL, 1, 3, 5.00, 'recebido');

-- entregadores ocupados com pedidos em andamento
update entregadores set disponivel = false where id in (6, 7, 8, 9, 10);

-- cada pedido so tem pratos do proprio restaurante
insert into pratos_pedidos (prato_id, pedido_id, preco_unitario, quantidade) values
	(17, 1, 59.90, 1),
	(19, 1, 29.90, 1),
	(31, 2, 34.90, 1),
	(47, 3, 32.90, 2),
	(49, 3, 29.90, 1),
	(11, 4, 28.90, 1),
	(27, 5, 49.90, 1),
	(29, 5, 52.90, 1),
	(41, 6, 59.90, 2),
	(7, 7, 36.90, 1),
	(9, 7, 31.90, 1),
	(21, 8, 29.90, 1),
	(37, 9, 39.90, 2),
	(39, 9, 31.90, 1),
	(1, 10, 32.90, 1),
	(22, 11, 39.90, 1),
	(24, 11, 32.90, 1),
	(36, 12, 29.90, 2),
	(2, 13, 39.90, 1),
	(4, 13, 34.90, 1),
	(16, 14, 69.90, 1),
	(32, 15, 36.90, 2),
	(34, 15, 42.90, 1),
	(46, 16, 24.90, 1),
	(12, 17, 59.90, 1),
	(14, 17, 39.90, 1),
	(26, 18, 45.00, 2),
	(42, 19, 64.90, 1),
	(44, 19, 45.90, 1),
	(6, 20, 29.90, 1),
	(2, 21, 39.90, 2),
	(4, 21, 34.90, 1),
	(6, 22, 29.90, 1),
	(12, 23, 59.90, 1),
	(14, 23, 39.90, 1),
	(41, 24, 59.90, 2),
	(22, 25, 39.90, 1),
	(24, 25, 32.90, 1),
	(26, 26, 45.00, 1),
	(32, 27, 36.90, 2),
	(34, 27, 42.90, 1),
	(36, 28, 29.90, 1),
	(42, 29, 64.90, 1),
	(44, 29, 45.90, 1),
	(46, 30, 24.90, 2),
	(2, 31, 39.90, 1),
	(4, 31, 34.90, 1),
	(6, 32, 29.90, 1),
	(17, 33, 59.90, 2),
	(19, 33, 29.90, 1),
	(26, 34, 45.00, 1),
	(12, 35, 59.90, 1),
	(14, 35, 39.90, 1);

-- so pedidos entregues sao avaliados, sempre pelo cliente que fez o pedido
insert into avaliacoes (pedido_id, cliente_id, valor) values
	(1, 1, 5),
	(2, 2, 4),
	(3, 3, 5),
	(4, 4, 3),
	(5, 5, 4),
	(6, 6, 5),
	(7, 7, 2),
	(8, 8, 4),
	(9, 9, 5),
	(10, 10, 3),
	(11, 1, 5),
	(12, 2, 4),
	(13, 3, 5),
	(14, 4, 1),
	(15, 5, 4),
	(16, 6, 3),
	(17, 7, 5),
	(18, 8, 4),
	(19, 9, 2),
	(21, 1, 5),
	(23, 3, 4);

-- mockup: historico simulado de cada pedido ate o seu status atual. remover quando a trigger for implementada
-- preco_atual = soma dos itens do pedido (sem a tarifa)
insert into historicos (pedido_id, preco_atual, tarifa, status, atualizado_em) values
	(1, 89.80, 5.00, 'recebido', '2026-12-01 18:05:00'),
	(1, 89.80, 5.00, 'em preparo', '2026-12-01 18:09:00'),
	(1, 89.80, 5.00, 'a caminho', '2026-12-01 18:31:00'),
	(1, 89.80, 5.00, 'entregue', '2026-12-01 18:44:00'),

	(2, 34.90, 7.00, 'recebido', '2026-12-01 18:10:00'),
	(2, 34.90, 7.00, 'em preparo', '2026-12-01 18:15:00'),
	(2, 34.90, 7.00, 'a caminho', '2026-12-01 18:44:00'),
	(2, 34.90, 7.00, 'entregue', '2026-12-01 19:00:00'),

	(3, 95.70, 8.00, 'recebido', '2026-12-01 18:15:00'),
	(3, 95.70, 8.00, 'em preparo', '2026-12-01 18:21:00'),
	(3, 95.70, 8.00, 'a caminho', '2026-12-01 18:41:00'),
	(3, 95.70, 8.00, 'entregue', '2026-12-01 19:00:00'),

	(4, 28.90, 12.00, 'recebido', '2026-12-02 18:20:00'),
	(4, 28.90, 12.00, 'em preparo', '2026-12-02 18:27:00'),
	(4, 28.90, 12.00, 'a caminho', '2026-12-02 18:54:00'),
	(4, 28.90, 12.00, 'entregue', '2026-12-02 19:16:00'),

	(5, 102.80, 6.00, 'recebido', '2026-12-02 18:25:00'),
	(5, 102.80, 6.00, 'em preparo', '2026-12-02 18:28:00'),
	(5, 102.80, 6.00, 'a caminho', '2026-12-02 18:46:00'),
	(5, 102.80, 6.00, 'entregue', '2026-12-02 19:11:00'),

	(6, 119.80, 5.00, 'recebido', '2026-12-02 18:30:00'),
	(6, 119.80, 5.00, 'em preparo', '2026-12-02 18:34:00'),
	(6, 119.80, 5.00, 'a caminho', '2026-12-02 18:59:00'),
	(6, 119.80, 5.00, 'entregue', '2026-12-02 19:27:00'),

	(7, 68.80, 9.00, 'recebido', '2026-12-03 18:35:00'),
	(7, 68.80, 9.00, 'em preparo', '2026-12-03 18:40:00'),
	(7, 68.80, 9.00, 'a caminho', '2026-12-03 18:56:00'),
	(7, 68.80, 9.00, 'entregue', '2026-12-03 19:07:00'),

	(8, 29.90, 5.00, 'recebido', '2026-12-03 18:40:00'),
	(8, 29.90, 5.00, 'em preparo', '2026-12-03 18:46:00'),
	(8, 29.90, 5.00, 'a caminho', '2026-12-03 19:09:00'),
	(8, 29.90, 5.00, 'entregue', '2026-12-03 19:23:00'),

	(9, 111.70, 7.00, 'recebido', '2026-12-03 18:45:00'),
	(9, 111.70, 7.00, 'em preparo', '2026-12-03 18:52:00'),
	(9, 111.70, 7.00, 'a caminho', '2026-12-03 19:22:00'),
	(9, 111.70, 7.00, 'entregue', '2026-12-03 19:39:00'),

	(10, 32.90, 8.00, 'recebido', '2026-12-04 18:50:00'),
	(10, 32.90, 8.00, 'em preparo', '2026-12-04 18:53:00'),
	(10, 32.90, 8.00, 'a caminho', '2026-12-04 19:14:00'),
	(10, 32.90, 8.00, 'entregue', '2026-12-04 19:34:00'),

	(11, 72.80, 5.00, 'recebido', '2026-12-04 18:55:00'),
	(11, 72.80, 5.00, 'em preparo', '2026-12-04 18:59:00'),
	(11, 72.80, 5.00, 'a caminho', '2026-12-04 19:27:00'),
	(11, 72.80, 5.00, 'entregue', '2026-12-04 19:50:00'),

	(12, 59.80, 7.00, 'recebido', '2026-12-04 19:00:00'),
	(12, 59.80, 7.00, 'em preparo', '2026-12-04 19:05:00'),
	(12, 59.80, 7.00, 'a caminho', '2026-12-04 19:24:00'),
	(12, 59.80, 7.00, 'entregue', '2026-12-04 19:50:00'),

	(13, 74.80, 8.00, 'recebido', '2026-12-05 19:05:00'),
	(13, 74.80, 8.00, 'em preparo', '2026-12-05 19:11:00'),
	(13, 74.80, 8.00, 'a caminho', '2026-12-05 19:37:00'),
	(13, 74.80, 8.00, 'entregue', '2026-12-05 20:06:00'),

	(14, 69.90, 12.00, 'recebido', '2026-12-05 19:10:00'),
	(14, 69.90, 12.00, 'em preparo', '2026-12-05 19:17:00'),
	(14, 69.90, 12.00, 'a caminho', '2026-12-05 19:34:00'),
	(14, 69.90, 12.00, 'entregue', '2026-12-05 19:46:00'),

	(15, 116.70, 6.00, 'recebido', '2026-12-05 19:15:00'),
	(15, 116.70, 6.00, 'em preparo', '2026-12-05 19:18:00'),
	(15, 116.70, 6.00, 'a caminho', '2026-12-05 19:42:00'),
	(15, 116.70, 6.00, 'entregue', '2026-12-05 19:57:00'),

	(16, 24.90, 5.00, 'recebido', '2026-12-06 19:20:00'),
	(16, 24.90, 5.00, 'em preparo', '2026-12-06 19:24:00'),
	(16, 24.90, 5.00, 'a caminho', '2026-12-06 19:39:00'),
	(16, 24.90, 5.00, 'entregue', '2026-12-06 19:57:00'),

	(17, 99.80, 9.00, 'recebido', '2026-12-06 19:25:00'),
	(17, 99.80, 9.00, 'em preparo', '2026-12-06 19:30:00'),
	(17, 99.80, 9.00, 'a caminho', '2026-12-06 19:52:00'),
	(17, 99.80, 9.00, 'entregue', '2026-12-06 20:13:00'),

	(18, 90.00, 5.00, 'recebido', '2026-12-06 19:30:00'),
	(18, 90.00, 5.00, 'em preparo', '2026-12-06 19:36:00'),
	(18, 90.00, 5.00, 'a caminho', '2026-12-06 20:05:00'),
	(18, 90.00, 5.00, 'entregue', '2026-12-06 20:29:00'),

	(19, 110.80, 7.00, 'recebido', '2026-12-07 19:35:00'),
	(19, 110.80, 7.00, 'em preparo', '2026-12-07 19:42:00'),
	(19, 110.80, 7.00, 'a caminho', '2026-12-07 20:02:00'),
	(19, 110.80, 7.00, 'entregue', '2026-12-07 20:29:00'),

	(20, 29.90, 8.00, 'recebido', '2026-12-07 19:40:00'),
	(20, 29.90, 8.00, 'em preparo', '2026-12-07 19:43:00'),
	(20, 29.90, 8.00, 'a caminho', '2026-12-07 20:10:00'),
	(20, 29.90, 8.00, 'entregue', '2026-12-07 20:20:00'),

	(21, 114.70, 5.00, 'recebido', '2026-12-07 19:45:00'),
	(21, 114.70, 5.00, 'em preparo', '2026-12-07 19:49:00'),
	(21, 114.70, 5.00, 'a caminho', '2026-12-07 20:07:00'),
	(21, 114.70, 5.00, 'entregue', '2026-12-07 20:20:00'),

	(22, 29.90, 7.00, 'recebido', '2026-12-08 19:50:00'),
	(22, 29.90, 7.00, 'em preparo', '2026-12-08 19:55:00'),
	(22, 29.90, 7.00, 'a caminho', '2026-12-08 20:20:00'),
	(22, 29.90, 7.00, 'entregue', '2026-12-08 20:36:00'),

	(23, 99.80, 8.00, 'recebido', '2026-12-08 19:55:00'),
	(23, 99.80, 8.00, 'em preparo', '2026-12-08 20:01:00'),
	(23, 99.80, 8.00, 'a caminho', '2026-12-08 20:17:00'),
	(23, 99.80, 8.00, 'entregue', '2026-12-08 20:36:00'),

	(24, 119.80, 12.00, 'recebido', '2026-12-08 20:00:00'),
	(24, 119.80, 12.00, 'em preparo', '2026-12-08 20:07:00'),
	(24, 119.80, 12.00, 'a caminho', '2026-12-08 20:30:00'),
	(24, 119.80, 12.00, 'entregue', '2026-12-08 20:52:00'),

	(25, 72.80, 6.00, 'recebido', '2026-12-09 20:05:00'),
	(25, 72.80, 6.00, 'cancelado', '2026-12-09 20:09:00'),

	(26, 45.00, 5.00, 'recebido', '2026-12-09 20:10:00'),
	(26, 45.00, 5.00, 'cancelado', '2026-12-09 20:15:00'),

	(27, 116.70, 9.00, 'recebido', '2026-12-09 20:15:00'),
	(27, 116.70, 9.00, 'cancelado', '2026-12-09 20:21:00'),

	(28, 29.90, 5.00, 'recebido', '2026-12-10 20:20:00'),
	(28, 29.90, 5.00, 'em preparo', '2026-12-10 20:26:00'),
	(28, 29.90, 5.00, 'a caminho', '2026-12-10 20:45:00'),

	(29, 110.80, 7.00, 'recebido', '2026-12-10 20:25:00'),
	(29, 110.80, 7.00, 'em preparo', '2026-12-10 20:32:00'),
	(29, 110.80, 7.00, 'a caminho', '2026-12-10 20:58:00'),

	(30, 49.80, 8.00, 'recebido', '2026-12-10 20:30:00'),
	(30, 49.80, 8.00, 'em preparo', '2026-12-10 20:33:00'),
	(30, 49.80, 8.00, 'a caminho', '2026-12-10 20:50:00'),

	(31, 74.80, 5.00, 'recebido', '2026-12-10 20:35:00'),
	(31, 74.80, 5.00, 'em preparo', '2026-12-10 20:39:00'),

	(32, 29.90, 7.00, 'recebido', '2026-12-10 20:40:00'),
	(32, 29.90, 7.00, 'em preparo', '2026-12-10 20:45:00'),

	(33, 149.70, 8.00, 'recebido', '2026-12-10 20:45:00'),
	(33, 149.70, 8.00, 'em preparo', '2026-12-10 20:51:00'),

	(34, 45.00, 12.00, 'recebido', '2026-12-10 20:50:00'),

	(35, 99.80, 5.00, 'recebido', '2026-12-10 20:55:00');

-- consultas (c1 a c8 + view + indice)

-- desafio final