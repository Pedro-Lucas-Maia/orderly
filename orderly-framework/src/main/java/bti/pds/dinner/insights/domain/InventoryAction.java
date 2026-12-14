package bti.pds.dinner.insights.domain;

import org.jspecify.annotations.Nullable;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Objects;

public record InventoryAction(
        String actionType,
        String reason,
        Long stockItemId,
        Long lotId,
        @Nullable LocalDate expiresAt,
        LocalDateTime receivedAt,
        int quantityInLot,
        List<SuggestedProduct> suggestedProducts
) {
    public InventoryAction {
        if (actionType == null || actionType.isBlank()) {
            throw new IllegalArgumentException("Action type is required");
        }
        if (reason == null || reason.isBlank()) {
            throw new IllegalArgumentException("Reason is required");
        }
        Objects.requireNonNull(stockItemId, "StockItemId is required");
        Objects.requireNonNull(lotId, "LotId is required");
        Objects.requireNonNull(receivedAt, "Received at is required");
        if (quantityInLot <= 0) {
            throw new IllegalArgumentException("Quantity in lot must be positive");
        }
        suggestedProducts = suggestedProducts == null ? List.of() : List.copyOf(suggestedProducts);
    }
}
