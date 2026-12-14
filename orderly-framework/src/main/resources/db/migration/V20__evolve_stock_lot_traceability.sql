-- ==============================================================================
-- V20: Evolução da Rastreabilidade de Lotes (ERP/ANVISA) e Suporte a Não-Perecíveis
-- Escopo: HF-03 e HF-04 (Módulo Stock)
--   1. Permite lotes sem data de validade (expires_at NULL) para itens não-perecíveis.
--   2. Preserva lotes esgotados (quantity = 0) para auditoria histórica e estorno fiel.
--   3. Blinda o histórico de movimentações impedindo exclusão física de lotes referenciados.
--   4. Adiciona reference_id estruturado em stock_movements para rastrear e estornar vendas.
-- ==============================================================================

-- 1. Tornar data de validade opcional para suportar insumos/componentes não-perecíveis
ALTER TABLE stock_lots
    ALTER COLUMN expires_at DROP NOT NULL;

-- 2. Permitir saldo zero em lotes esgotados (substitui CHECK (quantity > 0) da V17)
ALTER TABLE stock_lots
    DROP CONSTRAINT IF EXISTS stock_lots_quantity_check,
    ADD CONSTRAINT chk_stock_lots_quantity_non_negative CHECK (quantity >= 0);

-- 3. Índices parciais para busca rápida de lotes abertos (FEFO por validade e FIFO por entrada)
CREATE INDEX idx_stock_lots_open_item_expiry
    ON stock_lots (stock_item_id, expires_at, id)
    WHERE quantity > 0;

CREATE INDEX idx_stock_lots_open_item_received
    ON stock_lots (stock_item_id, received_at, id)
    WHERE quantity > 0;

-- 4. Impedir deleção física de lotes que possuam histórico de movimentação (substitui ON DELETE SET NULL da V17)
ALTER TABLE stock_movements
    DROP CONSTRAINT fk_stock_movements_lot,
    ADD CONSTRAINT fk_stock_movements_lot
        FOREIGN KEY (lot_id)
        REFERENCES stock_lots(id)
        ON DELETE RESTRICT;

-- 5. Vínculo transacional estruturado (ex: UUID da venda) para baixa e estorno exato via Ledger
ALTER TABLE stock_movements
    ADD COLUMN reference_id VARCHAR(100);

CREATE INDEX idx_stock_movements_reference_type
    ON stock_movements (reference_id, type)
    WHERE reference_id IS NOT NULL;
