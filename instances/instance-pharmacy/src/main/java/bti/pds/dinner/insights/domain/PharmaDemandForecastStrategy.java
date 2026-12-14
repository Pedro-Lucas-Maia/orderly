package bti.pds.dinner.insights.domain;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;


@Component
public class PharmaDemandForecastStrategy implements DemandForecastStrategy {

    public static final String METHOD = "CONTINUOUS_MOVING_AVERAGE";

    private final int lookbackDays;
    private final int minSamplesHigh;
    private final int minSamplesMedium;

    public PharmaDemandForecastStrategy() {
        this(30, 20, 7);
    }

    @Autowired
    public PharmaDemandForecastStrategy(
            @Value("${app.pharma.insights.lookback-days:30}") int lookbackDays,
            @Value("${app.pharma.insights.min-samples-high:20}") int minSamplesHigh,
            @Value("${app.pharma.insights.min-samples-medium:7}") int minSamplesMedium
    ) {
        this.lookbackDays = lookbackDays;
        this.minSamplesHigh = minSamplesHigh;
        this.minSamplesMedium = minSamplesMedium;
    }

    @Override
    public String getMethodName() {
        return METHOD;
    }

    @Override
    public int getHistoryLookbackDays() {
        return Math.max(0, lookbackDays);
    }

    @Override
    public List<ProductDemand> forecast(
            List<CatalogProduct> products,
            List<DailySoldQuantity> history,
            LocalDate targetDate
    ) {
        Objects.requireNonNull(targetDate, "Target date is required");
        if (products == null || products.isEmpty()) {
            return List.of();
        }

        Map<Long, Integer> totalByProduct = new HashMap<>();
        Map<Long, Set<LocalDate>> activeDaysByProduct = new HashMap<>();

        if (history != null && lookbackDays > 0) {
            LocalDate windowStart = targetDate.minusDays(lookbackDays);
            for (DailySoldQuantity row : history) {
                if (row == null || row.date() == null || row.productId() == null || row.quantity() <= 0) {
                    continue;
                }
                if (!row.date().isBefore(windowStart) && row.date().isBefore(targetDate)) {
                    totalByProduct.merge(row.productId(), row.quantity(), Integer::sum);
                    activeDaysByProduct.computeIfAbsent(row.productId(), _ -> new HashSet<>()).add(row.date());
                }
            }
        }

        List<ProductDemand> result = new ArrayList<>(products.size());
        for (CatalogProduct product : products) {
            int totalSold = totalByProduct.getOrDefault(product.id(), 0);
            if (lookbackDays <= 0 || totalSold <= 0) {
                result.add(new ProductDemand(
                        product.id(),
                        product.name(),
                        product.price(),
                        0,
                        0.0,
                        METHOD,
                        0,
                        ForecastConfidence.LOW
                ));
                continue;
            }

            int sampleSize = activeDaysByProduct.getOrDefault(product.id(), Set.of()).size();
            double dailyRate = totalSold / (double) lookbackDays;
            int predictedQuantity = (int) Math.round(dailyRate);
            ForecastConfidence confidence = confidenceOf(sampleSize);

            result.add(new ProductDemand(
                    product.id(),
                    product.name(),
                    product.price(),
                    predictedQuantity,
                    dailyRate,
                    METHOD,
                    sampleSize,
                    confidence
            ));
        }

        return result;
    }

    private ForecastConfidence confidenceOf(int sampleSize) {
        if (sampleSize >= minSamplesHigh) {
            return ForecastConfidence.HIGH;
        }
        if (sampleSize >= minSamplesMedium) {
            return ForecastConfidence.MEDIUM;
        }
        return ForecastConfidence.LOW;
    }
}
