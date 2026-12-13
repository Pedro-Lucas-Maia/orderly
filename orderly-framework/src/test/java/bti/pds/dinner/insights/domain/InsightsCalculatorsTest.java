package bti.pds.dinner.insights.domain;

import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

class InsightsCalculatorsTest {

    private static final String TEST_METHOD = "TEST_METHOD";

    @Test
    void purchaseGapUsesCompositionAndHorizon() {
        var demand = List.of(new ProductDemand(
                1L, "Product A", new BigDecimal("28.90"), 15, 15.0,
                TEST_METHOD, 8, ForecastConfidence.HIGH
        ));
        var recipes = List.of(new RecipeLine(1L, 10L, 1));
        var items = List.of(new StockItemSnapshot(10L, "Component A", "UNIT", 8, 10));

        PurchaseSuggestionCalculator.PurchaseSuggestion suggestion =
                PurchaseSuggestionCalculator.suggest(demand, recipes, items, 1).getFirst();

        assertEquals(15, suggestion.predictedConsumption());
        assertEquals(7, suggestion.quantityToBuy());
        assertTrue(suggestion.belowMinimum());
        assertEquals(List.of(1L), suggestion.affectedProductIds());
    }

    @Test
    void criticalStockListsItemsAtOrBelowMinimum() {
        var items = List.of(
                new StockItemSnapshot(10L, "Component A", "UNIT", 8, 10),
                new StockItemSnapshot(11L, "Component B", "UNIT", 40, 10)
        );
        var recipes = List.of(new RecipeLine(1L, 10L, 1));

        List<CriticalStockCalculator.CriticalStock> critical = CriticalStockCalculator.find(items, recipes);

        assertEquals(1, critical.size());
        assertEquals(10L, critical.getFirst().stockItemId());
        assertEquals(List.of(1L), critical.getFirst().affectedProductIds());
    }

    @Test
    void purchaseMultipliesConsumptionByHorizon() {
        var demand = List.of(new ProductDemand(
                1L, "Product A", new BigDecimal("28.90"), 15, 15.0,
                TEST_METHOD, 8, ForecastConfidence.HIGH
        ));
        var recipes = List.of(new RecipeLine(1L, 10L, 1));
        var items = List.of(new StockItemSnapshot(10L, "Component A", "UNIT", 8, 10));

        PurchaseSuggestionCalculator.PurchaseSuggestion suggestion =
                PurchaseSuggestionCalculator.suggest(demand, recipes, items, 2).getFirst();

        assertEquals(30, suggestion.predictedConsumption());
        assertEquals(22, suggestion.quantityToBuy());
    }

    @Test
    void purchaseDoesNotSuggestBuyWhenStockCoversConsumption() {
        var demand = List.of(new ProductDemand(
                1L, "Product A", new BigDecimal("28.90"), 10, 10.0,
                TEST_METHOD, 8, ForecastConfidence.HIGH
        ));
        var recipes = List.of(new RecipeLine(1L, 10L, 1));
        var items = List.of(new StockItemSnapshot(10L, "Component A", "UNIT", 40, 10));

        PurchaseSuggestionCalculator.PurchaseSuggestion suggestion =
                PurchaseSuggestionCalculator.suggest(demand, recipes, items, 1).getFirst();

        assertEquals(0, suggestion.quantityToBuy());
        assertFalse(suggestion.belowMinimum());
    }

    @Test
    void lowRotationDemandIsSummedBeforeRounding() {
        var demand = List.of(
                new ProductDemand(1L, "Product A", new BigDecimal("10.00"), 0, 0.35, TEST_METHOD, 30, ForecastConfidence.MEDIUM),
                new ProductDemand(2L, "Product B", new BigDecimal("10.00"), 0, 0.35, TEST_METHOD, 30, ForecastConfidence.MEDIUM)
        );
        var recipes = List.of(new RecipeLine(1L, 10L, 1), new RecipeLine(2L, 10L, 1));
        var items = List.of(new StockItemSnapshot(10L, "Component A", "UNIT", 0, 0));

        PurchaseSuggestionCalculator.PurchaseSuggestion suggestion =
                PurchaseSuggestionCalculator.suggest(demand, recipes, items, 10).getFirst();

        assertEquals(7, suggestion.predictedConsumption());
    }
}
