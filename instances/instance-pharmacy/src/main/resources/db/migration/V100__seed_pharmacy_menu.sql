-- ==============================================================================
-- INSTÂNCIA 2: FARMÁCIA DE MANIPULAÇÃO (SEED DE FÓRMULAS E INSUMOS)
-- Migration executada apenas pela aplicação Farmácia (orderly_pharma)
-- ==============================================================================

-- 1. Atualização da Loja Padrão para o contexto Farmacêutico
UPDATE stores
SET name = 'Orderly Pharma - Farmácia de Manipulação',
    opening_time = '08:00:00',
    closing_time = '22:00:00',
    max_orders_in_progress = 10,
    automatic_pause = true
WHERE id = 1;

-- 2. Criação do Estoque da Farmácia
INSERT INTO stocks (id, name) VALUES (1, 'Estoque Laboratorial')
ON CONFLICT (id) DO NOTHING;

-- 3. Criação dos Insumos Farmacêuticos (Stock Items)
INSERT INTO stock_items (id, stock_id, name, category, unit, current_quantity, minimum_stock, unit_cost, active) VALUES
(1,  1, 'Amoxicilina Tri-hidratada (Pó)',       'Princípios Ativos', 'GRAMA',     1500,  300, 0.85, true),
(2,  1, 'Paracetamol (Pó)',                       'Princípios Ativos', 'GRAMA',     2000,  400, 0.35, true),
(3,  1, 'Cápsulas Gelatinosas Vazias nº 0',       'Excipientes',       'UNIDADE',   3000,  600, 0.08, true),
(4,  1, 'Frascos Âmbar 100ml com Tampa',          'Embalagens',        'UNIDADE',    200,   50, 2.40, true),
(5,  1, 'Excipiente Celulose Microcristalina',    'Excipientes',       'GRAMA',     2500,  500, 0.12, true),
(6,  1, 'Vitamina C (Ácido Ascórbico Pó)',        'Princípios Ativos', 'GRAMA',     1800,  300, 0.40, true),
(7,  1, 'Vitamina D3 (Solução Oleosa)',           'Princípios Ativos', 'MILILITRO',  600,  120, 1.10, true),
(8,  1, 'Minoxidil Sulfato (Pó)',                 'Princípios Ativos', 'GRAMA',      400,   80, 2.20, true),
(9,  1, 'Veículo Hidroalcoólico',                 'Veículos',          'MILILITRO', 5000, 1000, 0.05, true),
(10, 1, 'Frasco Conta-Gotas Âmbar 50ml',          'Embalagens',        'UNIDADE',    150,   40, 2.80, true),
(11, 1, 'Creme Base Dermatológico',               'Bases Galênicas',   'GRAMA',     3000,  600, 0.18, true),
(12, 1, 'Ácido Hialurônico (Pó)',                 'Princípios Ativos', 'GRAMA',      120,   30, 4.50, true),
(13, 1, 'Pote Creme Âmbar 60g',                   'Embalagens',        'UNIDADE',    150,   40, 3.10, true)
ON CONFLICT (id) DO NOTHING;

-- 4. Criação das Fórmulas Manipuladas (Products)
INSERT INTO products (id, name, description, price, active, image_url) VALUES
(1, 'Amoxicilina 500mg (30 Cápsulas)', 'Fórmula manipulada sob prescrição contendo 30 cápsulas gelatinosas de Amoxicilina 500mg em frasco âmbar lacrado.', 48.00, true, NULL),
(2, 'Paracetamol 750mg (20 Cápsulas)', 'Analgésico e antitérmico manipulado com 20 cápsulas gelatinosas de Paracetamol 750mg em frasco âmbar.', 29.00, true, NULL),
(3, 'Vitamina C 1g + D3 (30 Cápsulas)', 'Suplemento imunológico manipulado com 30 cápsulas de Ácido Ascórbico 1g associado à Vitamina D3.', 55.00, true, NULL),
(4, 'Minoxidil 5% Solução Capilar (100ml)', 'Solução tópica hidroalcoólica de Minoxidil Sulfato 5% acondicionada em frasco âmbar de 100ml.', 68.00, true, NULL),
(5, 'Creme Facial Ácido Hialurônico 2% (60g)', 'Emulsão dermatológica hidratante com Ácido Hialurônico a 2% em pote âmbar de 60g.', 89.00, true, NULL),
(6, 'Vitamina D3 Sublingual (50ml)', 'Solução oleosa concentrada de Colecalciferol em frasco conta-gotas âmbar de 50ml.', 52.00, true, NULL)
ON CONFLICT (id) DO NOTHING;

-- 5. Criação das Composições das Fórmulas (Ficha Técnica Farmacêutica)
INSERT INTO product_compositions (product_id, stock_item_id, quantity) VALUES
-- Produto 1: Amoxicilina 500mg (30 Cápsulas)
(1, 1, 15),  -- 15g Amoxicilina
(1, 3, 30),  -- 30 Cápsulas Gelatinosas
(1, 4, 1),   -- 1 Frasco Âmbar 100ml
(1, 5, 5),   -- 5g Excipiente
-- Produto 2: Paracetamol 750mg (20 Cápsulas)
(2, 2, 15),  -- 15g Paracetamol
(2, 3, 20),  -- 20 Cápsulas Gelatinosas
(2, 4, 1),   -- 1 Frasco Âmbar 100ml
(2, 5, 4),   -- 4g Excipiente
-- Produto 3: Vitamina C 1g + D3 (30 Cápsulas)
(3, 6, 30),  -- 30g Vitamina C
(3, 7, 5),   -- 5ml Vitamina D3
(3, 3, 30),  -- 30 Cápsulas Gelatinosas
(3, 4, 1),   -- 1 Frasco Âmbar 100ml
-- Produto 4: Minoxidil 5% Solução Capilar (100ml)
(4, 8, 5),   -- 5g Minoxidil Sulfato
(4, 9, 95),  -- 95ml Veículo Hidroalcoólico
(4, 4, 1),   -- 1 Frasco Âmbar 100ml
-- Produto 5: Creme Facial Ácido Hialurônico 2% (60g)
(5, 12, 2),  -- 2g Ácido Hialurônico
(5, 11, 58), -- 58g Creme Base Dermatológico
(5, 13, 1),  -- 1 Pote Creme Âmbar 60g
-- Produto 6: Vitamina D3 Sublingual (50ml)
(6, 7, 10),  -- 10ml Vitamina D3
(6, 10, 1)   -- 1 Frasco Conta-Gotas Âmbar 50ml
ON CONFLICT (product_id, stock_item_id) DO NOTHING;

-- 6. Criação dos Lotes Iniciais de Estoque (validade > 30 dias para operação inicial)
INSERT INTO stock_lots (stock_item_id, quantity, expires_at, received_at)
SELECT id, current_quantity, CURRENT_DATE + INTERVAL '180 days', CURRENT_TIMESTAMP
FROM stock_items
WHERE current_quantity > 0
  AND id NOT IN (SELECT stock_item_id FROM stock_lots);

-- 7. Atualização das Sequences
SELECT setval('stocks_id_seq', (SELECT COALESCE(MAX(id), 1) FROM stocks));
SELECT setval('stock_items_id_seq', (SELECT COALESCE(MAX(id), 1) FROM stock_items));
SELECT setval('products_id_seq', (SELECT COALESCE(MAX(id), 1) FROM products));
SELECT setval('product_compositions_id_seq', (SELECT COALESCE(MAX(id), 1) FROM product_compositions));
SELECT setval('stock_lots_id_seq', (SELECT COALESCE(MAX(id), 1) FROM stock_lots));
