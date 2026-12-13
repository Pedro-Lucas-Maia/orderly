package bti.pds.dinner.insights.domain;

import org.jspecify.annotations.Nullable;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.Objects;

public record StockLotSnapshot(
        Long lotId,
        Long stockItemId,
        int quantity,
        @Nullable LocalDate expiresAt,
        LocalDateTime receivedAt
) {
    public StockLotSnapshot {
        Objects.requireNonNull(lotId, "LotId is required");
        Objects.requireNonNull(stockItemId, "StockItemId is required");
        Objects.requireNonNull(receivedAt, "Received at is required");
        if (quantity < 0) {
            throw new IllegalArgumentException("Quantity must not be negative");
        }
    }
}
