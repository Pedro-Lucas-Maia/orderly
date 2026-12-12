-- Seed para demonstração de relatórios gerenciais, insights e políticas sanitárias da Farmácia.
-- NÃO é migration Flyway. Deve ser executado diretamente no banco orderly_pharma (ex: psql).
-- Totalmente idempotente: pode ser reexecutado múltiplas vezes sem conflitos.
--
-- Cobertura do Seed:
-- 1. Loja 1 configurada como Orderly Pharma (automatic_pause = true, margem sanitária de 80% na PharmaCapacityPolicy).
-- 2. Usuários e Endereços: Admin (admin@orderly.com / admin123) + 10 clientes demo em Natal/RN.
-- 3. Vendas e Itens (~60 dias de histórico):
--    - Precificação alinhada à PharmaPricingStrategy: subtotal + R$ 12,00 por item distinto + frete por bairro + R$ 8,00 térmico.
--    - Média móvel contínua nos últimos 30 dias (PharmaDemandForecastStrategy).
-- 4. Movimentações de Estoque (ENTRADA, SAIDA, PERDA por manipulação/validade, AJUSTE de inventário controlado).
-- 5. Lotes e Saldos Atuais (invariante stock_items.current_quantity = SUM(stock_lots.quantity)):
--    - Paracetamol (2): lote vencendo em 10 dias -> QuarantineAlert + rejeitado pela margem de 30 dias.
--    - Vitamina C (6): lote vencendo em 5 dias -> QuarantineAlert.
--    - Vitamina D3 (7): lote vencido há 2 dias -> QuarantineAlert (alreadyExpired = true).
--    - Minoxidil Sulfato (8): 2 lotes fragmentados de 3g cada (fórmula exige 5g) -> rejeitado por lote único ANVISA.
--    - Amoxicilina (1), Cápsulas Gelatinosas (3), Frascos Âmbar (4), Ácido Hialurônico (12): estoque crítico + lotes válidos para venda (+5% perda).

BEGIN;

-- ============================================================================
-- 1. LIMPEZA DE DADOS ANTERIORES DA DEMO (Garantia de Idempotência)
-- ============================================================================

DELETE FROM sale_items
WHERE sale_id IN (SELECT id FROM sales WHERE observation LIKE 'INSIGHTS_DEMO_PHARMA%');

DELETE FROM sales
WHERE observation LIKE 'INSIGHTS_DEMO_PHARMA%';

DELETE FROM stock_movements;
DELETE FROM stock_lots;

DELETE FROM user_addresses
WHERE user_id IN (
    'c0000001-0000-4000-8000-000000000001',
    'c0000002-0000-4000-8000-000000000002',
    'c0000003-0000-4000-8000-000000000003',
    'c0000004-0000-4000-8000-000000000004',
    'c0000005-0000-4000-8000-000000000005',
    'c0000006-0000-4000-8000-000000000006',
    'c0000007-0000-4000-8000-000000000007',
    'c0000008-0000-4000-8000-000000000008',
    'c0000009-0000-4000-8000-000000000009',
    'c0000010-0000-4000-8000-000000000010'
);

DELETE FROM users
WHERE id IN (
    'c0000001-0000-4000-8000-000000000001',
    'c0000002-0000-4000-8000-000000000002',
    'c0000003-0000-4000-8000-000000000003',
    'c0000004-0000-4000-8000-000000000004',
    'c0000005-0000-4000-8000-000000000005',
    'c0000006-0000-4000-8000-000000000006',
    'c0000007-0000-4000-8000-000000000007',
    'c0000008-0000-4000-8000-000000000008',
    'c0000009-0000-4000-8000-000000000009',
    'c0000010-0000-4000-8000-000000000010'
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
    1, 'Orderly Pharma - Farmácia de Manipulação', '08:00:00', '22:00:00',
    10, true, 'ABERTA',
    'Av. Hermes da Fonseca', '890', 'Tirol', 'Natal', '59020-000'
)
ON CONFLICT (id) DO UPDATE SET
    name = EXCLUDED.name,
    opening_time = EXCLUDED.opening_time,
    closing_time = EXCLUDED.closing_time,
    max_orders_in_progress = EXCLUDED.max_orders_in_progress,
    automatic_pause = EXCLUDED.automatic_pause,
    status = 'ABERTA';

INSERT INTO users (
    id, name, cpf, email, password, role_id, locked, enabled, created_at, updated_at, failed_login_attempts
)
VALUES (
    '1e86ee0b-3d68-4f55-bd35-e7781bd1f3eb',
    'Farmacêutico RT Admin',
    '00000000000',
    'admin@orderly.com',
    '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.', -- senha: admin123
    'b30349f5-1049-43c2-841f-1393663a75f1', -- ROLE_ADMIN
    false, true, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, 0
)
ON CONFLICT (email) DO UPDATE SET
    password = EXCLUDED.password,
    enabled = true,
    locked = false;

-- ============================================================================
-- 3. PACIENTES / CLIENTES DEMO E ENDEREÇOS EM NATAL/RN
-- ============================================================================

INSERT INTO users (id, name, cpf, email, password, role_id, locked, enabled, created_at, updated_at, failed_login_attempts)
VALUES
('c0000001-0000-4000-8000-000000000001', 'Ana Clara Nogueira',     '22233344401', 'ana.nogueira@pharma.orderly.com',     '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.', '07279c16-2495-4670-8d5c-3725595304b6', false, true, CURRENT_TIMESTAMP - INTERVAL '70 days', CURRENT_TIMESTAMP - INTERVAL '70 days', 0),
('c0000002-0000-4000-8000-000000000002', 'Bruno Vasconcelos',      '22233344402', 'bruno.vasconcelos@pharma.orderly.com','{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.', '07279c16-2495-4670-8d5c-3725595304b6', false, true, CURRENT_TIMESTAMP - INTERVAL '70 days', CURRENT_TIMESTAMP - INTERVAL '70 days', 0),
('c0000003-0000-4000-8000-000000000003', 'Carla Medeiros Dantas',  '22233344403', 'carla.medeiros@pharma.orderly.com',   '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.', '07279c16-2495-4670-8d5c-3725595304b6', false, true, CURRENT_TIMESTAMP - INTERVAL '70 days', CURRENT_TIMESTAMP - INTERVAL '70 days', 0),
('c0000004-0000-4000-8000-000000000004', 'Daniel Araújo Gurgel',   '22233344404', 'daniel.araujo@pharma.orderly.com',    '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.', '07279c16-2495-4670-8d5c-3725595304b6', false, true, CURRENT_TIMESTAMP - INTERVAL '70 days', CURRENT_TIMESTAMP - INTERVAL '70 days', 0),
('c0000005-0000-4000-8000-000000000005', 'Eduarda Bezerra Maia',   '22233344405', 'eduarda.bezerra@pharma.orderly.com',  '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.', '07279c16-2495-4670-8d5c-3725595304b6', false, true, CURRENT_TIMESTAMP - INTERVAL '70 days', CURRENT_TIMESTAMP - INTERVAL '70 days', 0),
('c0000006-0000-4000-8000-000000000006', 'Fernanda Azevedo Cruz',  '22233344406', 'fernanda.azevedo@pharma.orderly.com', '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.', '07279c16-2495-4670-8d5c-3725595304b6', false, true, CURRENT_TIMESTAMP - INTERVAL '70 days', CURRENT_TIMESTAMP - INTERVAL '70 days', 0),
('c0000007-0000-4000-8000-000000000007', 'Gabriel Monteiro Pires', '22233344407', 'gabriel.monteiro@pharma.orderly.com', '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.', '07279c16-2495-4670-8d5c-3725595304b6', false, true, CURRENT_TIMESTAMP - INTERVAL '70 days', CURRENT_TIMESTAMP - INTERVAL '70 days', 0),
('c0000008-0000-4000-8000-000000000008', 'Helena Tavares Queiroz', '22233344408', 'helena.tavares@pharma.orderly.com',   '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.', '07279c16-2495-4670-8d5c-3725595304b6', false, true, CURRENT_TIMESTAMP - INTERVAL '70 days', CURRENT_TIMESTAMP - INTERVAL '70 days', 0),
('c0000009-0000-4000-8000-000000000009', 'Igor Fernandes Moura',   '22233344409', 'igor.fernandes@pharma.orderly.com',   '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.', '07279c16-2495-4670-8d5c-3725595304b6', false, true, CURRENT_TIMESTAMP - INTERVAL '70 days', CURRENT_TIMESTAMP - INTERVAL '70 days', 0),
('c0000010-0000-4000-8000-000000000010', 'Joana Duarte Fonseca',   '22233344410', 'joana.duarte@pharma.orderly.com',     '{bcrypt}$2a$10$dPrFUhotGLpzmv1xXfE.KOqYeLOnJyu7BHrwz2.mI1ggBorABe1o.', '07279c16-2495-4670-8d5c-3725595304b6', false, true, CURRENT_TIMESTAMP - INTERVAL '70 days', CURRENT_TIMESTAMP - INTERVAL '70 days', 0);

INSERT INTO user_addresses (id, user_id, name, street, number, complement, neighborhood, city, state, zip_code)
VALUES
('d0000001-0000-4000-8000-000000000001', 'c0000001-0000-4000-8000-000000000001', 'Casa',     'Av. Afonso Pena',               '720',  'Apto 401', 'Tirol',           'Natal', 'RN', '59020-100'),
('d0000002-0000-4000-8000-000000000002', 'c0000002-0000-4000-8000-000000000002', 'Casa',     'Av. Engenheiro Roberto Freire', '2100', 'Bloco A',  'Ponta Negra',     'Natal', 'RN', '59090-000'),
('d0000003-0000-4000-8000-000000000003', 'c0000003-0000-4000-8000-000000000003', 'Casa',     'Rua Seridó',                    '340',  NULL,       'Petrópolis',      'Natal', 'RN', '59014-480'),
('d0000004-0000-4000-8000-000000000004', 'c0000004-0000-4000-8000-000000000004', 'Casa',     'Av. Salgado Filho',             '1980', 'Sala 12',  'Lagoa Nova',      'Natal', 'RN', '59056-000'),
('d0000005-0000-4000-8000-000000000005', 'c0000005-0000-4000-8000-000000000005', 'Trabalho', 'Av. Ayrton Senna',              '850',  'Casa 14',  'Capim Macio',     'Natal', 'RN', '59082-150'),
('d0000006-0000-4000-8000-000000000006', 'c0000006-0000-4000-8000-000000000006', 'Casa',     'Rua São José',                  '1120', NULL,       'Candelária',      'Natal', 'RN', '59064-600'),
('d0000007-0000-4000-8000-000000000007', 'c0000007-0000-4000-8000-000000000007', 'Casa',     'Av. Presidente Bandeira',       '510',  'Apto 202', 'Alecrim',         'Natal', 'RN', '59030-200'),
('d0000008-0000-4000-8000-000000000008', 'c0000008-0000-4000-8000-000000000008', 'Casa',     'Av. João Medeiros Filho',       '2400', NULL,       'Potengi',         'Natal', 'RN', '59108-200'),
('d0000009-0000-4000-8000-000000000009', 'c0000009-0000-4000-8000-000000000009', 'Casa',     'Rua dos Caicós',                '190',  NULL,       'Neópolis',        'Natal', 'RN', '59086-000'),
('d0000010-0000-4000-8000-000000000010', 'c0000010-0000-4000-8000-000000000010', 'Casa',     'Rua Capitão Mor Gouveia',       '1450', 'Apto 504', 'Nova Descoberta', 'Natal', 'RN', '59075-120');

-- ============================================================================
-- 4. VENDAS E ITENS (Histórico contínuo de 60 dias)
-- ============================================================================

CREATE TEMP TABLE tmp_pharma_archetype_items (
    archetype_id INT,
    product_id BIGINT,
    quantity INT,
    unit_price NUMERIC(12, 2)
) ON COMMIT DROP;

INSERT INTO tmp_pharma_archetype_items (archetype_id, product_id, quantity, unit_price) VALUES
-- 0: Amoxicilina 500mg
(0, 1, 1, 48.00),
-- 1: Paracetamol 750mg
(1, 2, 1, 29.00),
-- 2: Amoxicilina + Paracetamol
(2, 1, 1, 48.00), (2, 2, 1, 29.00),
-- 3: Vitamina C + D3
(3, 3, 1, 55.00),
-- 4: Minoxidil 5%
(4, 4, 1, 68.00),
-- 5: Creme Facial Ácido Hialurônico
(5, 5, 1, 89.00),
-- 6: Vitamina D3 Sublingual + Vitamina C + D3
(6, 6, 1, 52.00), (6, 3, 1, 55.00),
-- 7: Kit Dermatológico (Minoxidil + Creme Ácido Hialurônico)
(7, 4, 1, 68.00), (7, 5, 1, 89.00);

CREATE TEMP TABLE tmp_pharma_user_addresses AS
SELECT u.id AS user_id, a.street, a.number, a.neighborhood, a.city, a.zip_code,
       (CASE
           WHEN LOWER(a.neighborhood) IN ('ponta negra', 'capim macio', 'neópolis') THEN 5.00
           WHEN LOWER(a.neighborhood) IN ('candelária', 'lagoa nova', 'nova descoberta', 'tirol', 'petrópolis') THEN 7.50
           WHEN LOWER(a.neighborhood) IN ('alecrim', 'quintas', 'bairro das roças', 'areia preta', 'mãe luiza') THEN 10.00
           WHEN LOWER(a.neighborhood) IN ('zona norte', 'potengi', 'pajuçara', 'redinha', 'igapó') THEN 15.00
           ELSE 10.00
       END + 8.00) AS delivery_fee, -- + R$ 8,00 frete térmico (PharmaPricingStrategy)
       ROW_NUMBER() OVER (ORDER BY u.id)::int AS user_num
FROM users u
JOIN user_addresses a ON a.user_id = u.id
WHERE u.id BETWEEN 'c0000001-0000-4000-8000-000000000001' AND 'c0000010-0000-4000-8000-000000000010';

CREATE TEMP TABLE tmp_pharma_generated_orders (
    order_id UUID PRIMARY KEY,
    order_date TIMESTAMP NOT NULL,
    status VARCHAR(30) NOT NULL,
    user_id UUID NOT NULL,
    delivery_fee NUMERIC(12, 2) NOT NULL,
    delivery_street VARCHAR(255) NOT NULL,
    delivery_number VARCHAR(50) NOT NULL,
    delivery_neighborhood VARCHAR(255) NOT NULL,
    delivery_city VARCHAR(255) NOT NULL,
    delivery_zip_code VARCHAR(20) NOT NULL,
    archetype_id INT NOT NULL
) ON COMMIT DROP;

INSERT INTO tmp_pharma_generated_orders
SELECT
    gen_random_uuid() AS order_id,
    (d.day_date + TIME '09:00:00' + ((s.order_seq * 29) % 600) * INTERVAL '1 minute') AS order_date,
    CASE
        WHEN d.days_ago > 0 THEN
            CASE WHEN s.order_seq % 20 = 0 THEN 'CANCELADA' ELSE 'ENTREGUE' END
        ELSE
            CASE
                WHEN s.order_seq % 5 = 1 THEN 'PENDENTE'
                WHEN s.order_seq % 5 = 2 THEN 'EM_PREPARO'
                ELSE 'ENTREGUE'
            END
    END AS status,
    ua.user_id,
    ua.delivery_fee,
    ua.street,
    ua.number,
    ua.neighborhood,
    ua.city,
    ua.zip_code,
    ((d.days_ago * 3 + s.order_seq) % 8)::int AS archetype_id
FROM (
    SELECT
        (CURRENT_DATE - (days_ago || ' days')::interval)::date AS day_date,
        days_ago
    FROM generate_series(0, 60) AS days_ago
) d
CROSS JOIN LATERAL (
    SELECT generate_series(1, 10) AS order_seq
) s
JOIN tmp_pharma_user_addresses ua
    ON ua.user_num = (((d.days_ago * 5 + s.order_seq) % 10) + 1);

CREATE TEMP TABLE tmp_pharma_generated_items (
    item_id UUID PRIMARY KEY,
    order_id UUID NOT NULL,
    product_id BIGINT NOT NULL,
    quantity INT NOT NULL,
    unit_price NUMERIC(12, 2) NOT NULL,
    subtotal NUMERIC(12, 2) NOT NULL
) ON COMMIT DROP;

INSERT INTO tmp_pharma_generated_items
SELECT
    gen_random_uuid() AS item_id,
    o.order_id,
    ai.product_id,
    ai.quantity,
    ai.unit_price,
    (ai.quantity * ai.unit_price) AS subtotal
FROM tmp_pharma_generated_orders o
JOIN tmp_pharma_archetype_items ai ON ai.archetype_id = o.archetype_id;

INSERT INTO sales (
    id, date, status, total_value, observation, user_id,
    delivery_fee, delivery_street, delivery_number, delivery_neighborhood, delivery_city, delivery_zip_code
)
SELECT
    o.order_id,
    o.order_date,
    o.status,
    (t.items_subtotal + (t.item_lines * 12.00) + o.delivery_fee) AS total_value, -- + R$ 12,00 taxa técnica de manipulação por item
    'INSIGHTS_DEMO_PHARMA',
    o.user_id,
    o.delivery_fee,
    o.delivery_street,
    o.delivery_number,
    o.delivery_neighborhood,
    o.delivery_city,
    o.delivery_zip_code
FROM tmp_pharma_generated_orders o
JOIN (
    SELECT order_id, SUM(subtotal) AS items_subtotal, COUNT(*) AS item_lines
    FROM tmp_pharma_generated_items
    GROUP BY order_id
) t ON t.order_id = o.order_id;

INSERT INTO sale_items (id, sale_id, product_id, quantity, unit_price, subtotal)
SELECT item_id, order_id, product_id, quantity, unit_price, subtotal
FROM tmp_pharma_generated_items;

-- ============================================================================
-- 5. MOVIMENTAÇÕES DE ESTOQUE (Histórico de 60 dias)
-- ============================================================================

INSERT INTO stock_movements (stock_item_id, type, quantity, occurred_at, reason)
SELECT
    si.id,
    'ENTRADA',
    GREATEST(si.minimum_stock * 2, 100),
    w.delivery_date,
    'Recebimento de lote certificado com laudo ANVISA #' || (2000 + w.week_num)
FROM (
    SELECT week_num,
           (CURRENT_DATE - INTERVAL '60 days' + (week_num * INTERVAL '7 days') + TIME '08:30:00')::timestamp AS delivery_date
    FROM generate_series(0, 8) AS week_num
) w
CROSS JOIN stock_items si;

-- Consumo com perda técnica de manipulação (+5%)
INSERT INTO stock_movements (stock_item_id, type, quantity, occurred_at, reason)
SELECT
    pc.stock_item_id,
    'SAIDA',
    CEIL(SUM(gi.quantity * pc.quantity) * 1.05)::int,
    (go.order_date::date + TIME '20:30:00')::timestamp,
    'Consumo laboratorial com fator de perda técnica (+5%)'
FROM tmp_pharma_generated_orders go
JOIN tmp_pharma_generated_items gi ON gi.order_id = go.order_id
JOIN product_compositions pc ON pc.product_id = gi.product_id
WHERE go.status = 'ENTREGUE'
GROUP BY pc.stock_item_id, go.order_date::date;

-- Perdas técnicas periódicas na pesagem/encapsulamento e descarte sanitário
INSERT INTO stock_movements (stock_item_id, type, quantity, occurred_at, reason)
SELECT 1, 'PERDA', 8, (CURRENT_DATE - (d || ' days')::interval + TIME '17:00:00')::timestamp, 'Perda técnica residual de pesagem e encapsulamento'
FROM generate_series(3, 55, 7) AS d;

INSERT INTO stock_movements (stock_item_id, type, quantity, occurred_at, reason)
SELECT 3, 'PERDA', 15, (CURRENT_DATE - (d || ' days')::interval + TIME '17:30:00')::timestamp, 'Cápsulas avariadas durante encapsulamento'
FROM generate_series(4, 56, 7) AS d;

-- Ajuste de inventário controlado
INSERT INTO stock_movements (stock_item_id, type, quantity, occurred_at, reason)
VALUES
(1, 'AJUSTE', 250, (CURRENT_DATE - INTERVAL '5 days' + TIME '19:30:00')::timestamp, 'Conferência de estoque controlado SNGPC'),
(2, 'AJUSTE', 150, (CURRENT_DATE - INTERVAL '5 days' + TIME '19:30:00')::timestamp, 'Conferência de inventário laboratorial');

-- ============================================================================
-- 6. SALDOS ATUAIS E LOTES PARA DEMONSTRAÇÃO SANITÁRIA (INVARIANTE PRESERVADA)
-- ============================================================================

UPDATE stock_items SET current_quantity = 250,  minimum_stock = 300  WHERE id = 1;  -- Amoxicilina: crítico + lote válido (>30d)
UPDATE stock_items SET current_quantity = 150,  minimum_stock = 400  WHERE id = 2;  -- Paracetamol: crítico + vence em 10 dias (Quarentena + Rejeitado na alocação)
UPDATE stock_items SET current_quantity = 450,  minimum_stock = 600  WHERE id = 3;  -- Cápsulas Gelatinosas: crítico + lote válido (>30d)
UPDATE stock_items SET current_quantity = 35,   minimum_stock = 50   WHERE id = 4;  -- Frascos Âmbar: crítico + lote válido (>30d)
UPDATE stock_items SET current_quantity = 1800, minimum_stock = 500  WHERE id = 5;  -- Excipiente: saudável
UPDATE stock_items SET current_quantity = 600,  minimum_stock = 300  WHERE id = 6;  -- Vitamina C: 100g vence em 5 dias (Quarentena) + 500g válido
UPDATE stock_items SET current_quantity = 320,  minimum_stock = 120  WHERE id = 7;  -- Vitamina D3: 20ml vencido há 2 dias (Quarentena) + 300ml válido
UPDATE stock_items SET current_quantity = 6,    minimum_stock = 80   WHERE id = 8;  -- Minoxidil Sulfato: 2 lotes de 3g cada (fragmentado -> rejeitado para fórmula de 5g)
UPDATE stock_items SET current_quantity = 3500, minimum_stock = 1000 WHERE id = 9;  -- Veículo Hidroalcoólico: saudável
UPDATE stock_items SET current_quantity = 90,   minimum_stock = 40   WHERE id = 10; -- Frasco Conta-Gotas: saudável
UPDATE stock_items SET current_quantity = 2200, minimum_stock = 600  WHERE id = 11; -- Creme Base: saudável
UPDATE stock_items SET current_quantity = 20,   minimum_stock = 30   WHERE id = 12; -- Ácido Hialurônico: crítico + lote válido (>30d)
UPDATE stock_items SET current_quantity = 110,  minimum_stock = 40   WHERE id = 13; -- Pote Creme Âmbar: saudável

INSERT INTO stock_lots (stock_item_id, quantity, expires_at, received_at) VALUES
(1,  250,  CURRENT_DATE + INTERVAL '120 days', NOW() - INTERVAL '10 days'), -- Amoxicilina: válido > 30d
(2,  150,  CURRENT_DATE + INTERVAL '10 days',  NOW() - INTERVAL '45 days'), -- Paracetamol: vence em 10d -> Quarentena & bloqueio de alocação
(3,  450,  CURRENT_DATE + INTERVAL '180 days', NOW() - INTERVAL '15 days'), -- Cápsulas: válido > 30d
(4,  35,   CURRENT_DATE + INTERVAL '365 days', NOW() - INTERVAL '20 days'), -- Frascos Âmbar: válido > 30d
(5,  1800, CURRENT_DATE + INTERVAL '240 days', NOW() - INTERVAL '15 days'), -- Excipiente: válido > 30d
(6,  100,  CURRENT_DATE + INTERVAL '5 days',   NOW() - INTERVAL '50 days'), -- Vitamina C: vence em 5d -> Quarentena
(6,  500,  CURRENT_DATE + INTERVAL '90 days',  NOW() - INTERVAL '5 days'),  -- Vitamina C: válido > 30d
(7,  20,   CURRENT_DATE - INTERVAL '2 days',   NOW() - INTERVAL '60 days'), -- Vitamina D3: vencido -> Quarentena (alreadyExpired = true)
(7,  300,  CURRENT_DATE + INTERVAL '120 days', NOW() - INTERVAL '7 days'),  -- Vitamina D3: válido > 30d
(8,  3,    CURRENT_DATE + INTERVAL '60 days',  NOW() - INTERVAL '20 days'), -- Minoxidil lote A (3g)
(8,  3,    CURRENT_DATE + INTERVAL '90 days',  NOW() - INTERVAL '10 days'), -- Minoxidil lote B (3g) -> fragmentado (fórmula exige 5g)
(9,  3500, CURRENT_DATE + INTERVAL '180 days', NOW() - INTERVAL '12 days'), -- Veículo: válido
(10, 90,   CURRENT_DATE + INTERVAL '365 days', NOW() - INTERVAL '20 days'), -- Frasco conta-gotas: válido
(11, 2200, CURRENT_DATE + INTERVAL '150 days', NOW() - INTERVAL '10 days'), -- Creme base: válido
(12, 20,   CURRENT_DATE + INTERVAL '120 days', NOW() - INTERVAL '10 days'), -- Ácido hialurônico: válido
(13, 110,  CURRENT_DATE + INTERVAL '365 days', NOW() - INTERVAL '20 days'); -- Pote creme âmbar: válido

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
