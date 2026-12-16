-- ==============================================================================
-- INSTÂNCIA 2: FARMÁCIA DE MANIPULAÇÃO (SEED DE INSUMOS E FÓRMULAS)
-- Migration executada apenas pela aplicação Farmácia (orderly_pharma)
-- ==============================================================================

-- 1. Criação do Estoque Principal da Farmácia
INSERT INTO stocks (id, name) VALUES (1, 'Estoque Farmacêutico Principal')
ON CONFLICT (id) DO NOTHING;

-- 2. Criação dos Insumos Farmacêuticos (Princípios Ativos, Fitoterápicos, Dermocosméticos, Excipientes, Cápsulas, Bases e Embalagens)
INSERT INTO stock_items (id, stock_id, name, category, unit, current_quantity, minimum_stock, unit_cost, active) VALUES
-- Insumos base originais (IDs 1 a 12)
(1,  1, 'Amoxicilina Tri-hidratada (Pó)',               'Princípios Ativos',      'GRAMA',     5000,  1000, 0.45, true),
(2,  1, 'Paracetamol (Pó)',                             'Princípios Ativos',      'GRAMA',     6000,  1200, 0.18, true),
(3,  1, 'Omeprazol Pellets Gastrorresistentes',         'Princípios Ativos',      'GRAMA',     2000,  400,  0.65, true),
(4,  1, 'Vitamina D3 Colecalciferol (Base Oleosa)',     'Princípios Ativos',      'MILILITRO', 1500,  300,  0.80, true),
(5,  1, 'Cápsulas Gelatinosas Duras nº 0',              'Cápsulas',               'UNIDADE',   5000,  1000, 0.08, true),
(6,  1, 'Cápsulas Gelatinosas Duras nº 1',              'Cápsulas',               'UNIDADE',   3000,  600,  0.07, true),
(7,  1, 'Frasco Âmbar 60ml com Tampa Lacre',            'Embalagens',             'UNIDADE',   400,   80,   2.20, true),
(8,  1, 'Frasco Âmbar 120ml com Tampa Lacre',           'Embalagens',             'UNIDADE',   300,   60,   2.90, true),
(9,  1, 'Celulose Microcristalina (Excipiente)',        'Excipientes',            'GRAMA',     4000,  800,  0.05, true),
(10, 1, 'Estearato de Magnésio (Lubrificante)',         'Excipientes',            'GRAMA',     1000,  200,  0.09, true),
(11, 1, 'Sílica Gel Dessecante (Sachê)',                'Embalagens',             'UNIDADE',   800,   150,  0.35, true),
(12, 1, 'Solução Oral Veículo Isento de Açúcar',        'Veículos',               'MILILITRO', 3000,  600,  0.06, true),

-- Princípios Ativos e Suplementos adicionais
(13, 1, 'Magnésio Dimalato (Pó)',                       'Princípios Ativos',      'GRAMA',     6000,  1200, 0.35, true),
(14, 1, 'Melatonina Trituração 10% (Pó)',               'Princípios Ativos',      'GRAMA',     1000,  200,  1.80, true),
(15, 1, 'Ácido Ascórbico / Vitamina C (Pó)',            'Princípios Ativos',      'GRAMA',     6000,  1200, 0.22, true),
(16, 1, 'Zinco Quelado Bisglicinato (Pó)',              'Princípios Ativos',      'GRAMA',     1000,  200,  0.90, true),
(17, 1, 'Extrato Seco de Passiflora incarnata',         'Fitoterápicos',          'GRAMA',     3000,  600,  0.42, true),
(18, 1, 'Extrato Seco de Valeriana officinalis',        'Fitoterápicos',          'GRAMA',     2500,  500,  0.55, true),
(19, 1, 'Vitamina C Nanoencapsulada (Estabilizada)',    'Ativos Dermocosméticos', 'GRAMA',     800,   150,  3.50, true),
(20, 1, 'Ácido Hialurônico Baixo Peso Molecular',       'Ativos Dermocosméticos', 'GRAMA',     400,   80,   8.50, true),
(21, 1, 'Ureia Grau Farmacêutico (Pó)',                 'Ativos Dermocosméticos', 'GRAMA',     4000,  800,  0.15, true),
(22, 1, 'Filtro Solar UVA/UVB Amplo Espectro (FPS 50)', 'Ativos Dermocosméticos', 'GRAMA',     2500,  500,  1.40, true),
(23, 1, 'Minoxidil Base (Pó)',                          'Princípios Ativos',      'GRAMA',     1000,  200,  2.80, true),

-- Cápsulas adicionais
(24, 1, 'Cápsulas Vegetais HPMC nº 0',                  'Cápsulas',               'UNIDADE',   4000,  800,  0.12, true),
(25, 1, 'Cápsulas Softgel Ômega 3 1000mg (EPA/DHA)',    'Cápsulas',               'UNIDADE',   4000,  800,  0.48, true),

-- Bases Dermocosméticas e Veículos adicionais
(26, 1, 'Base Sérum Fluido Dermocosmético',             'Bases Dermocosméticas',  'MILILITRO', 4000,  800,  0.30, true),
(27, 1, 'Base Creme Hidratante Hipoalergênico',         'Bases Dermocosméticas',  'GRAMA',     10000, 2000, 0.12, true),
(28, 1, 'Base Gel-Creme Toque Seco Oil-Free',           'Bases Dermocosméticas',  'GRAMA',     6000,  1200, 0.18, true),
(29, 1, 'Veículo Hidroalcoólico com Propilenoglicol',   'Veículos',               'MILILITRO', 6000,  1200, 0.11, true),

-- Embalagens adicionais
(30, 1, 'Frasco Âmbar 150ml com Tampa Lacre',           'Embalagens',             'UNIDADE',   250,   50,   3.40, true),
(31, 1, 'Frasco Conta-Gotas Âmbar Fosco 30ml',          'Embalagens',             'UNIDADE',   250,   50,   5.50, true),
(32, 1, 'Frasco Airless Pump 100g',                     'Embalagens',             'UNIDADE',   200,   40,   6.80, true),
(33, 1, 'Bisnaga Pump Dermocosmética 60g',              'Embalagens',             'UNIDADE',   200,   40,   5.90, true),
(34, 1, 'Frasco Âmbar 60ml com Válvula Spray',          'Embalagens',             'UNIDADE',   250,   50,   4.20, true)
ON CONFLICT (id) DO NOTHING;

-- 3. Criação dos Produtos (Fórmulas Manipuladas) com image_url
INSERT INTO products (id, name, description, price, active, image_url) VALUES
(
    1,
    'Amoxicilina 500mg — 21 Cápsulas',
    'Fórmula antibiótica manipulada em cápsulas gelatinosas duras nº 0, acondicionada em frasco âmbar 60ml com sachê dessecante e controle sanitário de lote.',
    68.90,
    true,
    'https://res.cloudinary.com/xohadyyk/image/upload/v1797428341/amoxicilina500mg21caps.jpg'
),
(
    2,
    'Amoxicilina 500mg — 30 Cápsulas',
    'Fórmula antibiótica manipulada em cápsulas gelatinosas duras nº 0 para tratamento completo de 10 dias, acondicionada em frasco âmbar 120ml com sachê dessecante.',
    89.90,
    true,
    'https://res.cloudinary.com/xohadyyk/image/upload/v1797428342/amoxicilina500mg30caps.jpg'
),
(
    3,
    'Paracetamol 500mg — 30 Cápsulas',
    'Analgésico e antitérmico manipulado em cápsulas gelatinosas duras nº 0, acondicionado em frasco âmbar 120ml com tampa lacre e sachê dessecante.',
    42.00,
    true,
    'https://res.cloudinary.com/xohadyyk/image/upload/v1797428339/paracetamol500mg30caps.jpg'
),
(
    4,
    'Paracetamol 750mg — 20 Cápsulas',
    'Fórmula analgésica manipulada de 750mg em cápsulas gelatinosas duras nº 0, acondicionada em frasco âmbar 60ml com tampa lacre.',
    46.50,
    true,
    'https://res.cloudinary.com/xohadyyk/image/upload/v1797428341/paracetamol750mg20caps.jpg'
),
(
    5,
    'Omeprazol 20mg — 30 Cápsulas',
    'Inibidor da bomba de prótons manipulado com pellets gastrorresistentes em cápsulas gelatinosas duras nº 1, acondicionado em frasco âmbar 60ml com sílica gel.',
    39.90,
    true,
    'https://res.cloudinary.com/xohadyyk/image/upload/v1797428344/omeprazol20mg30caps.jpg'
),
(
    6,
    'Vitamina D3 2000UI Gotas — 30ml',
    'Suplemento manipulado de colecalciferol em veículo oleoso isento de açúcar, acondicionado em frasco âmbar 60ml para proteção fotossensível.',
    54.90,
    true,
    'https://res.cloudinary.com/xohadyyk/image/upload/v1797428344/vitaminaD3Gotas30ml.jpg'
),
(
    7,
    'Magnésio Dimalato 500mg — 60 Cápsulas',
    'Suplemento mineral manipulado em cápsulas vegetais HPMC nº 0 para suporte muscular, energético e neuromuscular, acondicionado em frasco âmbar 120ml com sílica gel.',
    64.90,
    true,
    'https://res.cloudinary.com/xohadyyk/image/upload/v1797428341/magnesioDimalato60cap.jpg'
),
(
    8,
    'Melatonina 3mg — 60 Cápsulas',
    'Fórmula manipulada de melatonina em cápsulas gelatinosas duras nº 1 para auxílio na regulação do ciclo circadiano e qualidade do sono, em frasco âmbar 60ml com tampa lacre.',
    49.90,
    true,
    'https://res.cloudinary.com/xohadyyk/image/upload/v1797428345/melatonina3mg60caps.jpg'
),
(
    9,
    'Vitamina C 500mg + Zinco — 60 Cápsulas',
    'Combinação antioxidante manipulada com ácido ascórbico e zinco quelado bisglicinato em cápsulas gelatinosas duras nº 0 para reforço imunológico, em frasco âmbar 120ml.',
    58.90,
    true,
    'https://res.cloudinary.com/xohadyyk/image/upload/v1797428344/vitaminaCZinco60caps.jpg'
),
(
    10,
    'Ômega 3 Concentrado 1000mg — 60 Cápsulas Softgel',
    'Óleo de peixe concentrado rico em EPA e DHA em cápsulas softgel de alta absorção, fracionado com controle sanitário de lote em frasco âmbar 150ml com sachê dessecante.',
    79.90,
    true,
    'https://res.cloudinary.com/xohadyyk/image/upload/v1797428345/omega31000mg60caps.jpg'
),
(
    11,
    'Passiflora + Valeriana (Calmante Natural) — 60 Cápsulas',
    'Fórmula fitoterápica manipulada com extratos secos padronizados de Passiflora incarnata e Valeriana officinalis em cápsulas vegetais HPMC nº 0, em frasco âmbar 120ml.',
    56.90,
    true,
    'https://res.cloudinary.com/xohadyyk/image/upload/v1797428341/passifloraValeriana60caps.jpg'
),
(
    12,
    'Sérum Vitamina C 10% + Ácido Hialurônico — 30ml',
    'Sérum dermocosmético manipulado com vitamina C nanoencapsulada estabilizada e ácido hialurônico de baixo peso molecular para luminosidade e hidratação facial, em frasco conta-gotas âmbar fosco 30ml.',
    89.90,
    true,
    'https://res.cloudinary.com/xohadyyk/image/upload/v1797428343/serumVitaminaC30ml.jpg'
),
(
    13,
    'Creme Hidratante com Ureia 10% — 100g',
    'Creme dermocosmético manipulado com ureia grau farmacêutico a 10% em base hipoalergênica para hidratação intensa de peles secas e ásperas, em frasco airless pump 100g.',
    62.90,
    true,
    'https://res.cloudinary.com/xohadyyk/image/upload/v1797428340/cremeUreia100g.jpg'
),
(
    14,
    'Protetor Solar Manipulado FPS 50 Toque Seco — 60g',
    'Fotoprotetor facial manipulado de amplo espectro UVA/UVB FPS 50 em base gel-creme oil-free de rápida absorção e acabamento matte, em bisnaga pump dermocosmética 60g.',
    74.90,
    true,
    'https://res.cloudinary.com/xohadyyk/image/upload/v1797428343/protetorSolarFps5060g.jpg'
),
(
    15,
    'Minoxidil 5% Solução Capilar — 60ml',
    'Solução capilar manipulada de minoxidil a 5% em veículo hidroalcoólico com propilenoglicol para estímulo do crescimento folicular, em frasco âmbar 60ml com válvula spray.',
    69.90,
    true,
    'https://res.cloudinary.com/xohadyyk/image/upload/v1797428345/minoxidil5Solucao60ml.jpg'
)
ON CONFLICT (id) DO NOTHING;

-- 4. Criação das Composições das Fórmulas (Ficha Técnica de Manipulação)
INSERT INTO product_compositions (product_id, stock_item_id, quantity) VALUES
-- Fórmula 1: Amoxicilina 500mg — 21 Cápsulas
(1,  1,  11), -- 11g Amoxicilina Tri-hidratada
(1,  5,  21), -- 21 Cápsulas Gelatinosas Duras nº 0
(1,  9,  4),  -- 4g Celulose Microcristalina
(1,  10, 1),  -- 1g Estearato de Magnésio
(1,  7,  1),  -- 1 Frasco Âmbar 60ml
(1,  11, 1),  -- 1 Sílica Gel Dessecante

-- Fórmula 2: Amoxicilina 500mg — 30 Cápsulas
(2,  1,  15), -- 15g Amoxicilina Tri-hidratada
(2,  5,  30), -- 30 Cápsulas Gelatinosas Duras nº 0
(2,  9,  5),  -- 5g Celulose Microcristalina
(2,  10, 1),  -- 1g Estearato de Magnésio
(2,  8,  1),  -- 1 Frasco Âmbar 120ml
(2,  11, 1),  -- 1 Sílica Gel Dessecante

-- Fórmula 3: Paracetamol 500mg — 30 Cápsulas
(3,  2,  15), -- 15g Paracetamol
(3,  5,  30), -- 30 Cápsulas Gelatinosas Duras nº 0
(3,  9,  5),  -- 5g Celulose Microcristalina
(3,  10, 1),  -- 1g Estearato de Magnésio
(3,  8,  1),  -- 1 Frasco Âmbar 120ml
(3,  11, 1),  -- 1 Sílica Gel Dessecante

-- Fórmula 4: Paracetamol 750mg — 20 Cápsulas
(4,  2,  15), -- 15g Paracetamol
(4,  5,  20), -- 20 Cápsulas Gelatinosas Duras nº 0
(4,  9,  3),  -- 3g Celulose Microcristalina
(4,  10, 1),  -- 1g Estearato de Magnésio
(4,  7,  1),  -- 1 Frasco Âmbar 60ml
(4,  11, 1),  -- 1 Sílica Gel Dessecante

-- Fórmula 5: Omeprazol 20mg — 30 Cápsulas
(5,  3,  3),  -- 3g Omeprazol Pellets Gastrorresistentes
(5,  6,  30), -- 30 Cápsulas Gelatinosas Duras nº 1
(5,  9,  5),  -- 5g Celulose Microcristalina
(5,  7,  1),  -- 1 Frasco Âmbar 60ml
(5,  11, 1),  -- 1 Sílica Gel Dessecante

-- Fórmula 6: Vitamina D3 2000UI Gotas — 30ml
(6,  4,  5),  -- 5ml Vitamina D3 Colecalciferol
(6,  12, 25), -- 25ml Solução Oral Veículo Isento de Açúcar
(6,  7,  1),  -- 1 Frasco Âmbar 60ml

-- Fórmula 7: Magnésio Dimalato 500mg — 60 Cápsulas
(7,  13, 30), -- 30g Magnésio Dimalato
(7,  24, 60), -- 60 Cápsulas Vegetais HPMC nº 0
(7,  9,  8),  -- 8g Celulose Microcristalina
(7,  10, 1),  -- 1g Estearato de Magnésio
(7,  8,  1),  -- 1 Frasco Âmbar 120ml
(7,  11, 1),  -- 1 Sílica Gel Dessecante

-- Fórmula 8: Melatonina 3mg — 60 Cápsulas
(8,  14, 2),  -- 2g Melatonina Trituração 10%
(8,  6,  60), -- 60 Cápsulas Gelatinosas Duras nº 1
(8,  9,  12), -- 12g Celulose Microcristalina
(8,  10, 1),  -- 1g Estearato de Magnésio
(8,  7,  1),  -- 1 Frasco Âmbar 60ml
(8,  11, 1),  -- 1 Sílica Gel Dessecante

-- Fórmula 9: Vitamina C 500mg + Zinco — 60 Cápsulas
(9,  15, 30), -- 30g Ácido Ascórbico / Vitamina C
(9,  16, 2),  -- 2g Zinco Quelado Bisglicinato
(9,  5,  60), -- 60 Cápsulas Gelatinosas Duras nº 0
(9,  9,  6),  -- 6g Celulose Microcristalina
(9,  10, 1),  -- 1g Estearato de Magnésio
(9,  8,  1),  -- 1 Frasco Âmbar 120ml
(9,  11, 1),  -- 1 Sílica Gel Dessecante

-- Fórmula 10: Ômega 3 Concentrado 1000mg — 60 Cápsulas Softgel
(10, 25, 60), -- 60 Cápsulas Softgel Ômega 3 1000mg
(10, 30, 1),  -- 1 Frasco Âmbar 150ml
(10, 11, 1),  -- 1 Sílica Gel Dessecante

-- Fórmula 11: Passiflora + Valeriana (Calmante Natural) — 60 Cápsulas
(11, 17, 15), -- 15g Extrato Seco de Passiflora incarnata
(11, 18, 10), -- 10g Extrato Seco de Valeriana officinalis
(11, 24, 60), -- 60 Cápsulas Vegetais HPMC nº 0
(11, 9,  5),  -- 5g Celulose Microcristalina
(11, 10, 1),  -- 1g Estearato de Magnésio
(11, 8,  1),  -- 1 Frasco Âmbar 120ml
(11, 11, 1),  -- 1 Sílica Gel Dessecante

-- Fórmula 12: Sérum Vitamina C 10% + Ácido Hialurônico — 30ml
(12, 19, 3),  -- 3g Vitamina C Nanoencapsulada
(12, 20, 1),  -- 1g Ácido Hialurônico Baixo Peso Molecular
(12, 26, 26), -- 26ml Base Sérum Fluido Dermocosmético
(12, 31, 1),  -- 1 Frasco Conta-Gotas Âmbar Fosco 30ml

-- Fórmula 13: Creme Hidratante com Ureia 10% — 100g
(13, 21, 10), -- 10g Ureia Grau Farmacêutico
(13, 27, 90), -- 90g Base Creme Hidratante Hipoalergênico
(13, 32, 1),  -- 1 Frasco Airless Pump 100g

-- Fórmula 14: Protetor Solar Manipulado FPS 50 Toque Seco — 60g
(14, 22, 12), -- 12g Filtro Solar UVA/UVB Amplo Espectro
(14, 28, 48), -- 48g Base Gel-Creme Toque Seco Oil-Free
(14, 33, 1),  -- 1 Bisnaga Pump Dermocosmética 60g

-- Fórmula 15: Minoxidil 5% Solução Capilar — 60ml
(15, 23, 3),  -- 3g Minoxidil Base
(15, 29, 57), -- 57ml Veículo Hidroalcoólico com Propilenoglicol
(15, 34, 1)   -- 1 Frasco Âmbar 60ml com Válvula Spray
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
