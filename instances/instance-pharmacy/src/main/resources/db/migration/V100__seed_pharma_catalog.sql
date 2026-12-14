-- ==============================================================================
-- INSTÂNCIA 2: FARMÁCIA DE MANIPULAÇÃO (SEED DE INSUMOS E FÓRMULAS)
-- Migration executada apenas pela aplicação Farmácia (orderly_pharma)
-- ==============================================================================

-- 1. Criação do Estoque Principal da Farmácia
INSERT INTO stocks (id, name) VALUES (1, 'Estoque Farmacêutico Principal')
ON CONFLICT (id) DO NOTHING;

-- 2. Criação dos Insumos Farmacêuticos (Princípios Ativos, Excipientes, Cápsulas e Embalagens)
INSERT INTO stock_items (id, stock_id, name, category, unit, current_quantity, minimum_stock, unit_cost, active) VALUES
(1,  1, 'Amoxicilina Tri-hidratada (Pó)',           'Princípios Ativos', 'GRAMA',     5000, 1000, 0.45, true),
(2,  1, 'Paracetamol (Pó)',                         'Princípios Ativos', 'GRAMA',     6000, 1200, 0.18, true),
(3,  1, 'Omeprazol Pellets Gastrorresistentes',     'Princípios Ativos', 'GRAMA',     2000, 400,  0.65, true),
(4,  1, 'Vitamina D3 Colecalciferol (Base Oleosa)', 'Princípios Ativos', 'MILILITRO', 1500, 300,  0.80, true),
(5,  1, 'Cápsulas Gelatinosas Duras nº 0',          'Cápsulas',          'UNIDADE',   5000, 1000, 0.08, true),
(6,  1, 'Cápsulas Gelatinosas Duras nº 1',          'Cápsulas',          'UNIDADE',   3000, 600,  0.07, true),
(7,  1, 'Frasco Âmbar 60ml com Tampa Lacre',        'Embalagens',        'UNIDADE',   400,  80,   2.20, true),
(8,  1, 'Frasco Âmbar 120ml com Tampa Lacre',       'Embalagens',        'UNIDADE',   300,  60,   2.90, true),
(9,  1, 'Celulose Microcristalina (Excipiente)',    'Excipientes',       'GRAMA',     4000, 800,  0.05, true),
(10, 1, 'Estearato de Magnésio (Lubrificante)',     'Excipientes',       'GRAMA',     1000, 200,  0.09, true),
(11, 1, 'Sílica Gel Dessecante (Sachê)',            'Embalagens',        'UNIDADE',   800,  150,  0.35, true),
(12, 1, 'Solução Oral Veículo Isento de Açúcar',    'Veículos',          'MILILITRO', 3000, 600,  0.06, true)
ON CONFLICT (id) DO NOTHING;

-- 3. Criação dos Produtos (Fórmulas Manipuladas)
INSERT INTO products (id, name, description, price, active, image_url) VALUES
(
    1,
    'Amoxicilina 500mg — 21 Cápsulas',
    'Fórmula antibiótica manipulada em cápsulas gelatinosas duras nº 0, acondicionada em frasco âmbar 60ml com sachê dessecante e controle sanitário de lote.',
    68.90,
    true,
    NULL
),
(
    2,
    'Amoxicilina 500mg — 30 Cápsulas',
    'Fórmula antibiótica manipulada em cápsulas gelatinosas duras nº 0 para tratamento completo de 10 dias, acondicionada em frasco âmbar 120ml com sachê dessecante.',
    89.90,
    true,
    NULL
),
(
    3,
    'Paracetamol 500mg — 30 Cápsulas',
    'Analgésico e antitérmico manipulado em cápsulas gelatinosas duras nº 0, acondicionado em frasco âmbar 120ml com tampa lacre e sachê dessecante.',
    42.00,
    true,
    NULL
),
(
    4,
    'Paracetamol 750mg — 20 Cápsulas',
    'Fórmula analgésica manipulada de 750mg em cápsulas gelatinosas duras nº 0, acondicionada em frasco âmbar 60ml com tampa lacre.',
    46.50,
    true,
    NULL
),
(
    5,
    'Omeprazol 20mg — 30 Cápsulas',
    'Inibidor da bomba de prótons manipulado com pellets gastrorresistentes em cápsulas gelatinosas duras nº 1, acondicionado em frasco âmbar 60ml com sílica gel.',
    39.90,
    true,
    NULL
),
(
    6,
    'Vitamina D3 2000UI Gotas — 30ml',
    'Suplemento manipulado de colecalciferol em veículo oleoso isento de açúcar, acondicionado em frasco âmbar 60ml para proteção fotossensível.',
    54.90,
    true,
    NULL
)
ON CONFLICT (id) DO NOTHING;

-- 4. Criação das Composições das Fórmulas (Ficha Técnica de Manipulação)
INSERT INTO product_compositions (product_id, stock_item_id, quantity) VALUES
-- Fórmula 1: Amoxicilina 500mg — 21 Cápsulas
(1, 1,  11), -- 11g Amoxicilina Tri-hidratada
(1, 5,  21), -- 21 Cápsulas Gelatinosas Duras nº 0
(1, 9,  4),  -- 4g Celulose Microcristalina
(1, 10, 1),  -- 1g Estearato de Magnésio
(1, 7,  1),  -- 1 Frasco Âmbar 60ml
(1, 11, 1),  -- 1 Sílica Gel Dessecante

-- Fórmula 2: Amoxicilina 500mg — 30 Cápsulas
(2, 1,  15), -- 15g Amoxicilina Tri-hidratada
(2, 5,  30), -- 30 Cápsulas Gelatinosas Duras nº 0
(2, 9,  5),  -- 5g Celulose Microcristalina
(2, 10, 1),  -- 1g Estearato de Magnésio
(2, 8,  1),  -- 1 Frasco Âmbar 120ml
(2, 11, 1),  -- 1 Sílica Gel Dessecante

-- Fórmula 3: Paracetamol 500mg — 30 Cápsulas
(3, 2,  15), -- 15g Paracetamol
(3, 5,  30), -- 30 Cápsulas Gelatinosas Duras nº 0
(3, 9,  5),  -- 5g Celulose Microcristalina
(3, 10, 1),  -- 1g Estearato de Magnésio
(3, 8,  1),  -- 1 Frasco Âmbar 120ml
(3, 11, 1),  -- 1 Sílica Gel Dessecante

-- Fórmula 4: Paracetamol 750mg — 20 Cápsulas
(4, 2,  15), -- 15g Paracetamol
(4, 5,  20), -- 20 Cápsulas Gelatinosas Duras nº 0
(4, 9,  3),  -- 3g Celulose Microcristalina
(4, 10, 1),  -- 1g Estearato de Magnésio
(4, 7,  1),  -- 1 Frasco Âmbar 60ml
(4, 11, 1),  -- 1 Sílica Gel Dessecante

-- Fórmula 5: Omeprazol 20mg — 30 Cápsulas
(5, 3,  3),  -- 3g Omeprazol Pellets Gastrorresistentes
(5, 6,  30), -- 30 Cápsulas Gelatinosas Duras nº 1
(5, 9,  5),  -- 5g Celulose Microcristalina
(5, 7,  1),  -- 1 Frasco Âmbar 60ml
(5, 11, 1),  -- 1 Sílica Gel Dessecante

-- Fórmula 6: Vitamina D3 2000UI Gotas — 30ml
(6, 4,  5),  -- 5ml Vitamina D3 Colecalciferol
(6, 12, 25), -- 25ml Solução Oral Veículo Isento de Açúcar
(6, 7,  1)   -- 1 Frasco Âmbar 60ml
ON CONFLICT (product_id, stock_item_id) DO NOTHING;

-- 5. Criação dos Lotes Iniciais de Estoque (Validade de 180 dias, acima da margem de 30 dias)
INSERT INTO stock_lots (stock_item_id, quantity, expires_at, received_at)
SELECT id, current_quantity, CURRENT_DATE + INTERVAL '180 days', CURRENT_TIMESTAMP
FROM stock_items
WHERE current_quantity > 0
  AND id NOT IN (SELECT stock_item_id FROM stock_lots);

-- 6. Atualização das Sequences
SELECT setval('stocks_id_seq', (SELECT COALESCE(MAX(id), 1) FROM stocks));
SELECT setval('stock_items_id_seq', (SELECT COALESCE(MAX(id), 1) FROM stock_items));
SELECT setval('products_id_seq', (SELECT COALESCE(MAX(id), 1) FROM products));
SELECT setval('product_compositions_id_seq', (SELECT COALESCE(MAX(id), 1) FROM product_compositions));
SELECT setval('stock_lots_id_seq', (SELECT COALESCE(MAX(id), 1) FROM stock_lots));
