package bti.pds.dinner.insights.domain;

import org.junit.jupiter.api.Test;

import java.time.LocalDate;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertInstanceOf;
import static org.junit.jupiter.api.Assertions.assertTrue;

class PharmaQuarantineActionStrategyTest {

    private final PharmaQuarantineActionStrategy strategy = new PharmaQuarantineActionStrategy();

    @Test
    void emitsQuarantineAlertsSortedByExpiryThenLotIdWithoutPromotions() {
        LocalDate targetDate = LocalDate.of(2026, 3, 31);
        List<StockLotSnapshot> lots = List.of(
                new StockLotSnapshot(20L, 2L, 12, targetDate.plusDays(15)), // boundary inside window
                new StockLotSnapshot(10L, 1L, 5, targetDate),               // expires today (alreadyExpired = true)
                new StockLotSnapshot(5L, 1L, 8, targetDate.minusDays(2)),   // expired (alreadyExpired = true)
                new StockLotSnapshot(15L, 3L, 7, targetDate.plusDays(5))    // expiring soon (alreadyExpired = false)
        );

        List<InventoryAction> actions = strategy.evaluateExpiringLots(
                lots, List.of(), List.of(), List.of(), targetDate
        );

        assertEquals(4, actions.size());
        actions.forEach(action -> assertInstanceOf(QuarantineAlert.class, action));

        QuarantineAlert first = (QuarantineAlert) actions.get(0);
        QuarantineAlert second = (QuarantineAlert) actions.get(1);
        QuarantineAlert third = (QuarantineAlert) actions.get(2);
        QuarantineAlert fourth = (QuarantineAlert) actions.get(3);

        assertEquals(5L, first.lotId());
        assertTrue(first.alreadyExpired());

        assertEquals(10L, second.lotId());
        assertTrue(second.alreadyExpired());

        assertEquals(15L, third.lotId());
        assertFalse(third.alreadyExpired());

        assertEquals(20L, fourth.lotId());
        assertFalse(fourth.alreadyExpired());
        assertEquals("Segregar lote em área de quarentena e encaminhar para descarte sanitário.", fourth.sanitaryGuidance());
    }

    @Test
    void ignoresZeroQuantityAndLotsBeyondFifteenDayWindow() {
        LocalDate targetDate = LocalDate.of(2026, 3, 31);
        List<StockLotSnapshot> lots = List.of(
                new StockLotSnapshot(1L, 1L, 0, targetDate.plusDays(3)),
                new StockLotSnapshot(2L, 1L, 10, targetDate.plusDays(16)),
                new StockLotSnapshot(3L, 1L, 15, targetDate.plusDays(10))
        );

        List<InventoryAction> actions = strategy.evaluateExpiringLots(
                lots, List.of(), List.of(), List.of(), targetDate
        );

        assertEquals(1, actions.size());
        QuarantineAlert alert = assertInstanceOf(QuarantineAlert.class, actions.getFirst());
        assertEquals(3L, alert.lotId());
        assertEquals(15, alert.quantity());
    }
}
