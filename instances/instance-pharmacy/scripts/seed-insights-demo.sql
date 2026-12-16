-- ============================================================================
-- Seed para demonstração de relatórios gerenciais e insights preditivos
-- Instância: Orderly Pharma (Farmácia de Manipulação - banco: orderly_pharma)
-- ============================================================================
-- NÃO é migration Flyway. Deve ser executado diretamente no banco (ex: psql),
-- após a aplicação ter rodado a migration V100__seed_pharma_catalog.sql.
-- Totalmente idempotente: pode ser reexecutado múltiplas vezes sem conflitos.
--
-- Cobertura do Seed:
-- 1. Loja e Usuários: Loja 'Orderly Pharma' (capacidade de 10 bancadas com
--    margem sanitária de 80% aplicada pela PharmaCapacityPolicy), usuário Admin
--    e 10 clientes com endereços em bairros de Natal/RN (frete + taxa térmica).
-- 2. Vendas e Itens (~60 dias de histórico, ~320 pedidos):
--    - Mix realista de fórmulas manipuladas (Amoxicilina, Paracetamol, Omeprazol,
--      Vitamina D3) exercitando confiança HIGH, MEDIUM e LOW na Média Móvel
--      Contínua de 30 dias (PharmaDemandForecastStrategy).
--    - Cálculo de total fiel à PharmaPricingStrategy:
--      subtotal + (taxa técnica de manipulação R$ 12,00/item) + frete térmico.
--    - Histórico com ENTREGUE e CANCELADA; dia atual com pedidos em PENDENTE,
--      EM_PREPARO, EM_ROTA, ENTREGUE e CANCELADA.
-- 3. Movimentações de Estoque (4 tipos):
--    - ENTRADA: recebimentos periódicos de fornecedores farmacêuticos.
--    - SAIDA: consumo diário derivado das composições (product_compositions)
--      aplicando o fator de perda técnica de manipulação de +5% (0.05).
--    - PERDA: descartes de manipulação, umidade em cápsulas e quebras de frascos.
--    - AJUSTE: conferências mensais de inventário controlado.
-- 4. Saldo Atual e Lotes de Estoque (FEFO com Margem de Tratamento + Quarentena):
--    - Invariante mantida rigorosamente: stock_items.current_quantity = SUM(stock_lots.quantity).
--    - Insumos críticos abaixo do estoque mínimo (Amoxicilina Tri-hidratada,
--      Cápsulas Gelatinosas nº 0, Frasco Âmbar 60ml) para acionar sugestões de compra.
--    - Lotes vencidos ou dentro da janela sanitária (<= 30 dias) em Amoxicilina,
--      Paracetamol, Omeprazol e Celulose Microcristalina para acionar o motor
--      SANITARY_QUARANTINE (Alerta de Quarentena e Descarte Sanitário, sem promoção),
--      junto a lotes regulares (> 30 dias) aptos à dispensação em lote único.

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
    1, 'Orderly Pharma', '08:00:00', '20:00:00',
    10, false, 'ABERTA',
    'Av. Prudente de Morais', '1450', 'Tirol', 'Natal', '59020-400'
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
    'Helena Martins Bezerra',
    '33144455501',
    'helena.martins@demo.orderly.com',
    '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.',
    '07279c16-2495-4670-8d5c-3725595304b6',
    false, true, CURRENT_TIMESTAMP - INTERVAL '90 days', CURRENT_TIMESTAMP - INTERVAL '90 days', 0
),
(
    'a0000002-0000-4000-8000-000000000002',
    'Gabriel Medeiros Dantas',
    '33144455502',
    'gabriel.medeiros@demo.orderly.com',
    '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.',
    '07279c16-2495-4670-8d5c-3725595304b6',
    false, true, CURRENT_TIMESTAMP - INTERVAL '90 days', CURRENT_TIMESTAMP - INTERVAL '90 days', 0
),
(
    'a0000003-0000-4000-8000-000000000003',
    'Larissa Nóbrega Costa',
    '33144455503',
    'larissa.nobrega@demo.orderly.com',
    '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.',
    '07279c16-2495-4670-8d5c-3725595304b6',
    false, true, CURRENT_TIMESTAMP - INTERVAL '90 days', CURRENT_TIMESTAMP - INTERVAL '90 days', 0
),
(
    'a0000004-0000-4000-8000-000000000004',
    'Rodrigo Vasconcelos Maia',
    '33144455504',
    'rodrigo.maia@demo.orderly.com',
    '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.',
    '07279c16-2495-4670-8d5c-3725595304b6',
    false, true, CURRENT_TIMESTAMP - INTERVAL '90 days', CURRENT_TIMESTAMP - INTERVAL '90 days', 0
),
(
    'a0000005-0000-4000-8000-000000000005',
    'Camila Rocha Gurgel',
    '33144455505',
    'camila.rocha@demo.orderly.com',
    '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.',
    '07279c16-2495-4670-8d5c-3725595304b6',
    false, true, CURRENT_TIMESTAMP - INTERVAL '90 days', CURRENT_TIMESTAMP - INTERVAL '90 days', 0
),
(
    'a0000006-0000-4000-8000-000000000006',
    'Eduardo Paiva Fernandes',
    '33144455506',
    'eduardo.paiva@demo.orderly.com',
    '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.',
    '07279c16-2495-4670-8d5c-3725595304b6',
    false, true, CURRENT_TIMESTAMP - INTERVAL '90 days', CURRENT_TIMESTAMP - INTERVAL '90 days', 0
),
(
    'a0000007-0000-4000-8000-000000000007',
    'Beatriz Sales Pinheiro',
    '33144455507',
    'beatriz.sales@demo.orderly.com',
    '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.',
    '07279c16-2495-4670-8d5c-3725595304b6',
    false, true, CURRENT_TIMESTAMP - INTERVAL '90 days', CURRENT_TIMESTAMP - INTERVAL '90 days', 0
),
(
    'a0000008-0000-4000-8000-000000000008',
    'Marcelo Andrade Leite',
    '33144455508',
    'marcelo.andrade@demo.orderly.com',
    '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.',
    '07279c16-2495-4670-8d5c-3725595304b6',
    false, true, CURRENT_TIMESTAMP - INTERVAL '90 days', CURRENT_TIMESTAMP - INTERVAL '90 days', 0
),
(
    'a0000009-0000-4000-8000-000000000009',
    'Juliana Cortez Brito',
    '33144455509',
    'juliana.cortez@demo.orderly.com',
    '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.',
    '07279c16-2495-4670-8d5c-3725595304b6',
    false, true, CURRENT_TIMESTAMP - INTERVAL '90 days', CURRENT_TIMESTAMP - INTERVAL '90 days', 0
),
(
    'a0000010-0000-4000-8000-000000000010',
    'André Luís Cavalcante',
    '33144455510',
    'andre.cavalcante@demo.orderly.com',
    '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.',
    '07279c16-2495-4670-8d5c-3725595304b6',
    false, true, CURRENT_TIMESTAMP - INTERVAL '90 days', CURRENT_TIMESTAMP - INTERVAL '90 days', 0
);

-- Endereços dos Clientes Demo (bairros de Natal/RN atendidos pela PharmaPricingStrategy)
INSERT INTO user_addresses (id, user_id, name, street, number, complement, neighborhood, city, state, zip_code)
VALUES
('b0000001-0000-4000-8000-000000000001', 'a0000001-0000-4000-8000-000000000001', 'Casa',        'Av. Engenheiro Roberto Freire', '1920', 'Apto 502',   'Ponta Negra',     'Natal', 'RN', '59090-000'),
('b0000002-0000-4000-8000-000000000002', 'a0000002-0000-4000-8000-000000000002', 'Apartamento', 'Rua Jaguarari',                   '480',  'Bloco B',    'Tirol',           'Natal', 'RN', '59020-500'),
('b0000003-0000-4000-8000-000000000003', 'a0000003-0000-4000-8000-000000000003', 'Consultório', 'Av. Afonso Pena',                 '890',  'Sala 204',   'Petrópolis',      'Natal', 'RN', '59020-100'),
('b0000004-0000-4000-8000-000000000004', 'a0000004-0000-4000-8000-000000000004', 'Casa',        'Av. das Alagoas',                 '315',  NULL,         'Neópolis',        'Natal', 'RN', '59086-000'),
('b0000005-0000-4000-8000-000000000005', 'a0000005-0000-4000-8000-000000000005', 'Casa',        'Av. Campos Sales',                '712',  'Apto 901',   'Lagoa Nova',      'Natal', 'RN', '59056-300'),
('b0000006-0000-4000-8000-000000000006', 'a0000006-0000-4000-8000-000000000006', 'Residência',  'Rua Praia de Jacumã',             '210',  'Casa 03',    'Capim Macio',     'Natal', 'RN', '59082-150'),
('b0000007-0000-4000-8000-000000000007', 'a0000007-0000-4000-8000-000000000007', 'Trabalho',    'Av. Coronel Estevam',             '1140', 'Loja 2',     'Alecrim',         'Natal', 'RN', '59030-000'),
('b0000008-0000-4000-8000-000000000008', 'a0000008-0000-4000-8000-000000000008', 'Casa',        'Av. Da Integração',               '540',  'Apto 104',   'Candelária',      'Natal', 'RN', '59065-550'),
('b0000009-0000-4000-8000-000000000009', 'a0000009-0000-4000-8000-000000000009', 'Casa',        'Av. João Medeiros Filho',         '1630', NULL,         'Potengi',         'Natal', 'RN', '59120-200'),
('b0000010-0000-4000-8000-000000000010', 'a0000010-0000-4000-8000-000000000010', 'Casa',        'Rua Doutor Mário Negócio',        '995',  'Casa B',     'Quintas',         'Natal', 'RN', '59040-000');

-- ============================================================================
-- 4. VENDAS E ITENS (Histórico de 60 dias - Mix de Fórmulas Manipuladas)
-- ============================================================================

-- Arquétipos de pedidos (cada linha de item gera taxa técnica R$ 12,00 na PharmaPricingStrategy)
CREATE TEMP TABLE tmp_archetype_items (
    archetype_id INT,
    product_id BIGINT,
    quantity INT,
    unit_price NUMERIC(12, 2)
) ON COMMIT DROP;

INSERT INTO tmp_archetype_items (archetype_id, product_id, quantity, unit_price) VALUES
-- 0, 1: Amoxicilina 500mg — 21 Cápsulas (alta demanda contínua -> confiança HIGH)
(0, 1, 1, 68.90),
(1, 1, 2, 68.90),
-- 2, 3: Paracetamol 500mg — 30 Cápsulas (alta demanda contínua -> confiança HIGH)
(2, 3, 2, 42.00),
(3, 3, 1, 42.00),
-- 4: Combo Amoxicilina 21 cáps + Paracetamol 500mg
(4, 1, 1, 68.90),
(4, 3, 1, 42.00),
-- 5: Amoxicilina 500mg — 30 Cápsulas (demanda moderada -> confiança MEDIUM)
(5, 2, 1, 89.90),
-- 6: Paracetamol 750mg — 20 Cápsulas (demanda moderada -> confiança MEDIUM)
(6, 4, 1, 46.50),
-- 7: Omeprazol 20mg — 30 Cápsulas (demanda moderada -> confiança MEDIUM)
(7, 5, 1, 39.90),
-- 8: Vitamina D3 2000UI Gotas — 30ml (baixa rotação -> confiança LOW)
(8, 6, 1, 54.90);

-- Mapeamento de usuários com cálculo de frete fiel à PharmaPricingStrategy (bairro + taxa térmica R$ 8,00)
CREATE TEMP TABLE tmp_user_addresses AS
SELECT
    u.id AS user_id,
    a.street,
    a.number,
    a.neighborhood,
    a.city,
    a.state,
    a.zip_code,
    (CASE LOWER(TRIM(a.neighborhood))
        WHEN 'ponta negra'     THEN 5.00
        WHEN 'capim macio'     THEN 5.00
        WHEN 'neópolis'        THEN 5.00
        WHEN 'candelária'      THEN 7.50
        WHEN 'lagoa nova'      THEN 7.50
        WHEN 'nova descoberta' THEN 7.50
        WHEN 'tirol'           THEN 7.50
        WHEN 'petrópolis'      THEN 7.50
        WHEN 'alecrim'         THEN 10.00
        WHEN 'quintas'         THEN 10.00
        WHEN 'bairro das roças' THEN 10.00
        WHEN 'areia preta'     THEN 10.00
        WHEN 'mãe luiza'       THEN 10.00
        WHEN 'zona norte'      THEN 15.00
        WHEN 'potengi'         THEN 15.00
        WHEN 'pajuçara'        THEN 15.00
        WHEN 'redinha'         THEN 15.00
        WHEN 'igapó'           THEN 15.00
        ELSE 10.00
    END + 8.00)::numeric(12, 2) AS delivery_fee,
    ROW_NUMBER() OVER (ORDER BY u.id)::int AS user_num
FROM users u
JOIN user_addresses a ON a.user_id = u.id
WHERE u.id BETWEEN 'a0000001-0000-4000-8000-000000000001' AND 'a0000010-0000-4000-8000-000000000010';

-- Gerar pedidos diários ao longo de 60 dias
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
    (d.day_date + TIME '08:30:00' + ((s.order_seq * 70 + (d.days_ago % 29)) % 600) * INTERVAL '1 minute') AS order_date,
    CASE
        WHEN d.days_ago > 0 THEN
            CASE WHEN (d.days_ago * 7 + s.order_seq) % 19 = 0 THEN 'CANCELADA' ELSE 'ENTREGUE' END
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
        -- Garante Amoxicilina 21 cáps (0,1,4) e Paracetamol 500mg (2,3,4) em ~25+ dias dos últimos 30 (HIGH)
        WHEN s.order_seq IN (1, 2) THEN ((d.days_ago + s.order_seq) % 5)::int
        -- Demais posições alternam entre média demanda (5,6,7 -> MEDIUM) e baixa rotação (8 -> LOW)
        WHEN s.order_seq = 5 AND (d.days_ago % 7 = 0) THEN 8
        ELSE (5 + ((d.days_ago + s.order_seq) % 3))::int
    END AS archetype_id
FROM (
    SELECT
        (CURRENT_DATE - (days_ago || ' days')::interval)::date AS day_date,
        days_ago,
        EXTRACT(DOW FROM (CURRENT_DATE - (days_ago || ' days')::interval)::date)::int AS dow
    FROM generate_series(0, 60) AS days_ago
) d
CROSS JOIN LATERAL (
    SELECT order_seq
    FROM generate_series(1,
        CASE
            WHEN d.days_ago = 0 THEN 6 -- Hoje: 6 pedidos cobrindo todos os status
            WHEN d.dow = 0 THEN 3      -- Domingo
            WHEN d.dow = 6 THEN 4      -- Sábado
            ELSE 5                     -- Dias úteis (fluxo contínuo de receitas)
        END
    ) AS order_seq
) s
JOIN tmp_user_addresses ua
    ON ua.user_num = (((d.days_ago * 3 + s.order_seq * 5) % 10) + 1);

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

-- Inserir vendas consolidadas em sales (total = subtotal + 12,00*item_linhas + frete térmico)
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
        + (t.item_lines * 12.00)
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
        COUNT(*) AS item_lines
    FROM tmp_generated_items
    GROUP BY order_id
) t ON t.order_id = o.order_id;

-- Inserir itens em sale_items
INSERT INTO sale_items (id, sale_id, product_id, quantity, unit_price, subtotal)
SELECT item_id, order_id, product_id, quantity, unit_price, subtotal
FROM tmp_generated_items;

-- ============================================================================
-- 5. MOVIMENTAÇÕES DE ESTOQUE (Histórico de 60 dias com os 4 tipos)
-- ============================================================================

-- 5.1 ENTRADA: Recebimentos periódicos de distribuidores farmacêuticos (a cada 15 dias)
INSERT INTO stock_movements (stock_item_id, type, quantity, occurred_at, reason)
SELECT
    si.id,
    'ENTRADA',
    CASE
        WHEN si.id IN (1, 2) THEN 1500 -- Amoxicilina / Paracetamol (g)
        WHEN si.id IN (5, 6) THEN 1500 -- Cápsulas Gelatinosas (un.)
        WHEN si.id IN (7, 8) THEN 120  -- Frascos Âmbar (un.)
        WHEN si.id = 9       THEN 1000 -- Celulose Microcristalina (g)
        ELSE 400
    END,
    b.delivery_date,
    'Recebimento de fornecedor farmacêutico certificado - Lote NF #' || (8100 + b.batch_num)
FROM (
    SELECT
        batch_num,
        (CURRENT_DATE - INTERVAL '60 days' + (batch_num * INTERVAL '15 days') + TIME '09:00:00')::timestamp AS delivery_date
    FROM generate_series(0, 4) AS batch_num
) b
CROSS JOIN stock_items si;

-- 5.2 SAIDA: Consumo operacional diário com +5% de perda técnica de manipulação
INSERT INTO stock_movements (stock_item_id, type, quantity, occurred_at, reason)
SELECT
    pc.stock_item_id,
    'SAIDA',
    CEIL(SUM(gi.quantity * pc.quantity) * 1.05)::int,
    (go.order_date::date + TIME '18:30:00')::timestamp,
    'Consumo laboratorial de manipulação (+5% perda técnica)'
FROM tmp_generated_orders go
JOIN tmp_generated_items gi ON gi.order_id = go.order_id
JOIN product_compositions pc ON pc.product_id = gi.product_id
WHERE go.status = 'ENTREGUE'
GROUP BY pc.stock_item_id, go.order_date::date;

-- 5.3 PERDA: Ocorrências laboratoriais e sanitárias
INSERT INTO stock_movements (stock_item_id, type, quantity, occurred_at, reason)
VALUES
(5,  'PERDA', 45, (CURRENT_DATE - INTERVAL '48 days' + TIME '15:10:00')::timestamp, 'Cápsulas gelatinosas deformadas por umidade na bancada'),
(1,  'PERDA', 18, (CURRENT_DATE - INTERVAL '37 days' + TIME '16:20:00')::timestamp, 'Resíduo de pesagem e encapsulamento de Amoxicilina'),
(7,  'PERDA', 4,  (CURRENT_DATE - INTERVAL '26 days' + TIME '11:40:00')::timestamp, 'Frascos âmbar avariados na esterilização'),
(2,  'PERDA', 25, (CURRENT_DATE - INTERVAL '14 days' + TIME '17:05:00')::timestamp, 'Descarte de sobra de manipulação de Paracetamol'),
(11, 'PERDA', 6,  (CURRENT_DATE - INTERVAL '6 days'  + TIME '14:15:00')::timestamp, 'Sachês de sílica gel expostos fora do prazo de umidade');

-- 5.4 AJUSTE: Auditorias mensais de inventário sanitário
INSERT INTO stock_movements (stock_item_id, type, quantity, occurred_at, reason)
VALUES
(1, 'AJUSTE', 35,  (CURRENT_DATE - INTERVAL '45 days' + TIME '10:00:00')::timestamp, 'Conferência mensal de pesagem de ativos'),
(5, 'AJUSTE', 80,  (CURRENT_DATE - INTERVAL '45 days' + TIME '10:00:00')::timestamp, 'Conferência mensal de cápsulas gelatinosas'),
(2, 'AJUSTE', 40,  (CURRENT_DATE - INTERVAL '15 days' + TIME '10:00:00')::timestamp, 'Conferência mensal de pesagem de ativos'),
(7, 'AJUSTE', 5,   (CURRENT_DATE - INTERVAL '15 days' + TIME '10:00:00')::timestamp, 'Inventário físico de frascos âmbar');

-- ============================================================================
-- 6. CONFIGURAÇÃO DO SALDO ATUAL E LOTES DE ESTOQUE (DEMO DE INSIGHTS)
-- ============================================================================
-- Cenários configurados:
-- [A] Estoque crítico abaixo do mínimo (aciona sugestões de compra):
--     - ID 1 (Amoxicilina Tri-hidratada):     saldo 700  <= mínimo 1000
--     - ID 5 (Cápsulas Gelatinosas Duras nº 0): saldo 800 <= mínimo 1000
--     - ID 7 (Frasco Âmbar 60ml):             saldo 60   <= mínimo 80
-- [B] Lotes críticos para SANITARY_QUARANTINE (<= 30 dias ou vencidos, sem promoção):
--     - ID 1 (Amoxicilina Tri-hidratada):     250g vencendo em 12 dias (+ 450g válidos em 180 dias)
--     - ID 2 (Paracetamol Pó):                300g vencidos há 3 dias (+ 3200g válidos em 180 dias)
--     - ID 3 (Omeprazol Pellets):             180g vencendo em 25 dias (+ 1100g válidos em 180 dias)
--     - ID 9 (Celulose Microcristalina):      400g vencendo em 30 dias (+ 2600g válidos em 180 dias)

UPDATE stock_items SET current_quantity = 700,  minimum_stock = 1000 WHERE id = 1;  -- Crítico + Lote quarentena 12d
UPDATE stock_items SET current_quantity = 3500, minimum_stock = 1200 WHERE id = 2;  -- Lote vencido -3d + lote válido
UPDATE stock_items SET current_quantity = 1280, minimum_stock = 400  WHERE id = 3;  -- Lote quarentena 25d + lote válido
UPDATE stock_items SET current_quantity = 900,  minimum_stock = 300  WHERE id = 4;
UPDATE stock_items SET current_quantity = 800,  minimum_stock = 1000 WHERE id = 5;  -- Crítico
UPDATE stock_items SET current_quantity = 2100, minimum_stock = 600  WHERE id = 6;
UPDATE stock_items SET current_quantity = 60,   minimum_stock = 80   WHERE id = 7;  -- Crítico
UPDATE stock_items SET current_quantity = 220,  minimum_stock = 60   WHERE id = 8;
UPDATE stock_items SET current_quantity = 3000, minimum_stock = 800  WHERE id = 9;  -- Lote quarentena 30d + lote válido
UPDATE stock_items SET current_quantity = 750,  minimum_stock = 200  WHERE id = 10;
UPDATE stock_items SET current_quantity = 520,  minimum_stock = 150  WHERE id = 11;
UPDATE stock_items SET current_quantity = 2400, minimum_stock = 600  WHERE id = 12;

-- Inserção dos lotes correspondentes mantendo SUM(quantity) = current_quantity
INSERT INTO stock_lots (stock_item_id, quantity, expires_at, received_at) VALUES
-- ID 1 (total 700): 250g em quarentena (12 dias) + 450g aptos para manipulação (180 dias)
(1,  250,  CURRENT_DATE + INTERVAL '12 days',  NOW() - INTERVAL '45 days'),
(1,  450,  CURRENT_DATE + INTERVAL '180 days', NOW() - INTERVAL '10 days'),
-- ID 2 (total 3500): 300g vencidos (-3 dias -> quarentena imediata) + 3200g válidos (180 dias)
(2,  300,  CURRENT_DATE - INTERVAL '3 days',   NOW() - INTERVAL '60 days'),
(2,  3200, CURRENT_DATE + INTERVAL '180 days', NOW() - INTERVAL '12 days'),
-- ID 3 (total 1280): 180g em quarentena (25 dias) + 1100g válidos (180 dias)
(3,  180,  CURRENT_DATE + INTERVAL '25 days',  NOW() - INTERVAL '35 days'),
(3,  1100, CURRENT_DATE + INTERVAL '180 days', NOW() - INTERVAL '8 days'),
-- Demais lotes regulares (> 30 dias, aptos à alocação em lote único)
(4,  900,  CURRENT_DATE + INTERVAL '150 days', NOW() - INTERVAL '15 days'),
(5,  800,  CURRENT_DATE + INTERVAL '240 days', NOW() - INTERVAL '10 days'),
(6,  2100, CURRENT_DATE + INTERVAL '240 days', NOW() - INTERVAL '10 days'),
(7,  60,   CURRENT_DATE + INTERVAL '365 days', NOW() - INTERVAL '14 days'),
(8,  220,  CURRENT_DATE + INTERVAL '365 days', NOW() - INTERVAL '14 days'),
-- ID 9 (total 3000): 400g exatamente no limite sanitário (30 dias -> quarentena) + 2600g válidos
(9,  400,  CURRENT_DATE + INTERVAL '30 days',  NOW() - INTERVAL '40 days'),
(9,  2600, CURRENT_DATE + INTERVAL '180 days', NOW() - INTERVAL '10 days'),
(10, 750,  CURRENT_DATE + INTERVAL '180 days', NOW() - INTERVAL '20 days'),
(11, 520,  CURRENT_DATE + INTERVAL '365 days', NOW() - INTERVAL '15 days'),
(12, 2400, CURRENT_DATE + INTERVAL '120 days', NOW() - INTERVAL '10 days');

-- Lotes regulares para os demais insumos do catálogo expandido (IDs > 12)
INSERT INTO stock_lots (stock_item_id, quantity, expires_at, received_at)
SELECT id, current_quantity, CURRENT_DATE + INTERVAL '180 days', NOW() - INTERVAL '10 days'
FROM stock_items
WHERE id > 12 AND current_quantity > 0;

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
