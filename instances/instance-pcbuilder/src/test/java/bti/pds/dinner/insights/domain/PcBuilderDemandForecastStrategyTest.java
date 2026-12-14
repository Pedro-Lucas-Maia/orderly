package bti.pds.dinner.insights.domain;

import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;

class PcBuilderDemandForecastStrategyTest {

    private static final LocalDate TARGET_DATE = LocalDate.of(2026, 12, 14);

    private final PcBuilderDemandForecastStrategy strategy = new PcBuilderDemandForecastStrategy(60, 14, 10, 4);

    @Test
    void projectsLeadTimeDemandForLowDailyFrequencyWithHighConfidence() {
        CatalogProduct product = new CatalogProduct(1L, "PC Gamer Ultra 4K", new BigDecimal("16990.00"));
        List<DailySoldQuantity> history = new ArrayList<>();
        for (int i = 1; i <= 12; i++) {
            int qty = i <= 3 ? 2 : 1;
            history.add(new DailySoldQuantity(TARGET_DATE.minusDays(i * 4L), 1L, qty));
        }

        List<ProductDemand> result = strategy.forecast(List.of(product), history, TARGET_DATE);

        assertEquals(1, result.size());
        ProductDemand demand = result.getFirst();
        assertEquals("LEAD_TIME_PROJECTION", strategy.getMethodName());
        assertEquals(60, strategy.getHistoryLookbackDays());
        assertEquals(0.25, demand.dailyDemandRate(), 1e-9);
        assertEquals(4, demand.predictedQuantity());
        assertEquals(12, demand.sampleSize());
        assertEquals(ForecastConfidence.HIGH, demand.confidence());
    }

    @Test
    void assignsMediumAndLowConfidenceBasedOnDistinctSaleDays() {
        CatalogProduct productA = new CatalogProduct(1L, "Dev Station", new BigDecimal("9290.00"));
        CatalogProduct productB = new CatalogProduct(2L, "Creator Workstation", new BigDecimal("21490.00"));

        List<DailySoldQuantity> history = List.of(
                new DailySoldQuantity(TARGET_DATE.minusDays(5), 1L, 1),
                new DailySoldQuantity(TARGET_DATE.minusDays(10), 1L, 1),
                new DailySoldQuantity(TARGET_DATE.minusDays(15), 1L, 1),
                new DailySoldQuantity(TARGET_DATE.minusDays(20), 1L, 1),
                new DailySoldQuantity(TARGET_DATE.minusDays(25), 1L, 1),
                new DailySoldQuantity(TARGET_DATE.minusDays(7), 2L, 1),
                new DailySoldQuantity(TARGET_DATE.minusDays(14), 2L, 1)
        );

        List<ProductDemand> result = strategy.forecast(List.of(productA, productB), history, TARGET_DATE);

        assertEquals(ForecastConfidence.MEDIUM, result.get(0).confidence());
        assertEquals(5, result.get(0).sampleSize());
        assertEquals(ForecastConfidence.LOW, result.get(1).confidence());
        assertEquals(2, result.get(1).sampleSize());
    }

    @Test
    void returnsZeroDemandAndLowConfidenceWhenNoSalesInPeriod() {
        CatalogProduct product = new CatalogProduct(1L, "Kit Upgrade AM5", new BigDecimal("6490.00"));

        List<ProductDemand> result = strategy.forecast(List.of(product), List.of(), TARGET_DATE);

        ProductDemand demand = result.getFirst();
        assertEquals(0, demand.predictedQuantity());
        assertEquals(0.0, demand.dailyDemandRate());
        assertEquals(0, demand.sampleSize());
        assertEquals(ForecastConfidence.LOW, demand.confidence());
    }

    @Test
    void ignoresSalesOutsideLookbackWindowOrOnTargetDate() {
        CatalogProduct product = new CatalogProduct(1L, "PC Gamer Entry", new BigDecimal("5890.00"));
        List<DailySoldQuantity> history = List.of(
                new DailySoldQuantity(TARGET_DATE.minusDays(75), 1L, 10),
                new DailySoldQuantity(TARGET_DATE, 1L, 5),
                new DailySoldQuantity(TARGET_DATE.plusDays(1), 1L, 5),
                new DailySoldQuantity(TARGET_DATE.minusDays(60), 1L, 6)
        );

        List<ProductDemand> result = strategy.forecast(List.of(product), history, TARGET_DATE);

        ProductDemand demand = result.getFirst();
        assertEquals(1, demand.sampleSize());
        assertEquals(0.1, demand.dailyDemandRate(), 1e-9);
        assertEquals(2, demand.predictedQuantity());
    }
}
