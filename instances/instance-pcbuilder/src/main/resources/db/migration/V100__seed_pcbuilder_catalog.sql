-- ==============================================================================
-- INSTÂNCIA 2: PC BUILDER (SEED DE CATÁLOGO DE MÁQUINAS E COMPONENTES)
-- Migration executada apenas pela aplicação Orderly Custom Rigs (PC Builder)
-- ==============================================================================

-- 1. Criação do Estoque Principal de Hardware
INSERT INTO stocks (id, name) VALUES (1, 'Estoque Principal')
ON CONFLICT (id) DO NOTHING;

-- 2. Criação dos Componentes de Hardware (Stock Items)
INSERT INTO stock_items (id, stock_id, name, category, unit, current_quantity, minimum_stock, unit_cost, active) VALUES
-- Processadores
(1,  1, 'Processador AMD Ryzen 5 5600GT',                         'Processadores',   'UNIDADE', 20, 5,  720.00,  true),
(2,  1, 'Processador AMD Ryzen 5 5600',                           'Processadores',   'UNIDADE', 20, 5,  750.00,  true),
(3,  1, 'Processador AMD Ryzen 5 7600 (AM5)',                     'Processadores',   'UNIDADE', 15, 4,  1250.00, true),
(4,  1, 'Processador Intel Core i5-14600K',                       'Processadores',   'UNIDADE', 15, 4,  1650.00, true),
(5,  1, 'Processador AMD Ryzen 7 9800X3D',                        'Processadores',   'UNIDADE', 10, 3,  3100.00, true),
(6,  1, 'Processador AMD Ryzen 9 9950X',                          'Processadores',   'UNIDADE', 8,  2,  3850.00, true),

-- Placas-Mãe
(7,  1, 'Placa-Mãe Micro-ATX B550M (AM4)',                        'Placas-Mãe',      'UNIDADE', 30, 8,  480.00,  true),
(8,  1, 'Placa-Mãe ATX B650 DDR5 (AM5)',                          'Placas-Mãe',      'UNIDADE', 15, 4,  980.00,  true),
(9,  1, 'Placa-Mãe ATX B760 DDR5 Branca/Prata (LGA1700)',         'Placas-Mãe',      'UNIDADE', 15, 4,  1150.00, true),
(10, 1, 'Placa-Mãe ATX X870E DDR5 (AM5)',                         'Placas-Mãe',      'UNIDADE', 12, 3,  2350.00, true),

-- Placas de Vídeo
(11, 1, 'Placa de Vídeo Radeon RX 6600 8GB Dual-Fan',             'Placas de Vídeo', 'UNIDADE', 18, 5,  1250.00, true),
(12, 1, 'Placa de Vídeo GeForce RTX 4060 Ti 8GB Triple-Fan',      'Placas de Vídeo', 'UNIDADE', 15, 4,  2450.00, true),
(13, 1, 'Placa de Vídeo GeForce RTX 4070 12GB Triple-Fan Branca', 'Placas de Vídeo', 'UNIDADE', 12, 3,  3650.00, true),
(14, 1, 'Placa de Vídeo GeForce RTX 4080 Super 16GB Triple-Fan',  'Placas de Vídeo', 'UNIDADE', 8,  2,  6800.00, true),
(15, 1, 'Placa de Vídeo GeForce RTX 4090 24GB Stealth',           'Placas de Vídeo', 'UNIDADE', 6,  2,  11500.00,true),

-- Memórias RAM
(16, 1, 'Memória RAM 8GB DDR4 3200MHz Preta',                     'Memórias RAM',    'UNIDADE', 60, 16, 110.00,  true),
(17, 1, 'Memória RAM 16GB DDR5 6000MHz RGB Preta',                'Memórias RAM',    'UNIDADE', 50, 12, 380.00,  true),
(18, 1, 'Memória RAM 16GB DDR5 6000MHz LED Branca',               'Memórias RAM',    'UNIDADE', 30, 8,  400.00,  true),
(19, 1, 'Memória RAM 32GB DDR5 6000MHz Preta Fosca',              'Memórias RAM',    'UNIDADE', 32, 8,  720.00,  true),

-- Armazenamento
(20, 1, 'SSD NVMe 500GB PCIe 4.0',                                'Armazenamento',   'UNIDADE', 25, 6,  220.00,  true),
(21, 1, 'SSD NVMe 1TB PCIe 4.0',                                  'Armazenamento',   'UNIDADE', 35, 10, 340.00,  true),
(22, 1, 'SSD NVMe 2TB PCIe 4.0',                                  'Armazenamento',   'UNIDADE', 30, 8,  680.00,  true),

-- Refrigeração (Coolers e Ventoinhas)
(23, 1, 'Air Cooler Compacto Padrão',                             'Refrigeração',    'UNIDADE', 25, 6,  65.00,   true),
(24, 1, 'Air Cooler Torre 120mm Alumínio Preto',                  'Refrigeração',    'UNIDADE', 20, 5,  120.00,  true),
(25, 1, 'Water Cooler AIO 240mm Preto',                           'Refrigeração',    'UNIDADE', 15, 4,  390.00,  true),
(26, 1, 'Water Cooler AIO 240mm Branco',                          'Refrigeração',    'UNIDADE', 15, 4,  430.00,  true),
(27, 1, 'Water Cooler AIO 360mm com Tela LCD',                    'Refrigeração',    'UNIDADE', 10, 3,  1250.00, true),
(28, 1, 'Water Cooler AIO 360mm Preto Fosco',                     'Refrigeração',    'UNIDADE', 10, 3,  890.00,  true),
(29, 1, 'Ventoinha 120mm LED Azul Ciano',                         'Refrigeração',    'UNIDADE', 60, 15, 35.00,   true),
(30, 1, 'Ventoinha 120mm ARGB Preta',                             'Refrigeração',    'UNIDADE', 60, 16, 45.00,   true),
(31, 1, 'Ventoinha 120mm LED Branca',                             'Refrigeração',    'UNIDADE', 50, 12, 50.00,   true),
(32, 1, 'Ventoinha 120mm Infinity Mirror ARGB',                   'Refrigeração',    'UNIDADE', 72, 18, 95.00,   true),
(33, 1, 'Ventoinha 120mm Alta Performance Preta',                 'Refrigeração',    'UNIDADE', 48, 12, 110.00,  true),

-- Fontes de Alimentação
(34, 1, 'Fonte 500W 80 Plus Bronze',                              'Fontes',          'UNIDADE', 20, 5,  230.00,  true),
(35, 1, 'Fonte 550W 80 Plus Bronze',                              'Fontes',          'UNIDADE', 20, 5,  280.00,  true),
(36, 1, 'Fonte 750W 80 Plus Gold Modular',                        'Fontes',          'UNIDADE', 25, 6,  520.00,  true),
(37, 1, 'Fonte 1000W 80 Plus Platinum Modular ATX 3.0',           'Fontes',          'UNIDADE', 15, 4,  1100.00, true),

-- Gabinetes
(38, 1, 'Gabinete Micro-ATX Preto Fosco Minimalista',             'Gabinetes',       'UNIDADE', 18, 5,  185.00,  true),
(39, 1, 'Gabinete Mid-Tower Mesh Compacto Preto',                 'Gabinetes',       'UNIDADE', 18, 5,  260.00,  true),
(40, 1, 'Gabinete Mid-Tower Airflow Preto Vidro Fumê',            'Gabinetes',       'UNIDADE', 15, 4,  420.00,  true),
(41, 1, 'Gabinete Mid-Tower Airflow Branco Fosco',                'Gabinetes',       'UNIDADE', 15, 4,  460.00,  true),
(42, 1, 'Gabinete Aquário Dual-Chamber Panorâmico Preto',         'Gabinetes',       'UNIDADE', 10, 3,  980.00,  true),
(43, 1, 'Gabinete Full-Tower Alumínio e Madeira Escura',          'Gabinetes',       'UNIDADE', 8,  2,  1150.00, true)
ON CONFLICT (id) DO NOTHING;

-- 3. Criação dos Produtos (Máquinas Montadas) com Especificações e image_url
INSERT INTO products (id, name, description, price, active, image_url) VALUES
(
    1,
    'PC Entrada Minimalista - Nova Start Office',
    'Máquina compacta e silenciosa ideal para escritório, estudos e produtividade diária. Especificações: Processador AMD Ryzen 5 5600GT (gráficos integrados Radeon Vega 7), Placa-Mãe Micro-ATX B550M, 16GB RAM DDR4 3200MHz (2x8GB), SSD NVMe 500GB PCIe 4.0, Air Cooler Compacto Padrão, Fonte 500W 80 Plus Bronze e Gabinete Micro-ATX Preto Fosco Minimalista.',
    2599.90,
    true,
    'https://res.cloudinary.com/xohadyyk/image/upload/v1797245898/entrada_mini.jpg'
),
(
    2,
    'PC Gamer Entrada - Spark RX',
    'O setup ideal para entrar no mundo gamer em Full HD com ótimo custo-benefício. Especificações: Processador AMD Ryzen 5 5600, Placa de Vídeo Radeon RX 6600 8GB Dual-Fan, Placa-Mãe Micro-ATX B550M, 16GB RAM DDR4 3200MHz (2x8GB), SSD NVMe 1TB PCIe 4.0, Air Cooler Torre 120mm Preto, 3x Ventoinhas 120mm LED Azul Ciano, Fonte 550W 80 Plus Bronze e Gabinete Mid-Tower Mesh Compacto Preto.',
    4499.90,
    true,
    'https://res.cloudinary.com/xohadyyk/image/upload/v1797245898/entrada_gamer.jpg'
),
(
    3,
    'PC Gamer Intermediário - Pulse RTX',
    'Alto desempenho em Full HD Ultra e Quad HD na plataforma AM5 com refrigeração líquida. Especificações: Processador AMD Ryzen 5 7600, Placa de Vídeo GeForce RTX 4060 Ti 8GB Triple-Fan, Placa-Mãe ATX B650 DDR5, 32GB RAM DDR5 6000MHz RGB (2x16GB), SSD NVMe 1TB PCIe 4.0, Water Cooler AIO 240mm Preto, 4x Ventoinhas 120mm ARGB Pretas, Fonte 750W 80 Plus Gold Modular e Gabinete Mid-Tower Airflow Preto Vidro Fumê.',
    8499.90,
    true,
    'https://res.cloudinary.com/xohadyyk/image/upload/v1797245902/intermed_preto.jpg'
),
(
    4,
    'PC Intermediário Branco - Frost Creator',
    'Estética clean all-white com potência equilibrada para criação de conteúdo, edição e jogos em Quad HD. Especificações: Processador Intel Core i5-14600K, Placa de Vídeo GeForce RTX 4070 12GB Triple-Fan Branca, Placa-Mãe ATX B760 DDR5 Branca/Prata, 32GB RAM DDR5 6000MHz LED Branca (2x16GB), SSD NVMe 2TB PCIe 4.0, Water Cooler AIO 240mm Branco, 4x Ventoinhas 120mm LED Brancas, Fonte 750W 80 Plus Gold Modular e Gabinete Mid-Tower Airflow Branco Fosco.',
    10999.90,
    true,
    'https://res.cloudinary.com/xohadyyk/image/upload/v1797245901/intermed_branco.jpg'
),
(
    5,
    'PC High-End Gamer - Apex Vision Showcase',
    'Máquina entusiasta em gabinete aquário panorâmico projetada para jogos em 4K com taxas de quadros extremas. Especificações: Processador AMD Ryzen 7 9800X3D, Placa de Vídeo GeForce RTX 4080 Super 16GB Triple-Fan, Placa-Mãe ATX X870E DDR5, 64GB RAM DDR5 6000MHz RGB (4x16GB), SSD NVMe 2TB PCIe 4.0, Water Cooler AIO 360mm com Tela LCD, 9x Ventoinhas 120mm Infinity Mirror ARGB, Fonte 1000W 80 Plus Platinum Modular ATX 3.0 e Gabinete Aquário Dual-Chamber Panorâmico Preto.',
    21499.90,
    true,
    'https://res.cloudinary.com/xohadyyk/image/upload/v1797245897/high_preto.jpg'
),
(
    6,
    'PC High-End Workstation - Titan Pro Stealth',
    'Workstation topo de linha de visual sóbrio e luxuoso para renderização 3D, inteligência artificial e cargas de trabalho pesadas. Especificações: Processador AMD Ryzen 9 9950X, Placa de Vídeo GeForce RTX 4090 24GB Stealth, Placa-Mãe ATX X870E DDR5, 128GB RAM DDR5 6000MHz Preta Fosca (4x32GB), 4TB SSD NVMe PCIe 4.0 (2x2TB), Water Cooler AIO 360mm Preto Fosco, 6x Ventoinhas 120mm Alta Performance Pretas, Fonte 1000W 80 Plus Platinum Modular ATX 3.0 e Gabinete Full-Tower Alumínio e Madeira Escura.',
    29499.90,
    true,
    'https://res.cloudinary.com/xohadyyk/image/upload/v1797245896/high_madeira.jpg'
)
ON CONFLICT (id) DO NOTHING;

-- 4. Criação das Composições dos Produtos (Ficha Técnica / Lista de Peças)
INSERT INTO product_compositions (product_id, stock_item_id, quantity) VALUES
-- Produto 1: PC Entrada Minimalista - Nova Start Office
(1, 1,  1), -- 1x AMD Ryzen 5 5600GT
(1, 7,  1), -- 1x Placa-Mãe Micro-ATX B550M
(1, 16, 2), -- 2x RAM 8GB DDR4 3200MHz
(1, 20, 1), -- 1x SSD NVMe 500GB
(1, 23, 1), -- 1x Air Cooler Compacto Padrão
(1, 34, 1), -- 1x Fonte 500W 80 Plus Bronze
(1, 38, 1), -- 1x Gabinete Micro-ATX Preto Fosco Minimalista

-- Produto 2: PC Gamer Entrada - Spark RX
(2, 2,  1), -- 1x AMD Ryzen 5 5600
(2, 7,  1), -- 1x Placa-Mãe Micro-ATX B550M
(2, 11, 1), -- 1x Radeon RX 6600 8GB Dual-Fan
(2, 16, 2), -- 2x RAM 8GB DDR4 3200MHz
(2, 21, 1), -- 1x SSD NVMe 1TB
(2, 24, 1), -- 1x Air Cooler Torre 120mm Preto
(2, 29, 3), -- 3x Ventoinha 120mm LED Azul Ciano
(2, 35, 1), -- 1x Fonte 550W 80 Plus Bronze
(2, 39, 1), -- 1x Gabinete Mid-Tower Mesh Compacto Preto

-- Produto 3: PC Gamer Intermediário - Pulse RTX
(3, 3,  1), -- 1x AMD Ryzen 5 7600
(3, 8,  1), -- 1x Placa-Mãe ATX B650 DDR5
(3, 12, 1), -- 1x GeForce RTX 4060 Ti 8GB Triple-Fan
(3, 17, 2), -- 2x RAM 16GB DDR5 6000MHz RGB Preta
(3, 21, 1), -- 1x SSD NVMe 1TB
(3, 25, 1), -- 1x Water Cooler AIO 240mm Preto
(3, 30, 4), -- 4x Ventoinha 120mm ARGB Preta
(3, 36, 1), -- 1x Fonte 750W 80 Plus Gold Modular
(3, 40, 1), -- 1x Gabinete Mid-Tower Airflow Preto Vidro Fumê

-- Produto 4: PC Intermediário Branco - Frost Creator
(4, 4,  1), -- 1x Intel Core i5-14600K
(4, 9,  1), -- 1x Placa-Mãe ATX B760 DDR5 Branca/Prata
(4, 13, 1), -- 1x GeForce RTX 4070 12GB Triple-Fan Branca
(4, 18, 2), -- 2x RAM 16GB DDR5 6000MHz LED Branca
(4, 22, 1), -- 1x SSD NVMe 2TB
(4, 26, 1), -- 1x Water Cooler AIO 240mm Branco
(4, 31, 4), -- 4x Ventoinha 120mm LED Branca
(4, 36, 1), -- 1x Fonte 750W 80 Plus Gold Modular
(4, 41, 1), -- 1x Gabinete Mid-Tower Airflow Branco Fosco

-- Produto 5: PC High-End Gamer - Apex Vision Showcase
(5, 5,  1), -- 1x AMD Ryzen 7 9800X3D
(5, 10, 1), -- 1x Placa-Mãe ATX X870E DDR5
(5, 14, 1), -- 1x GeForce RTX 4080 Super 16GB Triple-Fan
(5, 17, 4), -- 4x RAM 16GB DDR5 6000MHz RGB Preta
(5, 22, 1), -- 1x SSD NVMe 2TB
(5, 27, 1), -- 1x Water Cooler AIO 360mm com Tela LCD
(5, 32, 9), -- 9x Ventoinha 120mm Infinity Mirror ARGB
(5, 37, 1), -- 1x Fonte 1000W 80 Plus Platinum Modular ATX 3.0
(5, 42, 1), -- 1x Gabinete Aquário Dual-Chamber Panorâmico Preto

-- Produto 6: PC High-End Workstation - Titan Pro Stealth
(6, 6,  1), -- 1x AMD Ryzen 9 9950X
(6, 10, 1), -- 1x Placa-Mãe ATX X870E DDR5
(6, 15, 1), -- 1x GeForce RTX 4090 24GB Stealth
(6, 19, 4), -- 4x RAM 32GB DDR5 6000MHz Preta Fosca
(6, 22, 2), -- 2x SSD NVMe 2TB (4TB total)
(6, 28, 1), -- 1x Water Cooler AIO 360mm Preto Fosco
(6, 33, 6), -- 6x Ventoinha 120mm Alta Performance Preta
(6, 37, 1), -- 1x Fonte 1000W 80 Plus Platinum Modular ATX 3.0
(6, 43, 1)  -- 1x Gabinete Full-Tower Alumínio e Madeira Escura
ON CONFLICT (product_id, stock_item_id) DO NOTHING;

-- 5. Criação dos Lotes Iniciais de Estoque (Componentes Não-Perecíveis: expires_at NULL)
INSERT INTO stock_lots (stock_item_id, quantity, expires_at, received_at)
SELECT id, current_quantity, NULL, CURRENT_TIMESTAMP
FROM stock_items
WHERE current_quantity > 0
  AND id NOT IN (SELECT stock_item_id FROM stock_lots);

-- 6. Atualização das Sequences
SELECT setval('stocks_id_seq', (SELECT COALESCE(MAX(id), 1) FROM stocks));
SELECT setval('stock_items_id_seq', (SELECT COALESCE(MAX(id), 1) FROM stock_items));
SELECT setval('products_id_seq', (SELECT COALESCE(MAX(id), 1) FROM products));
SELECT setval('product_compositions_id_seq', (SELECT COALESCE(MAX(id), 1) FROM product_compositions));
SELECT setval('stock_lots_id_seq', (SELECT COALESCE(MAX(id), 1) FROM stock_lots));
