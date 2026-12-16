-- ==============================================================================
-- INSTÂNCIA FARMÁCIA: CONFIGURAÇÃO DE FUNCIONAMENTO 24 HORAS
-- opening_time = closing_time ('00:00:00') ativa o modo 24h em Store.isOpenAt()
-- mantendo intactas as regras de pausa operacional/sanitária em PharmaCapacityPolicy.
-- ==============================================================================

UPDATE stores
SET opening_time = '00:00:00',
    closing_time = '00:00:00'
WHERE id = 1;
