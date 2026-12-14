package bti.pds.dinner.insights.domain;

import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

class PcBuilderBundleActionStrategyTest {

    private static final LocalDate TARGET_DATE = LocalDate.of(2026, 12, 14);
    private static final String METHOD = "LEAD_TIME_PROJECTION";

    private final PcBuilderBundleActionStrategy strategy = new PcBuilderBundleActionStrategy();

    @Test
    void enforcesStrictBoundaryBetween90And91Days() {
        StockLotSnapshot lot90 = new StockLotSnapshot(1L, 10L, 5, null, TARGET_DATE.minusDays(90).atTime(23, 59));
        StockLotSnapshot lot91 = new StockLotSnapshot(2L, 10L, 5, null, TARGET_DATE.minusDays(91).atStartOfDay());

        List<InventoryAction> actions = strategy.evaluateCriticalLots(
                List.of(lot90, lot91),
                List.of(),
                List.of(),
                List.of(),
                TARGET_DATE,
                strategy.getDefaultWindowDays()
        );

        assertEquals(1, actions.size());
        assertEquals(2L, actions.getFirst().lotId());
        assertEquals("AGING_STOCK_BUNDLE", actions.getFirst().actionType());
    }

    @Test
    void ordersAgingLotsOldestFirstAndRanksSuggestedProductsByDemandAndPrice() {
        StockLotSnapshot newerAgingLot = new StockLotSnapshot(1L, 10L, 8, null, TARGET_DATE.minusDays(100).atStartOfDay());
        StockLotSnapshot olderAgingLot = new StockLotSnapshot(2L, 10L, 4, null, TARGET_DATE.minusDays(140).atStartOfDay());

        List<ProductDemand> demand = List.of(
                new ProductDemand(101L, "PC Gamer SweetSpot", new BigDecimal("7000.00"), 4, 0.28, METHOD, 10, ForecastConfidence.HIGH),
                new ProductDemand(102L, "Creator Workstation", new BigDecimal("18000.00"), 4, 0.28, METHOD, 10, ForecastConfidence.HIGH)
        );
        List<RecipeLine> recipes = List.of(
                new RecipeLine(101L, 10L, 1),
                new RecipeLine(102L, 10L, 1)
        );

        List<InventoryAction> actions = strategy.evaluateCriticalLots(
                List.of(newerAgingLot, olderAgingLot),
                List.of(),
                recipes,
                demand,
                TARGET_DATE,
                strategy.getDefaultWindowDays()
        );

        assertEquals(2, actions.size());
        assertEquals(2L, actions.get(0).lotId());
        assertEquals(1L, actions.get(1).lotId());

        List<SuggestedProduct> suggested = actions.get(0).suggestedProducts();
        assertEquals(2, suggested.size());
        assertEquals(102L, suggested.get(0).productId());
        assertEquals(101L, suggested.get(1).productId());
    }

    @Test
    void emitsActionWithEmptySuggestedProductsForOrphanComponent() {
        StockLotSnapshot orphanLot = new StockLotSnapshot(55L, 999L, 6, null, TARGET_DATE.minusDays(120).atStartOfDay());

        List<InventoryAction> actions = strategy.evaluateCriticalLots(
                List.of(orphanLot),
                List.of(),
                List.of(new RecipeLine(101L, 10L, 1)),
                List.of(new ProductDemand(101L, "PC Gamer", new BigDecimal("7000.00"), 4, 0.28, METHOD, 10, ForecastConfidence.HIGH)),
                TARGET_DATE,
                strategy.getDefaultWindowDays()
        );

        assertEquals(1, actions.size());
        assertEquals(55L, actions.getFirst().lotId());
        assertTrue(actions.getFirst().suggestedProducts().isEmpty());
    }
}
