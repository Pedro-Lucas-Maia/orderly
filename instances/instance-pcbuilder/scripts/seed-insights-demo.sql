-- ============================================================================
-- Seed para demonstração de relatórios gerenciais e insights preditivos
-- Instância: Orderly Custom Rigs (PC Builder - banco: orderly_pc)
-- ============================================================================
-- NÃO é migration Flyway. Deve ser executado diretamente no banco (ex: psql),
-- após a aplicação ter rodado a migration V100__seed_pcbuilder_catalog.sql.
-- Totalmente idempotente: pode ser reexecutado múltiplas vezes sem conflitos.
--
-- Cobertura do Seed:
-- 1. Loja e Usuários: Loja 'Orderly Custom Rigs' (6 bancadas de montagem),
--    usuário Admin e 10 clientes com endereços em Natal/RN e outras regiões
--    do Brasil (exercitando faixas de frete nacional da PcBuilderPricingStrategy).
-- 2. Vendas e Itens (~90 dias de histórico, ~380 pedidos):
--    - Mix realista de máquinas de entrada, intermediárias e high-end.
--    - Cálculo de total fiel à PcBuilderPricingStrategy:
--      subtotal + (taxa de montagem R$ 250/máquina) + (seguro 1,5%) + frete.
--    - Histórico com ENTREGUE (94%) e CANCELADA (6%); dia atual com pedidos em
--      PENDENTE, EM_PREPARO, EM_ROTA, ENTREGUE e CANCELADA.
-- 3. Movimentações de Estoque (4 tipos):
--    - ENTRADA: reposições quinzenais de distribuidores (lead time de 14 dias).
--    - SAIDA: consumo diário derivado das composições (product_compositions) dos pedidos entregues.
--    - PERDA: ocorrências pontuais de RMA/DOA e avarias de transporte/manuseio.
--    - AJUSTE: auditorias mensais de inventário físico.
-- 4. Saldo Atual e Lotes de Estoque (FIFO / Não-Perecíveis, expires_at NULL):
--    - Invariante mantida rigorosamente: stock_items.current_quantity = SUM(stock_lots.quantity).
--    - Componentes críticos abaixo do estoque mínimo (B550M, RX 6600, RAM 8GB DDR4,
--      SSD NVMe 1TB, Fonte 750W Gold) para acionar sugestões de compra.
--    - Lotes retidos há mais de 90 dias (aging stock) em componentes premium
--      (RTX 4090, Gabinete Full-Tower Madeira, Water Cooler 360mm LCD, B760 Branca,
--      RAM 32GB DDR5) para acionar o motor AGING_STOCK_BUNDLE.

BEGIN;

-- ============================================================================
-- 1. LIMPEZA DE DADOS ANTERIORES DA DEMO (Garantia de Idempotência)
-- ============================================================================

DELETE FROM sale_items
WHERE sale_id IN (SELECT id FROM sales WHERE observation LIKE 'INSIGHTS_DEMO%');

DELETE FROM sales
WHERE observation LIKE 'INSIGHTS_DEMO%';

-- Deletar movimentações antes dos lotes (FK ON DELETE RESTRICT da V20)
DELETE FROM stock_movements;

DELETE FROM stock_lots;

DELETE FROM user_addresses
WHERE user_id IN (
    'a0000001-0000-4000-8000-000000000001',
    'a0000002-0000-4000-8000-000000000002',
    'a0000003-0000-4000-8000-000000000003',
    'a0000004-0000-4000-8000-000000000004',
    'a0000005-0000-4000-8000-000000000005',
    'a0000006-0000-4000-8000-000000000006',
    'a0000007-0000-4000-8000-000000000007',
    'a0000008-0000-4000-8000-000000000008',
    'a0000009-0000-4000-8000-000000000009',
    'a0000010-0000-4000-8000-000000000010'
);

DELETE FROM users
WHERE id IN (
    'a0000001-0000-4000-8000-000000000001',
    'a0000002-0000-4000-8000-000000000002',
    'a0000003-0000-4000-8000-000000000003',
    'a0000004-0000-4000-8000-000000000004',
    'a0000005-0000-4000-8000-000000000005',
    'a0000006-0000-4000-8000-000000000006',
    'a0000007-0000-4000-8000-000000000007',
    'a0000008-0000-4000-8000-000000000008',
    'a0000009-0000-4000-8000-000000000009',
    'a0000010-0000-4000-8000-000000000010'
);

-- ============================================================================
-- 2. LOJA E USUÁRIO ADMINISTRADOR
-- ============================================================================

INSERT INTO stores (
    id, name, opening_time, closing_time,
    max_orders_in_progress, automatic_pause, status,
    address_street, address_number, address_neighborhood, address_city, address_zip_code
)
VALUES (
    1, 'Orderly Custom Rigs', '00:00:00', '00:00:00',
    6, false, 'ABERTA',
    'Av. Senador Salgado Filho', '2234', 'Candelária', 'Natal', '59064-900'
)
ON CONFLICT (id) DO UPDATE SET
    name = EXCLUDED.name,
    opening_time = EXCLUDED.opening_time,
    closing_time = EXCLUDED.closing_time,
    max_orders_in_progress = EXCLUDED.max_orders_in_progress,
    status = 'ABERTA';

INSERT INTO users (
    id, name, cpf, email, password, role_id, locked, enabled, created_at, updated_at, failed_login_attempts
)
VALUES (
    '1e86ee0b-3d68-4f55-bd35-e7781bd1f3eb',
    'Administrador',
    '00000000000',
    'admin@orderly.com',
    '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.', -- senha: admin123
    'b30349f5-1049-43c2-841f-1393663a75f1', -- ROLE_ADMIN
    false,
    true,
    CURRENT_TIMESTAMP,
    CURRENT_TIMESTAMP,
    0
)
ON CONFLICT (email) DO UPDATE SET
    password = EXCLUDED.password,
    enabled = true,
    locked = false;

-- ============================================================================
-- 3. USUÁRIOS CLIENTES (UUID v4 válidos e senha {bcrypt} = admin123)
-- ============================================================================

INSERT INTO users (id, name, cpf, email, password, role_id, locked, enabled, created_at, updated_at, failed_login_attempts)
VALUES
(
    'a0000001-0000-4000-8000-000000000001',
    'Rafael Nogueira Duarte',
    '22133344401',
    'rafael.nogueira@demo.orderly.com',
    '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.',
    '07279c16-2495-4670-8d5c-3725595304b6', -- ROLE_USER
    false, true, CURRENT_TIMESTAMP - INTERVAL '120 days', CURRENT_TIMESTAMP - INTERVAL '120 days', 0
),
(
    'a0000002-0000-4000-8000-000000000002',
    'Amanda Cavalcanti Freire',
    '22133344402',
    'amanda.cavalcanti@demo.orderly.com',
    '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.',
    '07279c16-2495-4670-8d5c-3725595304b6',
    false, true, CURRENT_TIMESTAMP - INTERVAL '120 days', CURRENT_TIMESTAMP - INTERVAL '120 days', 0
),
(
    'a0000003-0000-4000-8000-000000000003',
    'Thiago Medeiros Bastos',
    '22133344403',
    'thiago.medeiros@demo.orderly.com',
    '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.',
    '07279c16-2495-4670-8d5c-3725595304b6',
    false, true, CURRENT_TIMESTAMP - INTERVAL '120 days', CURRENT_TIMESTAMP - INTERVAL '120 days', 0
),
(
    'a0000004-0000-4000-8000-000000000004',
    'Fernanda Lins Vasconcelos',
    '22133344404',
    'fernanda.lins@demo.orderly.com',
    '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.',
    '07279c16-2495-4670-8d5c-3725595304b6',
    false, true, CURRENT_TIMESTAMP - INTERVAL '120 days', CURRENT_TIMESTAMP - INTERVAL '120 days', 0
),
(
    'a0000005-0000-4000-8000-000000000005',
    'Diego Azevedo Pinheiro',
    '22133344405',
    'diego.azevedo@demo.orderly.com',
    '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.',
    '07279c16-2495-4670-8d5c-3725595304b6',
    false, true, CURRENT_TIMESTAMP - INTERVAL '120 days', CURRENT_TIMESTAMP - INTERVAL '120 days', 0
),
(
    'a0000006-0000-4000-8000-000000000006',
    'Carolina Monteiro Dias',
    '22133344406',
    'carolina.monteiro@demo.orderly.com',
    '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.',
    '07279c16-2495-4670-8d5c-3725595304b6',
    false, true, CURRENT_TIMESTAMP - INTERVAL '120 days', CURRENT_TIMESTAMP - INTERVAL '120 days', 0
),
(
    'a0000007-0000-4000-8000-000000000007',
    'Bruno Henrique Teixeira',
    '22133344407',
    'bruno.teixeira@demo.orderly.com',
    '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.',
    '07279c16-2495-4670-8d5c-3725595304b6',
    false, true, CURRENT_TIMESTAMP - INTERVAL '120 days', CURRENT_TIMESTAMP - INTERVAL '120 days', 0
),
(
    'a0000008-0000-4000-8000-000000000008',
    'Patrícia Gomes Rezende',
    '22133344408',
    'patricia.gomes@demo.orderly.com',
    '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.',
    '07279c16-2495-4670-8d5c-3725595304b6',
    false, true, CURRENT_TIMESTAMP - INTERVAL '120 days', CURRENT_TIMESTAMP - INTERVAL '120 days', 0
),
(
    'a0000009-0000-4000-8000-000000000009',
    'Matheus Viana Correia',
    '22133344409',
    'matheus.viana@demo.orderly.com',
    '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.',
    '07279c16-2495-4670-8d5c-3725595304b6',
    false, true, CURRENT_TIMESTAMP - INTERVAL '120 days', CURRENT_TIMESTAMP - INTERVAL '120 days', 0
),
(
    'a0000010-0000-4000-8000-000000000010',
    'Isabela Farias Queiroz',
    '22133344410',
    'isabela.farias@demo.orderly.com',
    '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.',
    '07279c16-2495-4670-8d5c-3725595304b6',
    false, true, CURRENT_TIMESTAMP - INTERVAL '120 days', CURRENT_TIMESTAMP - INTERVAL '120 days', 0
);

-- Endereços dos Clientes Demo (Grande Natal + Envio Nacional)
INSERT INTO user_addresses (id, user_id, name, street, number, complement, neighborhood, city, state, zip_code)
VALUES
('b0000001-0000-4000-8000-000000000001', 'a0000001-0000-4000-8000-000000000001', 'Casa',       'Av. Engenheiro Roberto Freire', '1850', 'Apto 704',     'Capim Macio',   'Natal',          'RN', '59082-000'),
('b0000002-0000-4000-8000-000000000002', 'a0000002-0000-4000-8000-000000000002', 'Estúdio',    'Rua Mossoró',                   '620',  'Sala 301',     'Tirol',         'Natal',          'RN', '59020-120'),
('b0000003-0000-4000-8000-000000000003', 'a0000003-0000-4000-8000-000000000003', 'Escritório', 'Av. Maria Lacerda Montenegro',  '940',  'Conjunto 12',  'Nova Parnamirim','Parnamirim',    'RN', '59152-600'),
('b0000004-0000-4000-8000-000000000004', 'a0000004-0000-4000-8000-000000000004', 'Casa',       'Av. Prudente de Morais',        '2410', 'Apto 1102',    'Lagoa Nova',    'Natal',          'RN', '59063-200'),
('b0000005-0000-4000-8000-000000000005', 'a0000005-0000-4000-8000-000000000005', 'Casa',       'Av. Boa Viagem',                '3120', 'Apto 901',     'Boa Viagem',    'Recife',         'PE', '51020-001'),
('b0000006-0000-4000-8000-000000000006', 'a0000006-0000-4000-8000-000000000006', 'Agência',    'Av. Tancredo Neves',            '1485', 'Torre B, 8º',  'Caminho das Árvores','Salvador',  'BA', '41820-021'),
('b0000007-0000-4000-8000-000000000007', 'a0000007-0000-4000-8000-000000000007', 'Casa',       'Rua Augusta',                   '2210', 'Apto 54',      'Cerqueira César','São Paulo',     'SP', '01412-000'),
('b0000008-0000-4000-8000-000000000008', 'a0000008-0000-4000-8000-000000000008', 'Escritório', 'Av. das Américas',              '4200', 'Bloco 4, 205', 'Barra da Tijuca','Rio de Janeiro','RJ', '22640-102'),
('b0000009-0000-4000-8000-000000000009', 'a0000009-0000-4000-8000-000000000009', 'Casa',       'SQN 308 Bloco D',               '104',  NULL,           'Asa Norte',     'Brasília',       'DF', '70747-040'),
('b0000010-0000-4000-8000-000000000010', 'a0000010-0000-4000-8000-000000000010', 'Estúdio',    'Av. Batel',                     '1550', 'Sala 402',     'Batel',         'Curitiba',       'PR', '80420-090');

-- ============================================================================
-- 4. VENDAS E ITENS (Histórico de 90 dias - Mix realista de máquinas)
-- ============================================================================

-- Arquétipos de pedidos (12 slots para ponderar volume: entrada/intermediário vendem mais que high-end)
CREATE TEMP TABLE tmp_archetype_items (
    archetype_id INT,
    product_id BIGINT,
    quantity INT,
    unit_price NUMERIC(12, 2)
) ON COMMIT DROP;

INSERT INTO tmp_archetype_items (archetype_id, product_id, quantity, unit_price) VALUES
-- 0, 1: PC Entrada Minimalista - Nova Start Office (demanda alta / corporativo)
(0, 1, 1, 2599.90),
(1, 1, 2, 2599.90), -- Lote escritório (2 máquinas)
-- 2, 3, 4: PC Gamer Entrada - Spark RX (campeão de vendas)
(2, 2, 1, 4499.90),
(3, 2, 1, 4499.90),
(4, 2, 1, 4499.90),
-- 5, 6, 7: PC Gamer Intermediário - Pulse RTX (forte demanda)
(5, 3, 1, 8499.90),
(6, 3, 1, 8499.90),
(7, 3, 1, 8499.90),
-- 8, 9: PC Intermediário Branco - Frost Creator
(8, 4, 1, 10999.90),
(9, 4, 1, 10999.90),
-- 10: PC High-End Gamer - Apex Vision Showcase
(10, 5, 1, 21499.90),
-- 11: PC High-End Workstation - Titan Pro Stealth (nicho / menor frequência)
(11, 6, 1, 29499.90);

-- Mapeamento de usuários com cálculo de frete fiel à PcBuilderPricingStrategy
CREATE TEMP TABLE tmp_user_addresses AS
SELECT
    u.id AS user_id,
    a.street,
    a.number,
    a.neighborhood,
    a.city,
    a.state,
    a.zip_code,
    CASE
        WHEN LEFT(REPLACE(a.zip_code, '-', ''), 2) = '59'
             AND LOWER(a.city) IN ('natal', 'parnamirim', 'sao goncalo do amarante', 'macaiba') THEN 35.00
        WHEN LEFT(REPLACE(a.zip_code, '-', ''), 1) IN ('4', '5') THEN 85.00
        WHEN LEFT(REPLACE(a.zip_code, '-', ''), 1) IN ('0', '1', '2', '3') THEN 130.00
        WHEN LEFT(REPLACE(a.zip_code, '-', ''), 1) IN ('6', '7') THEN 160.00
        ELSE 175.00
    END::numeric(12, 2) AS delivery_fee,
    ROW_NUMBER() OVER (ORDER BY u.id)::int AS user_num
FROM users u
JOIN user_addresses a ON a.user_id = u.id
WHERE u.id BETWEEN 'a0000001-0000-4000-8000-000000000001' AND 'a0000010-0000-4000-8000-000000000010';

-- Gerar pedidos diários ao longo de 90 dias (3 a 6 pedidos/dia, ~390 pedidos no total)
CREATE TEMP TABLE tmp_generated_orders (
    order_id UUID PRIMARY KEY,
    order_date TIMESTAMP NOT NULL,
    status VARCHAR(30) NOT NULL,
    user_id UUID NOT NULL,
    delivery_fee NUMERIC(12, 2) NOT NULL,
    delivery_street VARCHAR(255) NOT NULL,
    delivery_number VARCHAR(50) NOT NULL,
    delivery_neighborhood VARCHAR(255) NOT NULL,
    delivery_city VARCHAR(255) NOT NULL,
    delivery_state VARCHAR(2) NOT NULL,
    delivery_zip_code VARCHAR(20) NOT NULL,
    archetype_id INT NOT NULL
) ON COMMIT DROP;

INSERT INTO tmp_generated_orders
SELECT
    gen_random_uuid() AS order_id,
    (d.day_date + TIME '09:30:00' + ((s.order_seq * 85 + (d.days_ago % 37)) % 510) * INTERVAL '1 minute') AS order_date,
    CASE
        WHEN d.days_ago > 0 THEN
            CASE WHEN (d.days_ago * 5 + s.order_seq) % 17 = 0 THEN 'CANCELADA' ELSE 'ENTREGUE' END
        ELSE
            CASE s.order_seq
                WHEN 1 THEN 'ENTREGUE'
                WHEN 2 THEN 'EM_ROTA'
                WHEN 3 THEN 'EM_PREPARO'
                WHEN 4 THEN 'EM_PREPARO'
                WHEN 5 THEN 'PENDENTE'
                ELSE 'CANCELADA'
            END
    END AS status,
    ua.user_id,
    ua.delivery_fee,
    ua.street,
    ua.number,
    ua.neighborhood,
    ua.city,
    ua.state,
    ua.zip_code,
    CASE
        -- Mantém Workstation (arquétipo 11) mais espaçado (~1 venda a cada 8-10 dias)
        WHEN ((d.days_ago * 3 + s.order_seq * 2) % 12) = 11 AND (d.days_ago % 3 <> 0) THEN 3
        ELSE ((d.days_ago * 3 + s.order_seq * 2) % 12)::int
    END AS archetype_id
FROM (
    SELECT
        (CURRENT_DATE - (days_ago || ' days')::interval)::date AS day_date,
        days_ago,
        EXTRACT(DOW FROM (CURRENT_DATE - (days_ago || ' days')::interval)::date)::int AS dow
    FROM generate_series(0, 90) AS days_ago
) d
CROSS JOIN LATERAL (
    SELECT order_seq
    FROM generate_series(1,
        CASE
            WHEN d.days_ago = 0 THEN 6 -- Hoje: 6 pedidos cobrindo todos os status
            WHEN d.dow = 0 THEN 3      -- Domingo
            WHEN d.dow = 1 THEN 4      -- Segunda
            WHEN d.dow = 2 THEN 4      -- Terça
            WHEN d.dow = 3 THEN 4      -- Quarta
            WHEN d.dow = 4 THEN 5      -- Quinta
            WHEN d.dow = 5 THEN 6      -- Sexta (pico)
            WHEN d.dow = 6 THEN 5      -- Sábado
        END
    ) AS order_seq
) s
JOIN tmp_user_addresses ua
    ON ua.user_num = (((d.days_ago * 7 + s.order_seq * 3) % 10) + 1);

-- Gerar itens de cada pedido
CREATE TEMP TABLE tmp_generated_items (
    item_id UUID PRIMARY KEY,
    order_id UUID NOT NULL,
    product_id BIGINT NOT NULL,
    quantity INT NOT NULL,
    unit_price NUMERIC(12, 2) NOT NULL,
    subtotal NUMERIC(12, 2) NOT NULL
) ON COMMIT DROP;

INSERT INTO tmp_generated_items
SELECT
    gen_random_uuid() AS item_id,
    o.order_id,
    ai.product_id,
    ai.quantity,
    ai.unit_price,
    (ai.quantity * ai.unit_price) AS subtotal
FROM tmp_generated_orders o
JOIN tmp_archetype_items ai ON ai.archetype_id = o.archetype_id;

-- Inserir vendas consolidadas em sales (total = subtotal + 250*máquinas + 1.5% seguro + frete)
INSERT INTO sales (
    id, date, status, total_value, observation, user_id,
    delivery_fee, delivery_street, delivery_number, delivery_neighborhood,
    delivery_city, delivery_state, delivery_zip_code
)
SELECT
    o.order_id,
    o.order_date,
    o.status,
    ROUND(
        t.items_subtotal
        + (t.total_machines * 250.00)
        + (t.items_subtotal * 0.015)
        + o.delivery_fee,
        2
    ) AS total_value,
    'INSIGHTS_DEMO',
    o.user_id,
    o.delivery_fee,
    o.delivery_street,
    o.delivery_number,
    o.delivery_neighborhood,
    o.delivery_city,
    o.delivery_state,
    o.delivery_zip_code
FROM tmp_generated_orders o
JOIN (
    SELECT
        order_id,
        SUM(subtotal) AS items_subtotal,
        SUM(quantity) AS total_machines
    FROM tmp_generated_items
    GROUP BY order_id
) t ON t.order_id = o.order_id;

-- Inserir itens em sale_items
INSERT INTO sale_items (id, sale_id, product_id, quantity, unit_price, subtotal)
SELECT item_id, order_id, product_id, quantity, unit_price, subtotal
FROM tmp_generated_items;

-- ============================================================================
-- 5. MOVIMENTAÇÕES DE ESTOQUE (Histórico de 90 dias com os 4 tipos)
-- ============================================================================

-- 5.1 ENTRADA: Reposições quinzenais de distribuidores (lead time de 14 dias)
INSERT INTO stock_movements (stock_item_id, type, quantity, occurred_at, reason)
SELECT
    si.id,
    'ENTRADA',
    CASE
        WHEN si.category = 'Memórias RAM' THEN 24
        WHEN si.category = 'Refrigeração' AND si.id >= 29 THEN 36 -- Ventoinhas
        WHEN si.category = 'Armazenamento' THEN 15
        WHEN si.category = 'Placas-Mãe' THEN 12
        WHEN si.category = 'Fontes' THEN 12
        WHEN si.id IN (5, 6, 14, 15, 27, 28, 42, 43) THEN 5 -- Peças High-End
        ELSE 10
    END,
    b.delivery_date,
    'Recebimento de distribuidor de hardware NF #' || (5000 + b.batch_num)
FROM (
    SELECT
        batch_num,
        (CURRENT_DATE - INTERVAL '90 days' + (batch_num * INTERVAL '14 days') + TIME '09:15:00')::timestamp AS delivery_date
    FROM generate_series(0, 6) AS batch_num
) b
CROSS JOIN stock_items si;

-- 5.2 SAIDA: Consumo diário operacional derivado das vendas entregues e composições
INSERT INTO stock_movements (stock_item_id, type, quantity, occurred_at, reason)
SELECT
    pc.stock_item_id,
    'SAIDA',
    SUM(gi.quantity * pc.quantity)::int,
    (go.order_date::date + TIME '18:45:00')::timestamp,
    'Baixa operacional de montagem de máquinas'
FROM tmp_generated_orders go
JOIN tmp_generated_items gi ON gi.order_id = go.order_id
JOIN product_compositions pc ON pc.product_id = gi.product_id
WHERE go.status = 'ENTREGUE'
GROUP BY pc.stock_item_id, go.order_date::date;

-- 5.3 PERDA: Ocorrências realistas de hardware (RMA/DOA, vidro temperado, ESD)
INSERT INTO stock_movements (stock_item_id, type, quantity, occurred_at, reason)
VALUES
(16, 'PERDA', 2, (CURRENT_DATE - INTERVAL '78 days' + TIME '14:20:00')::timestamp, 'Módulo RAM com falha no MemTest86 (DOA / RMA)'),
(29, 'PERDA', 3, (CURRENT_DATE - INTERVAL '65 days' + TIME '11:10:00')::timestamp, 'Ventoinhas com ruído no rolamento na triagem'),
(39, 'PERDA', 1, (CURRENT_DATE - INTERVAL '54 days' + TIME '16:05:00')::timestamp, 'Painel de vidro temperado trincado no recebimento'),
(34, 'PERDA', 1, (CURRENT_DATE - INTERVAL '41 days' + TIME '15:30:00')::timestamp, 'Fonte reprovada no teste de carga em bancada (DOA)'),
(30, 'PERDA', 2, (CURRENT_DATE - INTERVAL '28 days' + TIME '13:45:00')::timestamp, 'Controladora ARGB com LED queimado na montagem'),
(42, 'PERDA', 1, (CURRENT_DATE - INTERVAL '19 days' + TIME '10:30:00')::timestamp, 'Avaria de transporte no vidro panorâmico do gabinete'),
(17, 'PERDA', 1, (CURRENT_DATE - INTERVAL '11 days' + TIME '17:00:00')::timestamp, 'Módulo DDR5 reprovado em teste de estabilidade XMP/EXPO');

-- 5.4 AJUSTE: Auditorias mensais de inventário físico (60, 30 e 5 dias atrás)
INSERT INTO stock_movements (stock_item_id, type, quantity, occurred_at, reason)
VALUES
(16, 'AJUSTE', 2, (CURRENT_DATE - INTERVAL '60 days' + TIME '10:00:00')::timestamp, 'Ajuste de inventário mensal - contagem física'),
(29, 'AJUSTE', 4, (CURRENT_DATE - INTERVAL '60 days' + TIME '10:00:00')::timestamp, 'Ajuste de inventário mensal - contagem física'),
(21, 'AJUSTE', 1, (CURRENT_DATE - INTERVAL '30 days' + TIME '10:00:00')::timestamp, 'Ajuste de inventário mensal - contagem física'),
(30, 'AJUSTE', 3, (CURRENT_DATE - INTERVAL '30 days' + TIME '10:00:00')::timestamp, 'Ajuste de inventário mensal - contagem física'),
(32, 'AJUSTE', 2, (CURRENT_DATE - INTERVAL '5 days'  + TIME '10:00:00')::timestamp, 'Ajuste de inventário mensal - contagem física'),
(7,  'AJUSTE', 1, (CURRENT_DATE - INTERVAL '5 days'  + TIME '10:00:00')::timestamp, 'Ajuste de inventário mensal - contagem física');

-- ============================================================================
-- 6. CONFIGURAÇÃO DO SALDO ATUAL E LOTES DE ESTOQUE (DEMO DE INSIGHTS)
-- ============================================================================
-- Cenários configurados:
-- [A] Estoque crítico abaixo do mínimo (aciona sugestões de compra):
--     - ID 7  (Placa-Mãe Micro-ATX B550M):          saldo 4  <= mínimo 8
--     - ID 11 (Radeon RX 6600 8GB Dual-Fan):        saldo 3  <= mínimo 5
--     - ID 16 (Memória RAM 8GB DDR4 3200MHz):       saldo 10 <= mínimo 16
--     - ID 21 (SSD NVMe 1TB PCIe 4.0):              saldo 6  <= mínimo 10
--     - ID 36 (Fonte 750W 80 Plus Gold Modular):    saldo 3  <= mínimo 6
-- [B] Lotes envelhecidos (> 90 dias em estoque, aciona AGING_STOCK_BUNDLE):
--     - ID 9  (Placa-Mãe ATX B760 Branca/Prata):    lote de 4 un. recebido há 105 dias
--     - ID 15 (GeForce RTX 4090 24GB Stealth):      lote de 3 un. recebido há 132 dias
--     - ID 19 (Memória RAM 32GB DDR5 Preta Fosca):  lote de 12 un. recebido há 115 dias
--     - ID 27 (Water Cooler AIO 360mm Tela LCD):    lote de 4 un. recebido há 98 dias
--     - ID 43 (Gabinete Full-Tower Madeira Escura): lote de 4 un. recebido há 140 dias

UPDATE stock_items SET current_quantity = 18, minimum_stock = 5  WHERE id = 1;
UPDATE stock_items SET current_quantity = 16, minimum_stock = 5  WHERE id = 2;
UPDATE stock_items SET current_quantity = 14, minimum_stock = 4  WHERE id = 3;
UPDATE stock_items SET current_quantity = 12, minimum_stock = 4  WHERE id = 4;
UPDATE stock_items SET current_quantity = 9,  minimum_stock = 3  WHERE id = 5;
UPDATE stock_items SET current_quantity = 7,  minimum_stock = 2  WHERE id = 6;
UPDATE stock_items SET current_quantity = 4,  minimum_stock = 8  WHERE id = 7;  -- Crítico
UPDATE stock_items SET current_quantity = 14, minimum_stock = 4  WHERE id = 8;
UPDATE stock_items SET current_quantity = 10, minimum_stock = 4  WHERE id = 9;  -- Contém lote > 90d
UPDATE stock_items SET current_quantity = 10, minimum_stock = 3  WHERE id = 10;
UPDATE stock_items SET current_quantity = 3,  minimum_stock = 5  WHERE id = 11; -- Crítico
UPDATE stock_items SET current_quantity = 13, minimum_stock = 4  WHERE id = 12;
UPDATE stock_items SET current_quantity = 10, minimum_stock = 3  WHERE id = 13;
UPDATE stock_items SET current_quantity = 7,  minimum_stock = 2  WHERE id = 14;
UPDATE stock_items SET current_quantity = 5,  minimum_stock = 2  WHERE id = 15; -- Contém lote > 90d
UPDATE stock_items SET current_quantity = 10, minimum_stock = 16 WHERE id = 16; -- Crítico
UPDATE stock_items SET current_quantity = 44, minimum_stock = 12 WHERE id = 17;
UPDATE stock_items SET current_quantity = 26, minimum_stock = 8  WHERE id = 18;
UPDATE stock_items SET current_quantity = 24, minimum_stock = 8  WHERE id = 19; -- Contém lote > 90d
UPDATE stock_items SET current_quantity = 22, minimum_stock = 6  WHERE id = 20;
UPDATE stock_items SET current_quantity = 6,  minimum_stock = 10 WHERE id = 21; -- Crítico
UPDATE stock_items SET current_quantity = 24, minimum_stock = 8  WHERE id = 22;
UPDATE stock_items SET current_quantity = 20, minimum_stock = 6  WHERE id = 23;
UPDATE stock_items SET current_quantity = 18, minimum_stock = 5  WHERE id = 24;
UPDATE stock_items SET current_quantity = 14, minimum_stock = 4  WHERE id = 25;
UPDATE stock_items SET current_quantity = 12, minimum_stock = 4  WHERE id = 26;
UPDATE stock_items SET current_quantity = 8,  minimum_stock = 3  WHERE id = 27; -- Contém lote > 90d
UPDATE stock_items SET current_quantity = 8,  minimum_stock = 3  WHERE id = 28;
UPDATE stock_items SET current_quantity = 48, minimum_stock = 15 WHERE id = 29;
UPDATE stock_items SET current_quantity = 52, minimum_stock = 16 WHERE id = 30;
UPDATE stock_items SET current_quantity = 40, minimum_stock = 12 WHERE id = 31;
UPDATE stock_items SET current_quantity = 63, minimum_stock = 18 WHERE id = 32;
UPDATE stock_items SET current_quantity = 42, minimum_stock = 12 WHERE id = 33;
UPDATE stock_items SET current_quantity = 18, minimum_stock = 5  WHERE id = 34;
UPDATE stock_items SET current_quantity = 16, minimum_stock = 5  WHERE id = 35;
UPDATE stock_items SET current_quantity = 3,  minimum_stock = 6  WHERE id = 36; -- Crítico
UPDATE stock_items SET current_quantity = 12, minimum_stock = 4  WHERE id = 37;
UPDATE stock_items SET current_quantity = 16, minimum_stock = 5  WHERE id = 38;
UPDATE stock_items SET current_quantity = 14, minimum_stock = 5  WHERE id = 39;
UPDATE stock_items SET current_quantity = 14, minimum_stock = 4  WHERE id = 40;
UPDATE stock_items SET current_quantity = 12, minimum_stock = 4  WHERE id = 41;
UPDATE stock_items SET current_quantity = 9,  minimum_stock = 3  WHERE id = 42;
UPDATE stock_items SET current_quantity = 6,  minimum_stock = 2  WHERE id = 43; -- Contém lote > 90d

-- Inserção dos lotes correspondentes mantendo SUM(quantity) = current_quantity
-- Componentes não-perecíveis: expires_at = NULL
INSERT INTO stock_lots (stock_item_id, quantity, expires_at, received_at) VALUES
(1,  18, NULL, NOW() - INTERVAL '18 days'),
(2,  16, NULL, NOW() - INTERVAL '14 days'),
(3,  14, NULL, NOW() - INTERVAL '22 days'),
(4,  12, NULL, NOW() - INTERVAL '30 days'),
(5,  9,  NULL, NOW() - INTERVAL '25 days'),
(6,  7,  NULL, NOW() - INTERVAL '40 days'),
(7,  4,  NULL, NOW() - INTERVAL '10 days'),
(8,  14, NULL, NOW() - INTERVAL '20 days'),
-- ID 9 (total 10): 4 un. envelhecidas (105 dias -> AGING_STOCK_BUNDLE) + 6 un. recentes
(9,  4,  NULL, NOW() - INTERVAL '105 days'),
(9,  6,  NULL, NOW() - INTERVAL '20 days'),
(10, 10, NULL, NOW() - INTERVAL '28 days'),
(11, 3,  NULL, NOW() - INTERVAL '12 days'),
(12, 13, NULL, NOW() - INTERVAL '16 days'),
(13, 10, NULL, NOW() - INTERVAL '35 days'),
(14, 7,  NULL, NOW() - INTERVAL '24 days'),
-- ID 15 (total 5): 3 un. envelhecidas (132 dias -> AGING_STOCK_BUNDLE) + 2 un. recentes
(15, 3,  NULL, NOW() - INTERVAL '132 days'),
(15, 2,  NULL, NOW() - INTERVAL '15 days'),
(16, 10, NULL, NOW() - INTERVAL '9 days'),
(17, 44, NULL, NOW() - INTERVAL '18 days'),
(18, 26, NULL, NOW() - INTERVAL '26 days'),
-- ID 19 (total 24): 12 un. envelhecidas (115 dias -> AGING_STOCK_BUNDLE) + 12 un. recentes
(19, 12, NULL, NOW() - INTERVAL '115 days'),
(19, 12, NULL, NOW() - INTERVAL '20 days'),
(20, 22, NULL, NOW() - INTERVAL '15 days'),
(21, 6,  NULL, NOW() - INTERVAL '8 days'),
(22, 24, NULL, NOW() - INTERVAL '21 days'),
(23, 20, NULL, NOW() - INTERVAL '19 days'),
(24, 18, NULL, NOW() - INTERVAL '17 days'),
(25, 14, NULL, NOW() - INTERVAL '25 days'),
(26, 12, NULL, NOW() - INTERVAL '29 days'),
-- ID 27 (total 8): 4 un. envelhecidas (98 dias -> AGING_STOCK_BUNDLE) + 4 un. recentes
(27, 4,  NULL, NOW() - INTERVAL '98 days'),
(27, 4,  NULL, NOW() - INTERVAL '14 days'),
(28, 8,  NULL, NOW() - INTERVAL '33 days'),
(29, 48, NULL, NOW() - INTERVAL '14 days'),
(30, 52, NULL, NOW() - INTERVAL '16 days'),
(31, 40, NULL, NOW() - INTERVAL '22 days'),
(32, 63, NULL, NOW() - INTERVAL '19 days'),
(33, 42, NULL, NOW() - INTERVAL '30 days'),
(34, 18, NULL, NOW() - INTERVAL '14 days'),
(35, 16, NULL, NOW() - INTERVAL '18 days'),
(36, 3,  NULL, NOW() - INTERVAL '11 days'),
(37, 12, NULL, NOW() - INTERVAL '27 days'),
(38, 16, NULL, NOW() - INTERVAL '15 days'),
(39, 14, NULL, NOW() - INTERVAL '16 days'),
(40, 14, NULL, NOW() - INTERVAL '23 days'),
(41, 12, NULL, NOW() - INTERVAL '32 days'),
(42, 9,  NULL, NOW() - INTERVAL '21 days'),
-- ID 43 (total 6): 4 un. envelhecidas (140 dias -> AGING_STOCK_BUNDLE) + 2 un. recentes
(43, 4,  NULL, NOW() - INTERVAL '140 days'),
(43, 2,  NULL, NOW() - INTERVAL '19 days');

-- ============================================================================
-- 7. ATUALIZAÇÃO DAS SEQUÊNCIAS
-- ============================================================================

SELECT setval(
    pg_get_serial_sequence('stock_lots', 'id'),
    GREATEST(1, (SELECT COALESCE(MAX(id), 1) FROM stock_lots))
);

SELECT setval(
    pg_get_serial_sequence('stock_movements', 'id'),
    GREATEST(1, (SELECT COALESCE(MAX(id), 1) FROM stock_movements))
);

COMMIT;
