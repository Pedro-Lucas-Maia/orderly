package bti.pds.dinner.insights.domain;

import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;

class PharmaDemandForecastStrategyTest {

    @Test
    void defaultsToThirtyDayContinuousMovingAverage() {
        PharmaDemandForecastStrategy strategy = new PharmaDemandForecastStrategy();

        assertEquals(30, strategy.getHistoryLookbackDays());
        assertEquals(PharmaDemandForecastStrategy.METHOD, strategy.getMethodName());
    }

    @Test
    void averagesContinuousWindowIgnoringTargetDateAndOutsideDates() {
        PharmaDemandForecastStrategy strategy = new PharmaDemandForecastStrategy(4, 6, 3);
        CatalogProduct formula = new CatalogProduct(1L, "Amoxicilina 500mg", new BigDecimal("42.00"));
        LocalDate targetDate = LocalDate.of(2026, 3, 31);

        List<DailySoldQuantity> history = List.of(
                new DailySoldQuantity(LocalDate.of(2026, 3, 26), 1L, 99), // outside 4-day window (ignored)
                new DailySoldQuantity(LocalDate.of(2026, 3, 27), 1L, 4),  // day -4
                new DailySoldQuantity(LocalDate.of(2026, 3, 28), 1L, 3),  // day -3
                new DailySoldQuantity(LocalDate.of(2026, 3, 28), 1L, 1),  // day -3 (summed)
                new DailySoldQuantity(LocalDate.of(2026, 3, 30), 1L, 8),  // day -1
                new DailySoldQuantity(LocalDate.of(2026, 3, 31), 1L, 50)  // target date (ignored)
        );

        ProductDemand result = strategy.forecast(List.of(formula), history, targetDate).getFirst();

        // Total in 4-day window = 4 + (3 + 1) + 0 + 8 = 16 -> 16 / 4 = 4
        assertEquals(4, result.predictedQuantity());
        assertEquals(4, result.sampleSize());
        assertEquals(ForecastConfidence.MEDIUM, result.confidence());
        assertEquals(PharmaDemandForecastStrategy.METHOD, result.method());
    }

    @Test
    void marksHighConfidenceWhenWindowMeetsThreshold() {
        PharmaDemandForecastStrategy strategy = new PharmaDemandForecastStrategy(30, 20, 10);
        CatalogProduct formula = new CatalogProduct(1L, "Paracetamol 750mg", new BigDecimal("25.00"));
        LocalDate targetDate = LocalDate.of(2026, 3, 31);

        List<DailySoldQuantity> history = List.of(
                new DailySoldQuantity(targetDate.minusDays(1), 1L, 30)
        );

        ProductDemand result = strategy.forecast(List.of(formula), history, targetDate).getFirst();

        assertEquals(1, result.predictedQuantity());
        assertEquals(30, result.sampleSize());
        assertEquals(ForecastConfidence.HIGH, result.confidence());
    }

    @Test
    void marksProductWithNoSalesAsLowConfidenceZero() {
        PharmaDemandForecastStrategy strategy = new PharmaDemandForecastStrategy();
        CatalogProduct formula = new CatalogProduct(2L, "Vitamina D", new BigDecimal("55.00"));

        ProductDemand result = strategy.forecast(List.of(formula), List.of(), LocalDate.of(2026, 3, 31)).getFirst();

        assertEquals(0, result.predictedQuantity());
        assertEquals(0, result.sampleSize());
        assertEquals(ForecastConfidence.LOW, result.confidence());
    }
}
