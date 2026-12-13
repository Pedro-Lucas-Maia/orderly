package bti.pds.dinner.insights.domain;

import java.math.BigDecimal;
import java.util.Objects;

public record ProductDemand(
        Long productId,
        String productName,
        BigDecimal unitPrice,
        int predictedQuantity,
        double dailyDemandRate,
        String method,
        int sampleSize,
        ForecastConfidence confidence
) {
    public ProductDemand {
        Objects.requireNonNull(productId, "ProductId is required");
        Objects.requireNonNull(productName, "Product name is required");
        Objects.requireNonNull(unitPrice, "Unit price is required");
        Objects.requireNonNull(method, "Method is required");
        Objects.requireNonNull(confidence, "Confidence is required");
        if (predictedQuantity < 0) {
            throw new IllegalArgumentException("Predicted quantity must not be negative");
        }
        if (!Double.isFinite(dailyDemandRate) || dailyDemandRate < 0.0) {
            throw new IllegalArgumentException("Daily demand rate must be finite and not negative");
        }
        if (sampleSize < 0) {
            throw new IllegalArgumentException("Sample size must not be negative");
        }
    }
}
