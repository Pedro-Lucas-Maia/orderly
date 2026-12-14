package bti.pds.dinner.insights.domain;

import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

class PharmaDemandForecastStrategyTest {

    private static final LocalDate TARGET_DATE = LocalDate.of(2026, 4, 15);

    private final PharmaDemandForecastStrategy strategy = new PharmaDemandForecastStrategy();

    @Test
    void usesThirtyDayLookbackAndContinuousMovingAverageMethodByDefault() {
        assertEquals(30, strategy.getHistoryLookbackDays());
        assertEquals(PharmaDemandForecastStrategy.METHOD, strategy.getMethodName());
    }

    @Test
    void computesContinuousMovingAverageAcrossLastThirtyDays() {
        CatalogProduct amoxicillin = new CatalogProduct(1L, "Amoxicilina 500mg 21 cáps", new BigDecimal("68.90"));
        List<DailySoldQuantity> history = new ArrayList<>();
        for (int day = 1; day <= 30; day++) {
            history.add(new DailySoldQuantity(TARGET_DATE.minusDays(day), 1L, day % 2 == 0 ? 4 : 2));
        }

        List<ProductDemand> result = strategy.forecast(List.of(amoxicillin), history, TARGET_DATE);

        assertEquals(1, result.size());
        ProductDemand demand = result.getFirst();
        assertEquals(3.0, demand.dailyDemandRate(), 1e-9);
        assertEquals(3, demand.predictedQuantity());
        assertEquals(30, demand.sampleSize());
        assertEquals(ForecastConfidence.HIGH, demand.confidence());
        assertEquals(PharmaDemandForecastStrategy.METHOD, demand.method());
    }

    @Test
    void dividesTotalSalesByFullThirtyDayWindowEvenWithZeroSaleDays() {
        CatalogProduct formula = new CatalogProduct(1L, "Paracetamol Manipulado 500mg", new BigDecimal("42.00"));
        List<DailySoldQuantity> history = List.of(
                new DailySoldQuantity(TARGET_DATE.minusDays(5), 1L, 15),
                new DailySoldQuantity(TARGET_DATE.minusDays(15), 1L, 15)
        );

        ProductDemand demand = strategy.forecast(List.of(formula), history, TARGET_DATE).getFirst();

        assertEquals(1.0, demand.dailyDemandRate(), 1e-9);
        assertEquals(1, demand.predictedQuantity());
        assertEquals(2, demand.sampleSize());
        assertEquals(ForecastConfidence.LOW, demand.confidence());
    }

    @Test
    void assignsMediumConfidenceWhenActiveDaysMeetMediumThreshold() {
        CatalogProduct formula = new CatalogProduct(1L, "Vitamina D3 2000UI", new BigDecimal("55.00"));
        List<DailySoldQuantity> history = new ArrayList<>();
        for (int i = 1; i <= 7; i++) {
            history.add(new DailySoldQuantity(TARGET_DATE.minusDays(i * 3L), 1L, 4));
        }

        ProductDemand demand = strategy.forecast(List.of(formula), history, TARGET_DATE).getFirst();

        assertEquals(28.0 / 30.0, demand.dailyDemandRate(), 1e-9);
        assertEquals(1, demand.predictedQuantity());
        assertEquals(7, demand.sampleSize());
        assertEquals(ForecastConfidence.MEDIUM, demand.confidence());
    }

    @Test
    void aggregatesMultipleSalesOnSameDayAndIgnoresOutOfWindowDates() {
        CatalogProduct formula = new CatalogProduct(1L, "Omeprazol 20mg", new BigDecimal("39.90"));
        List<DailySoldQuantity> history = List.of(
                new DailySoldQuantity(TARGET_DATE.minusDays(31), 1L, 90), // outside 30-day window
                new DailySoldQuantity(TARGET_DATE.minusDays(30), 1L, 15), // exact lower bound (included)
                new DailySoldQuantity(TARGET_DATE.minusDays(1), 1L, 10),
                new DailySoldQuantity(TARGET_DATE.minusDays(1), 1L, 5),
                new DailySoldQuantity(TARGET_DATE, 1L, 50),              // targetDate itself (excluded)
                new DailySoldQuantity(TARGET_DATE.plusDays(1), 1L, 50)   // future date (excluded)
        );

        ProductDemand demand = strategy.forecast(List.of(formula), history, TARGET_DATE).getFirst();

        assertEquals(1.0, demand.dailyDemandRate(), 1e-9);
        assertEquals(1, demand.predictedQuantity());
        assertEquals(2, demand.sampleSize());
    }

    @Test
    void returnsZeroDemandAndLowConfidenceWhenProductHasNoSales() {
        CatalogProduct unused = new CatalogProduct(2L, "Dipirona Manipulada", new BigDecimal("25.00"));

        ProductDemand demand = strategy.forecast(List.of(unused), List.of(), TARGET_DATE).getFirst();

        assertEquals(0, demand.predictedQuantity());
        assertEquals(0.0, demand.dailyDemandRate());
        assertEquals(0, demand.sampleSize());
        assertEquals(ForecastConfidence.LOW, demand.confidence());
    }

    @Test
    void handlesEmptyProductListAndNullTargetDate() {
        assertTrue(strategy.forecast(List.of(), List.of(), TARGET_DATE).isEmpty());
        assertThrows(NullPointerException.class, () -> strategy.forecast(List.of(), List.of(), null));
    }
}
