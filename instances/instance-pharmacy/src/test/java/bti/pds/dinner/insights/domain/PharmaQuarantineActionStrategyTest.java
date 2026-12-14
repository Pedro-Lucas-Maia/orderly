package bti.pds.dinner.insights.domain;

import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

class PharmaQuarantineActionStrategyTest {

    private static final LocalDate TARGET_DATE = LocalDate.of(2026, 4, 15);
    private static final String METHOD = PharmaDemandForecastStrategy.METHOD;

    private final PharmaQuarantineActionStrategy strategy = new PharmaQuarantineActionStrategy();

    @Test
    void usesThirtyDaySanitaryWindowByDefault() {
        assertEquals(30, strategy.getDefaultWindowDays());
    }

    @Test
    void generatesQuarantineAndSanitaryDisposalAlertsWithoutPromotingMedications() {
        var demand = List.of(
                new ProductDemand(1L, "Amoxicilina 500mg", new BigDecimal("68.90"), 5, 5.0, METHOD, 25, ForecastConfidence.HIGH)
        );
        var recipes = List.of(new RecipeLine(1L, 10L, 2));
        var items = List.of(new StockItemSnapshot(10L, "Amoxicilina Tri-hidratada", "G", 500, 100));
        var lots = List.of(
                new StockLotSnapshot(
                        20L,
                        10L,
                        120,
                        TARGET_DATE.plusDays(15),
                        TARGET_DATE.minusDays(45).atStartOfDay()
                )
        );

        List<InventoryAction> actions = strategy.evaluateCriticalLots(
                lots, items, recipes, demand, TARGET_DATE, strategy.getDefaultWindowDays()
        );

        assertEquals(1, actions.size());
        InventoryAction action = actions.getFirst();
        assertEquals(PharmaQuarantineActionStrategy.ACTION_TYPE, action.actionType());
        assertEquals(20L, action.lotId());
        assertEquals(10L, action.stockItemId());
        assertEquals(120, action.quantityInLot());
        assertTrue(action.suggestedProducts().isEmpty());
        assertTrue(action.reason().toLowerCase().contains("quarentena"));
        assertTrue(action.reason().toLowerCase().contains("descarte sanitário"));
    }

    @Test
    void enforcesBoundaryAtThirtyDaysAndIncludesAlreadyExpiredLots() {
        var expiredLot = new StockLotSnapshot(
                1L, 10L, 10, TARGET_DATE.minusDays(2), TARGET_DATE.minusDays(90).atStartOfDay()
        );
        var boundaryLot30Days = new StockLotSnapshot(
                2L, 10L, 15, TARGET_DATE.plusDays(30), TARGET_DATE.minusDays(60).atStartOfDay()
        );
        var validLot31Days = new StockLotSnapshot(
                3L, 10L, 25, TARGET_DATE.plusDays(31), TARGET_DATE.minusDays(30).atStartOfDay()
        );
        var zeroQuantityLot = new StockLotSnapshot(
                4L, 10L, 0, TARGET_DATE.plusDays(5), TARGET_DATE.minusDays(30).atStartOfDay()
        );
        var noExpiryLot = new StockLotSnapshot(
                5L, 10L, 12, null, TARGET_DATE.minusDays(30).atStartOfDay()
        );

        List<InventoryAction> actions = strategy.evaluateCriticalLots(
                List.of(boundaryLot30Days, validLot31Days, expiredLot, zeroQuantityLot, noExpiryLot),
                List.of(),
                List.of(),
                List.of(),
                TARGET_DATE,
                strategy.getDefaultWindowDays()
        );

        assertEquals(2, actions.size());
        assertEquals(1L, actions.get(0).lotId());
        assertTrue(actions.get(0).reason().toLowerCase().contains("vencido"));
        assertEquals(2L, actions.get(1).lotId());
        assertTrue(actions.get(1).reason().contains("30 dias"));
    }

    @Test
    void sortsLotsByEarliestExpiryThenLotId() {
        LocalDate sameExpiry = TARGET_DATE.plusDays(10);
        var lotB = new StockLotSnapshot(20L, 10L, 5, sameExpiry, TARGET_DATE.minusDays(20).atStartOfDay());
        var lotA = new StockLotSnapshot(10L, 10L, 5, sameExpiry, TARGET_DATE.minusDays(10).atStartOfDay());
        var lotEarlier = new StockLotSnapshot(30L, 10L, 5, TARGET_DATE.plusDays(3), TARGET_DATE.minusDays(5).atStartOfDay());

        List<InventoryAction> actions = strategy.evaluateCriticalLots(
                List.of(lotB, lotA, lotEarlier),
                List.of(),
                List.of(),
                List.of(),
                TARGET_DATE,
                30
        );

        assertEquals(List.of(30L, 10L, 20L), actions.stream().map(InventoryAction::lotId).toList());
    }

    @Test
    void handlesEmptyLotsAndNullTargetDate() {
        assertTrue(strategy.evaluateCriticalLots(List.of(), List.of(), List.of(), List.of(), TARGET_DATE, 30).isEmpty());
        assertThrows(NullPointerException.class,
                () -> strategy.evaluateCriticalLots(List.of(), List.of(), List.of(), List.of(), null, 30));
    }
}
